-- ================================================================
-- RETAIL STORE SALES - DATA CLEANING
-- Dataset: Retail Store Sales (Dirty for Data Cleaning) - Kaggle
-- Author: Shadrach Idowu
-- ================================================================

-- ================================================================
-- SECTION 1: IMPORT & SETUP
-- ================================================================

SELECT *
FROM retail_sales_raw;
-- Initial check after import via the Table Data Import Wizard showed
-- a lower row count than expected. Investigation traced this to blank
-- values in numeric columns (Price Per Unit, Quantity, Total Spent)
-- being rejected by MySQL under strict mode ("Data truncated" errors),
-- since empty strings can't be inserted into numeric columns directly.

-- Clearing the incomplete import before reloading properly
TRUNCATE TABLE retail_sales_raw;

-- Checking which folder MySQL allows LOAD DATA INFILE to read from
SHOW VARIABLES LIKE 'secure_file_priv';

-- Reloading the file using LOAD DATA INFILE instead of the wizard.
-- NULLIF() explicitly converts blank CSV values to true NULLs so
-- numeric columns don't reject them.
LOAD DATA INFILE 'C:\\ProgramData\\MySQL\\MySQL Server 8.0\\Uploads\\retail_store_sales.csv'
INTO TABLE retail_sales_raw
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 ROWS
(`Transaction ID`, `Customer ID`, Category, @item, @price, @quantity, @total, `Payment Method`, Location, `Transaction Date`, @discount)
SET
  Item = NULLIF(@item, ''),
  `Price Per Unit` = NULLIF(@price, ''),
  Quantity = NULLIF(@quantity, ''),
  `Total Spent` = NULLIF(@total, ''),
  `Discount Applied` = NULLIF(@discount, '');

-- Confirming the full 12,575 rows loaded this time
SELECT COUNT(*) FROM retail_sales_raw;


-- ================================================================
-- SECTION 2: STAGING TABLE & COLUMN RENAMING
-- ================================================================
-- All cleaning happens on a staging copy, never on the raw import,
-- so the original data can always be restored if needed.

DROP TABLE IF EXISTS retail_sales_staging;

CREATE TABLE retail_sales_staging
LIKE retail_sales_raw;

INSERT INTO retail_sales_staging
SELECT *
FROM retail_sales_raw;

-- Renaming columns to snake_case for cleaner, more consistent querying
ALTER TABLE retail_sales_staging
CHANGE COLUMN `Transaction ID` transaction_id TEXT,
CHANGE COLUMN `Customer ID` customer_id TEXT,
CHANGE COLUMN Category category TEXT,
CHANGE COLUMN Item item TEXT,
CHANGE COLUMN `Price Per Unit` price_per_unit DOUBLE,
CHANGE COLUMN Quantity quantity DOUBLE,
CHANGE COLUMN `Total Spent` total_spent DOUBLE,
CHANGE COLUMN `Payment Method` payment_method TEXT,
CHANGE COLUMN Location location TEXT,
CHANGE COLUMN `Transaction Date` transaction_date TEXT,
CHANGE COLUMN `Discount Applied` discount_applied TEXT;

SELECT *
FROM retail_sales_staging
LIMIT 50;

SELECT COUNT(*)
FROM retail_sales_staging;


-- ================================================================
-- SECTION 3: DATA PROFILING
-- ================================================================
-- Investigating the data before making any changes: checking for
-- duplicates, understanding categorical values, and confirming
-- whitespace/casing consistency.

-- Checking for duplicate transactions
SELECT transaction_id, COUNT(transaction_id) AS row_count
FROM retail_sales_staging
GROUP BY transaction_id
HAVING COUNT(transaction_id) > 1;
-- No rows returned - confirms there are no duplicate transaction records.

-- Checking customer_id
SELECT DISTINCT customer_id
FROM retail_sales_staging
ORDER BY 1;
-- 25 unique customers are responsible for all 12,575+ transactions.

