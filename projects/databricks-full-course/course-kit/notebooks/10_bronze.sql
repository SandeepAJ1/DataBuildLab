-- Databricks notebook source
-- MAGIC %md
-- MAGIC # 10_bronze  (Module 6)

-- COMMAND ----------
USE CATALOG workspace; USE SCHEMA shoplite;
CREATE OR REPLACE TABLE bronze_orders AS
SELECT *,
       _metadata.file_name AS source_file,
       current_timestamp() AS ingested_at
FROM read_files('/Volumes/workspace/shoplite/raw/orders/', format => 'json');

-- COMMAND ----------
SELECT COUNT(*) AS rows, COUNT(DISTINCT source_file) AS files FROM bronze_orders;   -- 6368, 14
SELECT order_id, status, updated_at, source_file FROM bronze_orders WHERE order_id = 'ORD-100006';
