# Retail Store Sales - SQL Data Cleaning & Analysis

## Overview
This project involves cleaning and analyzing a retail store sales dataset using MySQL, simulating a real-world data analyst workflow — from raw, messy data through to business insights. The dataset (~12,575 transactions) contains intentional data quality issues designed for cleaning practice, including missing values, incomplete imports, and inconsistent data types.

## Motivation
I have a background in Agricultural and Environmental Engineering and currently run a clothing manufacturing business. This project was my first hands-on SQL project, built while learning through Alex The Analyst's SQL bootcamp. I chose a retail sales dataset specifically because it's directly relevant to my own business — the same kind of questions explored here (category performance, customer behavior, payment trends) are ones I can apply to my own operations.

## Tools Used
- MySQL / MySQL Workbench
- Git & GitHub

## Dataset
Source: [Retail Store Sales: Dirty for Data Cleaning (Kaggle)](https://www.kaggle.com/datasets/ahmedmohamed2003/retail-store-sales-dirty-for-data-cleaning)

- 12,575 transactions
- 8 product categories, 25 items per category
- Columns: transaction ID, customer ID, category, item, price per unit, quantity, total spent, payment method, location, transaction date, discount applied

## Data Cleaning Process
Full script: [`sql/01_data_cleaning.sql`](sql/01_data_cleaning.sql)

Key steps:
- Diagnosed and fixed an incomplete import — MySQL's strict mode was silently rejecting rows with blank numeric values during the standard import wizard. Resolved by switching to `LOAD DATA INFILE` with explicit `NULLIF()` handling to correctly convert blanks to true NULLs.
- Renamed columns to snake_case for cleaner, more consistent querying.
- Converted `transaction_date` from text to a proper `DATE` type.
- Verified that `price_per_unit x quantity = total_spent` held true across all complete rows before relying on that formula to recover missing values.
- Recovered missing `price_per_unit` values (609 rows) using `price = total_spent / quantity`.
- Discovered that `category` + `price_per_unit` uniquely determines `item`. Verified this relationship held with zero exceptions across the dataset, then used it to fully recover all 1,213 missing `item` values.
- Investigated missing `discount_applied` values (~33% of the dataset) for clustering by category; found the missingness evenly distributed with no pattern, so left as NULL rather than guessing.
- Left 604 rows with both `quantity` and `total_spent` missing as NULL, since one equation (price x quantity = total) cannot solve for two unknowns simultaneously.

## Key Findings
Full script: [`sql/02_exploratory_analysis.sql`](sql/02_exploratory_analysis.sql)

- Total revenue: $1,552,071 across 11,971 transactions with known totals (604 transactions excluded due to unrecoverable spend data).
- Average transaction value: $129.65.
- Revenue is evenly distributed across all 8 categories (~15% spread between highest and lowest) — no single category dominates.
- Butchers, Electric Household Essentials, and Beverages are the strongest categories by both total revenue and average transaction value.
- Furniture generates high total revenue primarily through transaction volume rather than higher-value purchases — its average spend ranks lower despite tying for the most transactions.
- Customer spend is broadly even across all 25 customers ($57K-$68K range); differences come mainly from purchase frequency, not spend per visit.
- Payment method (Cash, Digital Wallet, Credit Card) shows no meaningful effect on spend behavior.
- Online vs. in-store purchases show only a marginal difference in average spend.
- January is consistently the strongest sales month every year in the dataset (2022-2024) — a clear, repeatable seasonal pattern. Outside of January, monthly revenue stays fairly flat.
- Discount usage shows no meaningful effect on spend or quantity purchased.

## What's Next
- Build a visual dashboard (Tableau Public / Power BI / Looker Studio)
- Continue building SQL and analytics skills through further coursework
