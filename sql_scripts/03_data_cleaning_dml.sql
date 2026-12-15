SET SQL_SAFE_UPDATES = 0;

-- Step 0: Creating a Temporarily VARCHAR for not getting error on text comparison.
ALTER TABLE raw_startup_funding
MODIFY amount_usd VARCHAR(255),
MODIFY deal_date VARCHAR(255);

-- Task 3.1: Deleting the null rows.
DELETE FROM raw_startup_funding
WHERE
    startup_name IS NULL
    OR deal_date IS NULL;

-- Task 3.2 (1): Standardizing the name of cities (Fixed with % wildcards for hidden spaces).
UPDATE raw_startup_funding
SET
    city = 'Gurugram'
WHERE
    city LIKE '%Gurga%';

UPDATE raw_startup_funding
SET
    city = 'Bengaluru'
WHERE
    city LIKE '%Bangalore%'
    OR city LIKE '%Bengaluru%'
    OR city LIKE '%Benguluru%';

UPDATE raw_startup_funding
SET
    city = 'New Delhi'
WHERE
    city LIKE '%Delhi%';

UPDATE raw_startup_funding
SET
    city = 'Mumbai'
WHERE
    city LIKE '%Bombay%'
    OR city LIKE '%Mumbai%';

UPDATE raw_startup_funding
SET
    city = NULL
WHERE
    TRIM(city) IN ('nan', 'N/A', '');

-- Task 3.2 (2): Standardizing Industry & Sub-vertical
UPDATE raw_startup_funding
SET
    industry_vertical = 'E-Commerce'
WHERE
    industry_vertical LIKE '%commerce%';

UPDATE raw_startup_funding
SET
    sub_vertical = NULL
WHERE
    TRIM(sub_vertical) IN ('nan', 'N/A', '');

-- Task 3.2 (3): Cleaning the amount_usd
UPDATE raw_startup_funding
SET
    amount_usd = NULL
WHERE
    TRIM(amount_usd) IN (
        'Undisclosed',
        'unknown',
        'N/A',
        'Unknown',
        'nan',
        ''
    );

UPDATE raw_startup_funding
SET
    amount_usd =
REPLACE (
        REPLACE (amount_usd, ',', ''),
            '+',
            ''
    )
WHERE
    amount_usd LIKE '%,%'
    OR amount_usd LIKE '%+%';

UPDATE raw_startup_funding
SET
    amount_usd = TRIM(
        REGEXP_REPLACE(amount_usd, '[^0-9.]', '')
    )
WHERE
    amount_usd IS NOT NULL;

UPDATE raw_startup_funding
SET
    amount_usd = NULL
WHERE
    amount_usd = ''
    OR amount_usd = '.';

-- Task 3.2 (4): Cleaning the deal_date
UPDATE raw_startup_funding
SET
    deal_date = '05/07/2018'
WHERE
    deal_date LIKE '%05/072018%';

UPDATE raw_startup_funding
SET
    deal_date = '12/05/2015'
WHERE
    deal_date LIKE '%12/05.2015%';

UPDATE raw_startup_funding
SET
    deal_date = '10/07/2015'
WHERE
    deal_date LIKE '%10/7/2015%';

UPDATE raw_startup_funding
SET
    deal_date = '22/01/2015'
WHERE
    deal_date LIKE '%22/01//2015%';

UPDATE raw_startup_funding
SET
    deal_date = STR_TO_DATE(
        REPLACE (TRIM(deal_date), '.', '/'),
            '%d/%m/%Y'
    )
WHERE
    deal_date LIKE '%.%';

UPDATE raw_startup_funding
SET
    deal_date = STR_TO_DATE(TRIM(deal_date), '%d/%m/%Y')
WHERE
    deal_date LIKE '%/%/%';

-- Finally: Data types change karein
ALTER TABLE raw_startup_funding
MODIFY amount_usd DECIMAL(18, 2),
MODIFY deal_date DATE;

-- =========================================================================
-- Task 3.3 : Reset & Migrate Clean Data to Relational Tables
-- =========================================================================

-- Purane uncleaned data ko clear karein taaki fresh clean data insert ho
SET FOREIGN_KEY_CHECKS = 0;

TRUNCATE TABLE funding_deals;

TRUNCATE TABLE startups;

TRUNCATE TABLE industries;

SET FOREIGN_KEY_CHECKS = 1;

UPDATE raw_startup_funding
SET
    industry_vertical = 'Unknown'
WHERE
    industry_vertical IS NULL
    OR TRIM(industry_vertical) IN ('', 'nan', 'N/A');

-- 1. Create list of Unique industries.
INSERT IGNORE INTO
    industries (industry_vertical)
SELECT DISTINCT
    TRIM(industry_vertical)
FROM raw_startup_funding;

-- 2. Har startup ka 1 unique record create and adding industry_id.
INSERT INTO
    startups (
        startup_name,
        city,
        sub_vertical,
        industry_id
    )
