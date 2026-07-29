-- ==========================================================
-- RETAIL STORE SALES: EXPLORATORY ANALYSIS
-- Dataset: Retail Store Sales (Dirty for Data Cleaning) - Kaggle
-- AUTHOR: Shadrach Idowu
-- ==========================================================

-- ==========================================================
-- SECTION 1: OVERVIEW
-- ==========================================================
SELECT *
FROM retail_sales_staging;

-- How many transactions are there in total and what's the total revenue
select 
	count(*) as total_transactions, 
	count(total_spent) as recorded_spend_total, 
	sum(total_spent) as total_revenue,
    round(avg(total_spent), 2) as avg_transaction_value
from retail_sales_staging;

-- ==========================================================
-- SECTION 2: CATEGORY AND PRODUCT PERFORMANCE
-- ==========================================================
-- Which category generates the most revenue
select category, sum(total_spent) as spend_by_category
from retail_sales_staging
group by category
order by spend_by_category desc;

-- Getting the percentage of each category by spend value 
select 
	category, 
    sum(total_spent) as spend_by_category,
    round(sum(total_spent) / (select sum(total_spent) from retail_sales_staging) * 100, 2) as pct_of_total_revenue
from retail_sales_staging
group by category
order by spend_by_category desc;

-- Which category has the highest average transaction value 
select category, count(*) as transaction_count, round(avg(total_spent), 2) as category_avg_spend
from retail_sales_staging
group by category
order by category_avg_spend desc;

-- Which items are the best sellers by quantity
select category, sum(quantity) as no_of_items_sold
from retail_sales_staging
group by category
order by no_of_items_sold desc;

-- ==============================================================
-- SECTION 3: CUSTOMER BEHAVIOUR
-- ==============================================================
select distinct customer_id
from retail_sales_staging;

-- which customer spends the most overall
select 
	customer_id, 
    sum(total_spent) as customer_spend, 
    round(avg(total_spent), 2) as customer_avg_spend, 
    count(*) as customer_total_transactions,
    count(total_spent) as transactions_with_known_spend,
    count(*) - count(total_spent) as missing_transactions
from retail_sales_staging
group by customer_id
order by customer_spend desc;

-- ==============================================================
-- SECTION 4:  PAYMENT METHODS & LOCATION
-- ==============================================================

-- Which payment method is used most often
select payment_method, count(*) as method_count
from retail_sales_staging
group by payment_method
order by count(*) desc;

-- Does payment method relate to how people spend
select 
	payment_method, 
	sum(total_spent) as spend_by_payment_method, 
    round(avg(total_spent), 2) as average_spend_by_payment_method
from retail_sales_staging
group by payment_method
order by spend_by_payment_method desc;

-- Which location does buying mostly take place
select location, count(*)
from retail_sales_staging
group by location
order by count(*) desc;

-- Does location relate to how people spend
select 
	location, 
    sum(total_spent) as spend_by_location, 
    round(avg(total_spent), 2) as average_spend_by_location
from retail_sales_staging
group by location
order by spend_by_location desc;

-- =======================================================
-- 	SECTION 5: TIME BASED TRENDS
-- =======================================================

select *
from retail_sales_staging
limit 50;

-- checking the data range
select min(transaction_date), max(transaction_date)
from retail_sales_staging;

select monthname(transaction_date), sum(total_spent), count(*)
from retail_sales_staging
group by monthname(transaction_date)
order by 2 desc;

select substring(transaction_date, 1, 7) as months, sum(total_spent) as monthly_spend
from retail_sales_staging
group by months
order by months;

select year(transaction_date), sum(total_spent)
from retail_sales_staging
group by year(transaction_date)
order by 2 desc;

-- ============================================================
-- SECTION 6: DISCOUNT APPLIED
-- ============================================================

select discount_applied, count(*), round(avg(total_spent), 2), round(avg(quantity), 2)
from retail_sales_staging
group by discount_applied;

