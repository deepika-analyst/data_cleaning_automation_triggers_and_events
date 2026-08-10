# ==============================================================================
# PROJECT: Automated Data Cleaning & ETL Pipeline
# DATASET: US Household Income
# PURPOSE: Advanced SQL Learning Project (Procedures, Triggers, Events, & Windows)
# ==============================================================================

-- Create the final clean staging table structure
CREATE TABLE IF NOT EXISTS `us_household_income_cleant` (
  `row_id` INT DEFAULT NULL,
  `id` INT DEFAULT NULL,
  `State_Code` INT DEFAULT NULL,
  `State_Name` TEXT,
  `State_ab` TEXT,
  `County` TEXT,
  `City` TEXT,
  `Place` TEXT,
  `Type` TEXT,
  `Primary` TEXT,
  `Zip_Code` INT DEFAULT NULL,
  `Area_Code` INT DEFAULT NULL,
  `ALand` INT DEFAULT NULL,
  `AWater` INT DEFAULT NULL,
  `Lat` DOUBLE DEFAULT NULL,
  `Lon` DOUBLE DEFAULT NULL,
  `Timestamp` TIMESTAMP DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;


# ------------------------------------------------------------------------------
# 1. STORED PROCEDURE: THE ETL & DATA CLEANING ENGINE
# ------------------------------------------------------------------------------
DELIMITER /

DROP PROCEDURE IF EXISTS copy_and_clean_data/

CREATE PROCEDURE copy_and_clean_data()
BEGIN
    -- Step A: Clear out old data from the clean table for a fresh pipeline run
    TRUNCATE TABLE us_household_income_cleant;

    -- Step B: Ingest data from raw table and generate a processing timestamp
    INSERT INTO us_household_income_cleant (
        row_id, id, State_Code, State_Name, State_ab, County, City, Place, 
        `Type`, `Primary`, Zip_Code, Area_Code, ALand, AWater, Lat, Lon, `Timestamp`
    )
    SELECT 
        row_id, id, State_Code, State_Name, State_ab, County, City, Place, 
        `Type`, `Primary`, Zip_Code, Area_Code, ALand, AWater, Lat, Lon, CURRENT_TIMESTAMP() 
    FROM us_household_income;

    -- Step C: Advanced Deduplication using Window Functions (ROW_NUMBER)
    DELETE FROM us_household_income_cleant 
    WHERE row_id IN (
        SELECT row_id FROM (
            SELECT row_id, 
                   ROW_NUMBER() OVER (PARTITION BY id ORDER BY `Timestamp` DESC) AS row_num 
            FROM us_household_income_cleant
        ) duplicates 
        WHERE row_num > 1
    );

    -- Step D: Data Transformation & Typo Correction
    UPDATE us_household_income_cleant SET State_Name = 'Georgia' WHERE State_Name = 'georia';
    UPDATE us_household_income_cleant SET State_Name = UPPER(State_Name);
    UPDATE us_household_income_cleant SET County     = UPPER(County);
    UPDATE us_household_income_cleant SET City       = UPPER(City);
    UPDATE us_household_income_cleant SET Place      = UPPER(Place);
    UPDATE us_household_income_cleant SET `Type`     = 'CDP' WHERE `Type` = 'CPD';
    UPDATE us_household_income_cleant SET `Type`     = 'Borough' WHERE `Type` = 'Boroughs';
END /

DELIMITER ;

-- Manually test the pipeline execution
CALL copy_and_clean_data();


# ------------------------------------------------------------------------------
# 2. AUTOMATION: SCHEDULER EVENT
# ------------------------------------------------------------------------------
-- Ensure your MySQL Event Scheduler is turned ON globally
SET GLOBAL event_scheduler = ON;

DROP EVENT IF EXISTS data_cleaning_event;

DELIMITER /
CREATE EVENT data_cleaning_event
ON SCHEDULE EVERY 2 MINUTE
DO 
BEGIN
    CALL copy_and_clean_data();
    -- Safely disable itself after the initial test run inside the execution block
    ALTER EVENT data_cleaning_event DISABLE;
END /
DELIMITER ;


# ------------------------------------------------------------------------------
# 3. AUTOMATION: REAL-TIME RAW DATA STANDARDIZATION TRIGGER
# ------------------------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_clean_raw_data_insert;

DELIMITER /
-- A BEFORE trigger cleans incoming raw data directly *before* it breaks database rules
CREATE TRIGGER trg_clean_raw_data_insert
BEFORE INSERT ON us_household_income
FOR EACH ROW 
BEGIN
    -- Instantly fixes case sensitivity and minor typos as data flows in
    IF NEW.State_Name = 'georia' THEN
        SET NEW.State_Name = 'GEORGIA';
    ELSE
        SET NEW.State_Name = UPPER(NEW.State_Name);
    END IF;
    
    SET NEW.County = UPPER(NEW.County);
    SET NEW.City   = UPPER(NEW.City);
    SET NEW.Place  = UPPER(NEW.Place);
    
    IF NEW.Type = 'CPD' THEN SET NEW.Type = 'CDP'; END IF;
    IF NEW.Type = 'Boroughs' THEN SET NEW.Type = 'Borough'; END IF;
END /
DELIMITER ;


# ------------------------------------------------------------------------------
# 4. TESTING, VERIFICATION & DISCOVERY QUERIES
# ------------------------------------------------------------------------------

-- Test Insert: Insert a record with raw typos to see the TRIGGER auto-clean it
INSERT INTO us_household_income 
(`row_id`, `id`, `State_Code`, `State_Name`, `State_ab`, `County`, `City`, `Place`, `Type`, `Primary`, `Zip_Code`, `Area_Code`, `ALand`, `AWater`, `Lat`, `Lon`) 
VALUES 
('99999', '1026', '1', 'georia', 'AL', 'autauga county', 'elmore', 'autaugaville', 'CPD', 'Track', '36025', '334', '8020338', '60048', '32.4473511', '-86.4768097');

-- Verify Trigger Action on the Raw Table (Should show clean, uppercase fields)
SELECT * FROM us_household_income WHERE row_id = 99999;

-- Re-run ETL Pipeline to sweep the new test record into the clean environment
CALL copy_and_clean_data();

-- Check for remaining duplicates in Staging (Target is 0 rows)
SELECT id, Row_no FROM (
    SELECT id, ROW_NUMBER() OVER(PARTITION BY id ORDER BY id) AS Row_no 
    FROM us_household_income_cleant
) AS row_table WHERE Row_no > 1;

-- Compare row counts to confirm pipeline deduplication worked
SELECT COUNT(*) AS total_raw_rows FROM us_household_income;
SELECT COUNT(*) AS total_clean_rows FROM us_household_income_cleant;