SELECT TRIM(r.startup_name), MAX(TRIM(r.city)), MAX(TRIM(r.sub_vertical)), MAX(i.industry_id)
FROM
    raw_startup_funding AS r
    JOIN industries AS i ON i.industry_vertical = TRIM(r.industry_vertical)
GROUP BY
    TRIM(r.startup_name);

-- 3. Adding all funding deals and startup_id.
INSERT INTO
    funding_deals (
        startup_id,
        deal_date,
        investors_name,
        investment_type,
        amount_usd
    )
SELECT s.startup_id, r.deal_date, TRIM(r.investors_name), TRIM(r.investment_type), r.amount_usd
FROM
    raw_startup_funding AS r
    JOIN startups AS s ON TRIM(r.startup_name) = s.startup_name;

SELECT COUNT(*) AS Row_data_Count FROM raw_startup_funding;

SELECT COUNT(*) AS Funding_data_Count FROM funding_deals;

SET SQL_SAFE_UPDATES = 1;
/* ============================================================================
   PHASE 6: PROJECT DOCUMENTATION & DATA ENGINEERING PIPELINE
   Database: startup_ecosystem_db | Engine: MySQL 8.0
   ============================================================================

   1. PROJECT OBJECTIVE
   --------------------
   The objective of this project is to transform a raw, uncleaned Indian startup
   funding CSV dataset into a normalized relational database (`startup_ecosystem_db`)
   and extract actionable business insights on funding trends, top startup hubs,
   dominant industry verticals, and active investors using SQL.

   ----------------------------------------------------------------------------

   2. DATABASE SCHEMA & DATA INGESTION (FLAT CSV TO 3 RELATIONAL TABLES)
   ----------------------------------------------------------------------------
   - Step 1 (Staging Table): Created `raw_startup_funding` with VARCHAR columns
     matching the exact structure of the raw CSV file to prevent import failures.
   - Step 2 (Bulk Data Load): Imported the raw CSV records into the staging
     table using `LOAD DATA LOCAL INFILE`:

       SHOW GLOBAL VARIABLES LIKE 'local_infile';
       SET GLOBAL local_infile = 1;

       LOAD DATA LOCAL INFILE 'YOUR_FILE_PATH.csv'
       INTO TABLE raw_startup_funding
       FIELDS TERMINATED BY ','
       ENCLOSED BY '"'
       LINES TERMINATED BY '\r\n'
       IGNORE 1 LINES (
           `COLUMN_1`,
           `COLUMN_2`,
           `COLUMN_3`,
           `COLUMN_4`,
           `COLUMN_5`,
           `COLUMN_6`,
           `COLUMN_7`
       );

   - Step 3 (Schema Cleanup): Renamed all raw columns into clean, standardized
     snake_case column names.
   - Step 4 (Normalization): Split the cleaned flat staging table into 3
     normalized relational tables to eliminate data redundancy:
       1. `industries`    -> Unique standardized industry verticals
       2. `startups`      -> Unique startup profiles mapped to `industry_id`
       3. `funding_deals` -> Individual funding rounds mapped to `startup_id`

   ----------------------------------------------------------------------------

   3. DATA CLEANING & STANDARDIZATION STEPS (`03_data_cleaning_dml.sql`)
   ----------------------------------------------------------------------------
   1. Column Renaming: Replaced raw CSV column headers with descriptive SQL names.
   2. Null & Corrupt Record Removal: Deleted empty rows and invalid entries.
   3. City Standardization: Unified spelling variations (e.g., 'Bangalore' and
      'Benguluru' standardized to 'Bengaluru') and excluded foreign locations.
   4. Industry Standardization: Cleaned inconsistent `industry_vertical` labels.
   5. Currency Formatting (`amount_usd`): Stripped commas and non-numeric text,
      then cast values to `DECIMAL(18,2)`.
   6. Date Standardization (`deal_date`): Corrected malformed date strings,
      hidden unicode characters, and separators before converting to MySQL `DATE`:

       -- Fixing malformed date entries
       UPDATE raw_startup_funding SET deal_date = '05/07/2018' WHERE deal_date = '05/072018';
       UPDATE raw_startup_funding SET deal_date = '12/05/2015' WHERE deal_date = '12/05.2015';
       UPDATE raw_startup_funding SET deal_date = '10/07/2015' WHERE deal_date = '\\xc2\\xa010/7/2015';
       UPDATE raw_startup_funding SET deal_date = '22/01/2015' WHERE deal_date = '22/01//2015';

       -- Converting standardized strings into MySQL DATE format
       UPDATE raw_startup_funding
       SET deal_date = STR_TO_DATE(REPLACE(deal_date, '.', '/'), '%d/%m/%Y')
       WHERE deal_date LIKE '%.%';

       UPDATE raw_startup_funding
       SET deal_date = STR_TO_DATE(deal_date, '%d/%m/%Y')
       WHERE deal_date LIKE '%/%/%';

============================================================================ */