-- Checking category
SELECT DISTINCT category
FROM retail_sales_staging
ORDER BY 1;
-- 8 distinct product categories.

-- Checking item
SELECT DISTINCT item
FROM retail_sales_staging
ORDER BY 1;
-- 200 distinct items total (8 categories x 25 items each).

-- Checking payment_method
SELECT DISTINCT payment_method
FROM retail_sales_staging
ORDER BY 1;

-- Checking location
SELECT DISTINCT location
FROM retail_sales_staging
ORDER BY 1;

-- Checking discount_applied
SELECT DISTINCT discount_applied
FROM retail_sales_staging
ORDER BY 1;

-- Checking for whitespace issues across text columns
SELECT category, TRIM(category)
FROM retail_sales_staging
WHERE category != TRIM(category);

SELECT payment_method, TRIM(payment_method)
FROM retail_sales_staging
WHERE payment_method != TRIM(payment_method);

SELECT location, TRIM(location)
FROM retail_sales_staging
WHERE location != TRIM(location);
-- No whitespace issues found, and no inconsistent casing/spelling
-- observed across any categorical column. Only remaining issue is
-- NULL/missing values, addressed in later sections.


-- ================================================================
-- SECTION 4: DATE TYPE CONVERSION
-- ================================================================
-- transaction_date was imported as TEXT. Converting to a true DATE
-- type enables proper date sorting, filtering, and date-part
-- extraction later in analysis.

SELECT transaction_date, STR_TO_DATE(transaction_date, '%Y-%m-%d')
FROM retail_sales_staging;
-- Format confirmed as YYYY-MM-DD, matching the STR_TO_DATE pattern.

UPDATE retail_sales_staging
SET transaction_date = STR_TO_DATE(transaction_date, '%Y-%m-%d');

ALTER TABLE retail_sales_staging
MODIFY COLUMN transaction_date DATE;


-- ================================================================
-- SECTION 5: MISSING VALUE OVERVIEW
-- ================================================================

SELECT
  COUNT(*) - COUNT(item) AS missing_item,
  COUNT(*) - COUNT(price_per_unit) AS missing_price,
  COUNT(*) - COUNT(quantity) AS missing_qty,
  COUNT(*) - COUNT(total_spent) AS missing_total,
  COUNT(*) - COUNT(discount_applied) AS missing_discount
FROM retail_sales_staging;
-- Result: missing_item = 1213, missing_price = 609, missing_qty = 604,
-- missing_total = 604, missing_discount = 4199

-- Confirming price x quantity = total_spent holds for all existing data
-- before relying on that formula to backfill missing values
SELECT transaction_id, price_per_unit, quantity, total_spent
FROM retail_sales_staging
WHERE ROUND(price_per_unit * quantity, 2) != ROUND(total_spent, 2)
LIMIT 20;
-- No rows returned - the math holds for every row that has all three
-- values present, confirming it's safe to use this formula to recover
-- missing values elsewhere.


-- ================================================================
-- SECTION 6: FIXING MISSING price_per_unit
-- ================================================================

-- Checking which "missing price" rows are actually solvable:
-- only solvable if quantity AND total_spent are both known.
SELECT COUNT(*) FROM retail_sales_staging
WHERE price_per_unit IS NULL AND quantity IS NOT NULL AND total_spent IS NOT NULL;
-- Result: 609 - matches the full missing_price count, meaning every
-- row missing price_per_unit has both quantity and total_spent intact.

-- Also checked whether quantity or total_spent were individually
-- solvable in the same way:
SELECT COUNT(*) FROM retail_sales_staging
WHERE quantity IS NULL AND price_per_unit IS NOT NULL AND total_spent IS NOT NULL;

