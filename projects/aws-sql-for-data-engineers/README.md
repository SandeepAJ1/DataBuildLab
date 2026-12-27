# AWS for Data Engineers 2027 | SQL on S3 + Athena (Free Plan, Real Project)

Learn SQL on AWS the way data engineers use it at work: put real data in S3 and query it with Athena, all on the AWS Free plan. In about 30 minutes you build a complete project, ShopLite: profile messy order files, remove duplicates with ROW_NUMBER, clean and join tables, use window functions, add data quality checks, then make it fast and cheap with Parquet, partitions, an incremental load and Apache Iceberg (MERGE, time travel, DELETE). The whole project costs less than a rupee.  

Free practice kit (data + 9 SQL files + expected results):  
https://github.com/SandeepAJ1/DataBuildLab/tree/main/projects/aws-sql-for-data-engineers  

What you'll learn  
- Which AWS service to use for SQL: RDS vs Athena vs Redshift
- How new AWS accounts work now: $100 credits (up to $200), Free plan vs Paid plan, no surprise bills
- Zero spend budget, MFA and why you never share access keys
- S3 data lake layout: buckets, folders (prefixes), objects, raw vs silver vs gold
- Athena: external tables, JSON and CSV, the Glue Data Catalog, schema on read, pay per data scanned
- Data engineer SQL: profiling, duplicates, ROW_NUMBER dedupe, CASE WHEN, CTEs, RANK, LAG, running totals, anti joins
- Parquet + partitions with CTAS, incremental INSERT, partition pruning
- Iceberg tables: MERGE (upsert), time travel, DELETE
- 5 Athena errors and the fixes
- 7 interview questions

Chapters  
00:00 Part 1: Which AWS service for SQL: RDS vs Athena vs Redshift  
02:12 Our project: ShopLite  
03:17 Part 2: How to get AWS now: credits, Free plan, budget  
03:40 Free plan vs Paid plan  
05:45 Zero spend budget  
06:33 Part 3: S3 data lake: bucket, folders, upload  
08:47 Part 4: Athena: first tables and queries  
10:27 CREATE EXTERNAL TABLE (JSON)  
12:39 First query + data scanned  
13:22 Part 5: The SQL a data engineer writes  
14:12 Find duplicates  
15:52 Remove duplicates with ROW_NUMBER  
17:21 Join + revenue by city  
18:24 Top product per category (RANK)  
19:24 LAG + running total  
20:12 Data quality checks  
21:06 Part 6: Fast and cheap: Parquet, partitions, Iceberg  
21:53 CTAS: Parquet + partitions  
22:52 Incremental load  
23:21 Proof: 100x less data scanned  
24:25 Apache Iceberg  
25:08 MERGE (upsert)  
26:22 Part 7: 5 Athena errors and the fixes  
27:53 Part 8: Redshift, RDS + 7 interview questions  
29:40 Interview questions  
31:06 Part 9: Clean up and recap  

Key numbers from the project  
- 6,368 raw rows → 5,857 clean orders (135 bad rows, 376 old versions)
- Electronics revenue on raw data: ₹19,30,698 vs clean ₹16,70,945 (about 15.5% too high)
- Dec 9 query: 1.25 MB scanned on raw JSON vs a few KB on partitioned Parquet

Notes  
- AWS rules shown are for new accounts as of December 2026 (credits, Free plan, sign up). They can change, so check the AWS pages before you start.
- Athena bills about $5 per TB scanned in many Regions, with a 10 MB minimum per query. Always run the clean up at the end.
- Console screens in this video are recreated for teaching, and the voice is AI-generated (a clone of my own voice).

More from DataBuildLab  
- Databricks Full Course (same ShopLite data): https://youtu.be/iG7rLuMk-bs
- GitHub (all projects): https://github.com/SandeepAJ1/DataBuildLab

If this helped you, subscribe, and comment "done" when you finish the project.  

#AWS #SQL #DataEngineering #Athena #AmazonS3 #DataEngineer #Iceberg
