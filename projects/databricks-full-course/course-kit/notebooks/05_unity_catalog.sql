-- Databricks notebook source
-- MAGIC %md
-- MAGIC # 05_unity_catalog  (Module 5: Unity Catalog)
-- MAGIC Three-part names, information_schema, views, permissions, comments and tags.
-- MAGIC Run 01_explore first, so the `customers` table exists.

-- COMMAND ----------
USE CATALOG workspace;
USE SCHEMA shoplite;

-- COMMAND ----------
-- MAGIC %md
-- MAGIC ## Three-part names: catalog.schema.table
-- MAGIC A full name works from any notebook, whatever catalog or schema you're in.

-- COMMAND ----------
SELECT * FROM workspace.shoplite.customers LIMIT 5;

-- COMMAND ----------
-- MAGIC %md
-- MAGIC ## information_schema: tables that describe your tables

-- COMMAND ----------
SELECT table_name, table_type
FROM workspace.information_schema.tables
WHERE table_schema = 'shoplite';

-- COMMAND ----------
-- MAGIC %md
-- MAGIC ## A view without the names
-- MAGIC Share customer data without personal details.

-- COMMAND ----------
CREATE OR REPLACE VIEW customers_public AS
SELECT customer_id, city, signup_date
FROM customers;

-- COMMAND ----------
SELECT * FROM customers_public LIMIT 3;

-- COMMAND ----------
-- MAGIC %md
-- MAGIC ## Permissions
-- MAGIC Someone needs all three grants to read the view: USE CATALOG, USE SCHEMA and SELECT.
-- MAGIC Change `analysts` to a group (or a user's email) that exists in your workspace. Grant to groups, not to people.

-- COMMAND ----------
GRANT USE CATALOG ON CATALOG workspace TO `analysts`;
GRANT USE SCHEMA ON SCHEMA workspace.shoplite TO `analysts`;
GRANT SELECT ON VIEW workspace.shoplite.customers_public TO `analysts`;

-- COMMAND ----------
SHOW GRANTS ON VIEW customers_public;

-- COMMAND ----------
-- MAGIC %md
-- MAGIC ## Comments: explain a table and its columns

-- COMMAND ----------
COMMENT ON TABLE customers IS
  'One row per customer, cleaned city names';

-- COMMAND ----------
ALTER TABLE customers ALTER COLUMN city
  COMMENT 'City name, standardised spelling';

-- COMMAND ----------
-- MAGIC %md
-- MAGIC ## Tags: label a table so people can search for it

-- COMMAND ----------
ALTER TABLE customers SET TAGS ('pii' = 'true');

-- COMMAND ----------
DESCRIBE TABLE EXTENDED customers;