SELECT COUNT(*) FROM retail_sales_staging
WHERE total_spent IS NULL AND price_per_unit IS NOT NULL AND quantity IS NOT NULL;
-- Both returned 0 - whenever quantity is missing, total_spent is also
-- missing (and vice versa), so those 604 rows have two unknowns and
-- one equation - not mathematically solvable. Left as NULL (see notes
-- in README for full reasoning).

-- Recovering price_per_unit using price = total_spent / quantity
UPDATE retail_sales_staging
SET price_per_unit = ROUND(total_spent / quantity, 2)
WHERE price_per_unit IS NULL
AND quantity IS NOT NULL
AND total_spent IS NOT NULL;

-- Verifying the fix
SELECT COUNT(*) FROM retail_sales_staging WHERE price_per_unit IS NULL;
-- Result: 0 - all recoverable price values have been filled.


-- ================================================================
-- SECTION 7: FIXING MISSING item
-- ================================================================
-- Investigating whether item number determines price_per_unit,
-- regardless of category, before trusting it as a way to recover
-- missing item values.

SELECT DISTINCT item, price_per_unit
FROM retail_sales_staging
ORDER BY item;
-- Items sharing the same number (e.g. Item_25_xxx) across different
-- categories consistently share the same price - suggesting price
-- may be tied to item number rather than category.

-- Confirming category + price_per_unit maps to exactly one item,
-- with no ambiguous overlaps
SELECT category, price_per_unit, COUNT(DISTINCT SUBSTRING_INDEX(SUBSTRING_INDEX(item, '_', 2), '_', -1)) AS distinct_item_numbers
FROM retail_sales_staging
WHERE item IS NOT NULL
GROUP BY category, price_per_unit
HAVING distinct_item_numbers > 1;
-- No rows returned - every (category, price_per_unit) pair maps to
-- exactly one item number. Safe to use as a reverse lookup.

-- Previewing the matches before updating
SELECT t1.category, t1.price_per_unit, t1.item, t2.item AS matched_item
FROM retail_sales_staging AS t1
JOIN retail_sales_staging AS t2
    ON t1.category = t2.category
    AND t1.price_per_unit = t2.price_per_unit
WHERE t1.item IS NULL
AND t2.item IS NOT NULL;

-- Recovering missing item values using the category + price relationship
UPDATE retail_sales_staging AS t1
JOIN retail_sales_staging AS t2
    ON t1.category = t2.category
    AND t1.price_per_unit = t2.price_per_unit
SET t1.item = t2.item
WHERE t1.item IS NULL
AND t2.item IS NOT NULL;

-- Verifying the fix
SELECT COUNT(*)
FROM retail_sales_staging
WHERE item IS NULL;
-- Result: 0 - all missing item values recovered.


-- ================================================================
-- SECTION 8: discount_applied - INVESTIGATION (LEFT AS NULL)
-- ================================================================

SELECT COUNT(*)
FROM retail_sales_staging
WHERE discount_applied IS NULL;
-- Result: 4199 missing values (~33% of the dataset)

-- Checking whether missingness clusters around a specific category,
-- which could hint at a recoverable pattern
SELECT category,
       COUNT(*) AS total_rows,
       SUM(CASE
                WHEN discount_applied IS NULL
                THEN 1
                ELSE 0
           END) AS missing_discount
FROM retail_sales_staging
GROUP BY category;
-- Missing rate sits between 31-36% across every category - essentially
-- even, no clustering pattern. This indicates the missingness is random
-- rather than tied to any known column, so there's no reliable basis to
-- infer whether a discount was actually applied. Left as NULL rather
-- than defaulting to False, to avoid misrepresenting discount usage
-- in later analysis.


-- ================================================================
-- SECTION 9: FINAL VERIFICATION
-- ================================================================

DESCRIBE retail_sales_staging;

SELECT COUNT(*) AS total_rows
FROM retail_sales_staging;
-- Confirms 12,575 rows, correct column types, and no unresolved
-- data-loss issues. Cleaning phase complete.