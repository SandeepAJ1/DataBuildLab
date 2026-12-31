# DataBuildLab · PySpark Full Course: one project on your laptop and on Databricks

The ShopLite project from the video: 14 days of messy order files → clean revenue by city, with every row accounted for.
The same code runs on a laptop (PySpark 4.3) and on Databricks Free Edition (serverless).

## What's inside
| Path | What it is |
|---|---|
| `data/orders/` | 14 daily JSON files, 6,368 rows (duplicates, late updates, bad rows on purpose) |
| `data/customers.csv`, `data/products.csv` | 800 customers (messy cities), 20 products with prices in ₹ |
| `data/customers_updates.csv` | 5 updated/new customers (the duplicate-key trap, chapter 8) |
| `data/data_bad/orders_bad.json` | a file with one broken line (chapter 3) |
| `data/data_nested/carts.json` | nested JSON carts (chapter 6) |
| `shoplite.py` | the final pipeline: read → clean → join → revenue by city, with checks |
| `test_shoplite.py` | pytest tests on tiny data (chapter 19) |
| `pandas_compare.py` | the same pipeline in pandas (chapter 11) |
| `notebooks/01…06` | every cell from the video, in the order it was run |
| `databricks/shoplite_databricks.py` | the Databricks notebook version (import it into your workspace) |

## Laptop setup
```bash
python -m venv .venv
source .venv/bin/activate          # Windows: .venv\Scripts\activate
pip install -r requirements.txt
java -version                      # needs Java 17, 21 or 25
spark-submit shoplite.py data      # or: python shoplite.py data
pytest -q
jupyter lab                        # then open notebooks/
```

## Databricks Free Edition setup
1. Catalog → `workspace` → create schema `shoplite`, then a volume `raw` inside it.
2. Upload everything from `data/` into `/Volumes/workspace/shoplite/raw/` (keep the `orders/` folder).
3. Import `shoplite.py` and `databricks/shoplite_databricks.py` into one workspace folder and run the notebook.

## Numbers you should get
| Check | Value |
|---|---|
| order rows / files | 6,368 / 14 |
| after dropping exact copies | 6,312 |
| distinct orders (latest version each) | 5,983 |
| clean / quarantine | 5,857 / 126 (76 bad quantity, 50 missing customer) |
| sales (not cancelled) | 5,379 orders |
| raw quick sum (wrong) | ₹51,11,775 |
| real revenue | ₹43,92,559 |
| top city | Mumbai: 978 orders, ₹8,24,978 |
| Electronics share | ₹16,70,945 (38.0%) |
| UPI revenue | ₹23,53,712 from 2,958 orders |
| JSON vs Parquet (raw orders) | 1,282 KB vs 146 KB |
| partitionBy files: before / after repartition("day") | 2,376 / 14 |
| streaming runs | 1,337 → 0 new → 436 new (1,773 total) |

Timings in the video were measured on a small 2-core machine and will be different on yours.
These numbers come from this course's pipeline; the Databricks full course quarantines raw rows before de-duplicating and changes one price, so a few of its numbers differ on purpose.
