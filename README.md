# DataBuildLab

**LEARN • BUILD • GROW**

Code and practice data for the [DataBuildLab YouTube channel](https://www.youtube.com/@DataBuildLab): AWS, Databricks, dbt and Snowflake, machine learning and data engineering.

Every video has its own folder under `projects/`. The folder's README has the video description, and its kit has the files you need to follow along.

## Projects

| Video | Files to follow along |
|---|---|
| [How Scam Money Moves: Fraud Detection ML Project](projects/cyber-fraud-backend) | Synthetic 4-bank sandbox (2 lakh transactions, 8 scam rings), notebook with real outputs, `fraudlab.py` (tracing, features, real-time checker), `make_data.py` |
| [PySpark Full Course for Beginners](projects/pyspark-full-course) | ShopLite data (14 days of orders + customers, products, broken and nested files), 6 notebooks, `shoplite.py` pipeline with tests, Databricks notebook |
| [AWS for Data Engineers: SQL on S3 + Athena](projects/aws-sql-for-data-engineers) | ShopLite data (JSON + CSV), 9 Athena SQL files with expected results |
| [Databricks Full Course for Beginners](projects/databricks-full-course) | ShopLite data (CSV + JSON) and notebooks for every module |
| [AI Gave the Wrong Answer (Databricks + SQL)](projects/ai-data-engineer-episode1) | Bakery duplicates SQL notebook |
| [Machine Learning from Zero, Part 2](projects/ml-from-zero-part2) | `loans.csv`, Jupyter notebook, `requirements.txt` |
| [Data Engineer Roadmap 2027](projects/data-engineer-roadmap-2027) | Video description |
| [Data Engineering Zero to Hero](projects/data-engineering-zero-to-hero) | Video description |
| [Anthropic Rattle Explained](projects/anthropic-rattle-explained) | Video description |

## Adding a new project

1. Copy `templates/new-project` to `projects/<short-name>` (lowercase, words joined with `-`).
2. Put the video description in its `README.md`, and the data, notebooks and code in `kit/`.
3. Add a row to the table above.

## About the data

All practice data is made up for teaching (ShopLite orders, bakery sales, loan applications). Use it freely to practise.
