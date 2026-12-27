# DataBuildLab – Databricks Full Course for Beginners: ShopLite kit

## What's inside
- `data/` – the ShopLite files: `customers.csv` (800), `products.csv` (20), `customers_updates.csv` (5, for MERGE), `orders/` (14 daily JSON files, 6,368 rows)
- `notebooks/` – one file per notebook in the course. Import them into your Databricks workspace (Workspace → your folder → Import). Keep `utils.py` in the same folder.

| Module | Notebook |
|---|---|
| 2. Notebooks and SQL | `01_explore.sql` |
| 3. Spark and PySpark | `02_pyspark_basics.py` |
| 4. Delta Lake | `03_delta_lake.sql` |
| 5. Unity Catalog | `05_unity_catalog.sql` |
| 6. Project part 1: bronze and silver | `10_bronze.sql`, `20_silver.sql` |
| 7. Project part 2: gold, jobs and pipelines | `30_gold.sql`, `shoplite_pipeline.sql` |
| 8. Job-ready notebooks | `08_job_ready.sql`, `utils.py` |
| 9. Streaming with Auto Loader | `04_streaming.py` |
| 10. Advanced SQL | `40_advanced_sql.sql` |
| 11. Dashboards and Genie | `11_dashboard_and_genie.sql` |
| 12. Common errors | `12_common_errors.sql` (cells fail on purpose: run them one at a time) |

## Setup (Databricks Free Edition)
1. Catalog → `workspace` → create schema `shoplite`, then a volume `raw` inside it.
2. Upload everything from `data/` into `/Volumes/workspace/shoplite/raw/` (keep the `orders/` folder).
3. Run the notebooks in course order: 01 → 02 → 03 → 05 → 10 → 20 → 30 → 08 → 04 → 40 → 11 → 12. 04_streaming uses a `landing/` folder (see the notebook).
4. Pipeline (module 7): create an ETL pipeline, paste `shoplite_pipeline.sql`, and set its target schema to a new schema (for example `shoplite_pipeline`) so it doesn't overwrite the job tables.
5. Permissions (modules 5 and 12): change `analysts` to a group or user that exists in your workspace.

## Numbers you should get
These assume you ran the notebooks in course order. `03_delta_lake` changes the Ceramic Mug price to ₹449 (it stays after the RESTORE), and the gold numbers include that, just like in the video.

| Check | Value |
|---|---|
| bronze_orders rows / files | 6,368 / 14 |
| quarantine_orders | 80 bad quantity, 55 missing customer |
| silver_orders rows = distinct orders | 5,857 |
| gold_kpis | 5,379 orders, ₹44,34,909 revenue, ₹824 average order value |
| Top city in gold_city_revenue | Mumbai, ₹8,33,878 |
| bronze_orders rows for run_date 2026-12-09 (module 8) | 419 |
| Electronics revenue (raw quick query vs gold) | ₹19,30,698 vs ₹16,70,945 |
