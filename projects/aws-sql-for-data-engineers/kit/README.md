# AWS for Data Engineers: SQL on S3 + Athena (ShopLite project)

Practice kit for the DataBuildLab video **AWS for Data Engineers: SQL on S3 and Athena**.
Everything here runs on the AWS **Free plan** (S3, Glue Data Catalog and Athena). No servers and no access keys.

## What's inside

| Folder / file | What it is |
|---|---|
| `data/orders/` | 14 JSON-lines files, one per day (1–14 Dec 2026), 6,368 rows with duplicates and bad rows |
| `data/customers.csv` | 800 customers, 28 spellings of 10 cities, 12 empty cities |
| `data/products.csv` | 20 products with prices |
| `data/customers_updates.csv` | 5 changes for the MERGE demo (3 city moves, 2 new customers) |
| `sql/01_create_tables.sql` | Database + raw tables (JSON serde, CSV with header skip) |
| `sql/02_profile.sql` | Profiling: duplicates, status spellings, bad rows, cities |
| `sql/03_clean_and_dedupe.sql` | `orders_clean` view: ROW_NUMBER dedupe (no QUALIFY in Athena) |
| `sql/04_business_questions.sql` | Joins, CTEs, city fix, RANK, CASE WHEN, LAG, running total |
| `sql/05_quality_checks.sql` | Unique key, not null, anti join checks |
| `sql/06_parquet_partitions.sql` | CTAS to partitioned Parquet, incremental INSERT, gold table |
| `sql/07_iceberg_merge.sql` | Iceberg table, MERGE, time travel, DELETE |
| `sql/08_common_errors.sql` | 5 common Athena errors, broken and fixed |
| `sql/09_cleanup.sql` | Drop everything (then empty and delete the bucket) |

## Steps

1. **Budget first.** Billing and Cost Management → Budgets → Create budget → Use a template → **Zero spend budget** → your email.
2. **Create a bucket** in your project's Region (S3 → Create bucket). Choose the account regional namespace if you see the option. Keep *Block all public access* on.
3. **Upload the data** so each table has its own folder:
   ```
   raw/orders/              ← the 14 orders_2026-12-XX.json files
   raw/customers/           ← customers.csv
   raw/products/            ← products.csv
   raw/customers_updates/   ← customers_updates.csv
   ```
4. **Athena setup.** Open the Athena query editor. In the workgroup settings, set query results to **Athena managed** (no results bucket needed). Optional but recommended: under data usage controls set a per-query limit, for example 1 GB.
5. In every SQL file, **replace `YOUR-BUCKET-NAME`** with your bucket name (keep any suffix AWS added).
6. Run the files in order, **01 → 09**. Athena runs one statement at a time: select a statement, then choose **Run**.

## Expected results (check your work)

| Check | Expected |
|---|---|
| Raw rows / distinct orders | 6,368 / 5,983 |
| Order IDs with more than one row | 379 |
| Status values raw → after lower/trim | 8 → 4 |
| Bad quantity / no customer | 80 / 55 |
| Clean orders (`orders_clean`) | 5,857 (6,368 − 135 bad − 376 old versions) |
| Top city | Mumbai ₹8,24,978, then Bengaluru ₹7,35,190, Delhi ₹6,16,208 |
| Electronics raw vs clean | ₹19,30,698 vs ₹16,70,945 (raw ≈ 15.5% too high) |
| Top product | Wireless Earbuds ₹6,09,695 |
| Cancel rate by payment | UPI 8.4%, card 8.1%, COD 7.6% |
| Biggest daily jump / drop | Dec 10 +₹53,340 / Dec 9 −₹50,699 |
| Running total on Dec 14 | ₹43,92,559 (5,379 non-cancelled orders) |
| `orders_silver` after CTAS / after Dec 14 insert | 5,419 rows, 13 partitions / 5,857 rows, 14 partitions |
| Dec 9 total quantity (view vs silver) | 580 on both; compare *Data scanned* |
| Iceberg after MERGE / after DELETE | 802 / 801 customers; C0002 Delhi → Pune |

These numbers use the original `products.csv` prices. (The Databricks course changes one price in Module 4, so its totals are slightly different.)

## Cost

Athena bills for data scanned, with a 10 MB minimum per query. This whole lake is about 1.3 MB, so each query is billed at the minimum, a tiny fraction of a cent. DDL (CREATE/DROP) and failed queries are not billed. On the Free plan, usage comes out of your credits. Always run `09_cleanup.sql` and then empty and delete the bucket when you finish.

## Notes

- Athena has no `QUALIFY`: filter `ROW_NUMBER()` in an outer query.
- Strings use single quotes. Double quotes mean a column name.
- In CSV tables, empty values are empty strings `''`, not NULL.
- `MERGE`, `UPDATE`, `DELETE` and time travel need an Iceberg table.
- Dropping a table never deletes its files in S3.
