# DataBuildLab – Databricks Full Course for Beginners: ShopLite kit

## What's inside
- `data/` – the ShopLite files: `customers.csv` (800), `products.csv` (20), `customers_updates.csv` (5, for MERGE), `orders/` (14 daily JSON files, 6,368 rows)
- `notebooks/` – one file per notebook in the course. Import them into your Databricks workspace (Workspace → your folder → Import).

## Setup (Databricks Free Edition)
1. Catalog → `workspace` → create schema `shoplite`, then a volume `raw` inside it.
2. Upload everything from `data/` into `/Volumes/workspace/shoplite/raw/` (keep the `orders/` folder).
3. Run the notebooks in order: 01 → 02 → 03 → 10 → 20 → 30 → 40. 04_streaming uses a `landing/` folder (see the notebook).
4. Pipeline (module 7): create an ETL pipeline, paste `shoplite_pipeline.sql`, and set its target schema to a new schema (for example `shoplite_pipeline`) so it doesn't overwrite the job tables.

## Numbers you should get
| Check | Value |
|---|---|
| bronze_orders rows / files | 6,368 / 14 |
| quarantine_orders | 80 bad quantity, 55 missing customer |
| silver_orders rows = distinct orders | 5,857 |
| gold_kpis | 5,379 orders, ₹44,34,909 revenue, ₹824 average order value |
| Electronics revenue (raw quick query vs gold) | ₹19,30,698 vs ₹16,70,945 |
