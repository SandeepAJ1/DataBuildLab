-- Databricks notebook source
-- MAGIC %md
-- MAGIC # 11_dashboard_and_genie  (Module 11: AI/BI dashboards and Genie)
-- MAGIC The dataset queries for the dashboard, and the instructions and benchmark questions for the Genie Agent.
-- MAGIC Run 30_gold first.

-- COMMAND ----------
USE CATALOG workspace;
USE SCHEMA shoplite;

-- COMMAND ----------
-- MAGIC %md
-- MAGIC ## Dashboard datasets
-- MAGIC In the dashboard, open the **Data** tab, click **Add data**, and pick the gold tables, or paste these queries.

-- COMMAND ----------
-- Counters: orders, revenue, average order value
SELECT * FROM gold_kpis;

-- COMMAND ----------
-- Line chart: daily revenue, Dec 1 - Dec 14
SELECT order_date, revenue FROM gold_daily_revenue ORDER BY order_date;

-- COMMAND ----------
-- Bar chart: revenue by city
SELECT city, revenue FROM gold_city_revenue ORDER BY revenue DESC;

-- COMMAND ----------
-- Bar chart: revenue by category
SELECT category, revenue FROM gold_category_revenue ORDER BY revenue DESC;

-- COMMAND ----------
-- Table: top 5 products
SELECT * FROM gold_top_products;

-- COMMAND ----------
-- MAGIC %md
-- MAGIC ## Genie Agent setup
-- MAGIC 1. Sidebar → **Genie Agents** → **New**. Pick only the 5 gold tables (keep an agent to around 5 tables or fewer).
-- MAGIC 2. If Genie Code suggests table descriptions and example questions, read them carefully before you accept them.
-- MAGIC 3. **Configure → Instructions**, paste:
-- MAGIC
-- MAGIC ```
-- MAGIC Revenue excludes cancelled orders.
-- MAGIC All amounts are in Indian rupees (₹).
-- MAGIC Weeks start on Monday.
-- MAGIC ```
-- MAGIC
-- MAGIC 4. Add the trusted SQL answer below as an example question: **Which city had the highest revenue?**
-- MAGIC 5. Test a tricky question: **How many orders were returned?** There is no returned status in this data, so a good agent says it can't answer.

-- COMMAND ----------
-- Trusted answer: Which city had the highest revenue?  (Mumbai, ₹8,33,878)
SELECT city, revenue FROM gold_city_revenue
ORDER BY revenue DESC LIMIT 1;

-- COMMAND ----------
-- MAGIC %md
-- MAGIC ## Benchmarks
-- MAGIC **Benchmarks** tab → add each question with its SQL answer → **Run benchmarks**. Run them again every time you change the instructions.

-- COMMAND ----------
-- Which city had the highest revenue?
SELECT city, revenue FROM gold_city_revenue ORDER BY revenue DESC LIMIT 1;

-- COMMAND ----------
-- Average order value?
SELECT avg_order_value FROM gold_kpis;

-- COMMAND ----------
-- Revenue on December 7?
SELECT revenue FROM gold_daily_revenue WHERE order_date = DATE'2026-12-07';

-- COMMAND ----------
-- Top product by units?
SELECT product_name, units FROM gold_top_products ORDER BY units DESC LIMIT 1;

-- COMMAND ----------
-- Show daily revenue as a line chart
SELECT order_date, revenue FROM gold_daily_revenue ORDER BY order_date;
