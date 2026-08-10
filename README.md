# Automated SQL Data Cleaning & ETL Pipeline

An advanced database engineering project that automates the extraction, transformation, and loading (ETL) of raw US household income data. This project replaces manual data preparation by implementing automated database routines to ensure production-ready data quality.

## 📌 Project Overview

Data cleaning is often the most time-consuming part of data engineering and analytics. This project addresses that bottleneck by building a fully automated data pipeline directly inside a **MySQL** database. 

The pipeline ingests raw, messy US household income data, purges duplicate records, standardizes structural text/geographical errors, logs execution timestamps, and uses automated database event handlers to maintain data integrity in real-time.

## 🛠️ Tech Stack & SQL Concepts Used

*   **Database Engine:** MySQL (InnoDB)
*   **Window Functions:** `ROW_NUMBER()`, `OVER()`, `PARTITION BY` (For advanced deduplication)
*   **Database Automation:** Stored Procedures (`CREATE PROCEDURE`), Event Schedulers (`CREATE EVENT`), and Triggers (`CREATE TRIGGER`)
*   **Data Transformation:** String Manipulation Functions (`UPPER()`, `SET`, `UPDATE`)

## 🚀 Key Pipeline Features

1. **Automated Stored Procedures:** Encapsulates the entire ETL logic to pull raw data, insert it into a structured staging environment, and apply cleaning rules in one single command.
2. **Advanced Deduplication:** Utilizes a window function subquery to assign row numbers to duplicate IDs based on timestamps, allowing the pipeline to safely purge redundant rows without losing original data.
3. **Data Standardization & Type Fixing:** 
    * Normalizes geographic strings (`County`, `City`, `Place`, `State_Name`) to uppercase to eliminate case-sensitivity mismatches.
    * Automatically fixes structural typos (e.g., transforming `'georia'` to `'Georgia'`, and standardizing location types like `'Boroughs'` to `'Borough'`).
4. **Scheduled Execution:** Deploys a MySQL `EVENT` scheduler to run data maintenance jobs automatically on a recurring routine timeline.
5. **Real-time Event Triggers:** Implements database `TRIGGERS` to watch the raw target table and immediately clean incoming data packets upon injection.

## 📂 Repository Structure

*   `data_pipeline.sql` - The main SQL script containing the table structures, stored procedures, automation events, triggers, and validation queries.
*   `README.md` - Documentation of the architecture and project configuration.

## 💻 Getting Started & Setup

### Prerequisites
*   MySQL Server (v8.0 or higher recommended for Window Function support)
*   A tool to interface with your database (MySQL Workbench, DBeaver, or command line)

### Installation Steps

1. **Clone the Repository:**
   ```bash
   git clone https://github.com
   ```

2. **Initialize the Raw Database:**
   Ensure you have your raw dataset loaded into a schema named `us_household_income2`.

3. **Execute the Pipeline Script:**
   Open `data_pipeline.sql` in your SQL editor and execute the complete script. This will:
   * Create the target clean table structure (`us_household_income_cleant`).
   * Compile the stored procedure `copy_and_clean_data`.
   * Initialize the automated Event and Trigger handlers.

4. **Run the Pipeline Manually:**
   ```sql
   CALL copy_and_clean_data();
   ```

## 📊 Verification & Debugging

The script includes built-in verification checks to ensure data pipeline success. Run these queries to check system status:

```sql
-- Check if duplicates still exist (Should return 0 rows)
SELECT id, Row_no 
FROM (SELECT id, ROW_NUMBER() OVER(PARTITION BY id ORDER BY id) AS Row_no FROM us_household_income_cleant) AS row_table 
WHERE Row_no > 1;

-- Compare row counts before and after cleaning
SELECT COUNT(id) FROM us_household_income;
SELECT COUNT(id) FROM us_household_income_cleant;
```

