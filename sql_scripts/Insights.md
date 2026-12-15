# Indian Startup Funding Ecosystem — SQL Data Analysis

## 1. Project Objective
This project analyzes the Indian startup funding ecosystem using MySQL to uncover investment trends, top-performing cities, high-growth industry verticals, and active investor behavior. The goal was to transform a messy, flat CSV dataset into a normalized relational database and answer real-world business questions using SQL.

**Tech Stack:** MySQL | Relational Database Design | Data Cleaning & Normalization | Exploratory Data Analysis (EDA)

---

## 2. Database Schema & Normalization
To eliminate data redundancy and improve query performance, the raw flat CSV file was normalized into a 3-table relational schema (`startup_ecosystem_db`):

1. **Staging (`raw_startup_funding`):** Loaded the raw CSV data using `LOAD DATA LOCAL INFILE` with `VARCHAR` columns to prevent import errors from dirty dates and currency strings.
2. **Relational Tables:** Split the cleaned staging data into three normalized tables:
   * `industries` (`industry_id`, `industry_vertical`) — Stores unique standardized industry sectors.
   * `startups` (`startup_id`, `startup_name`, `sub_vertical`, `city`, `industry_id`) — Stores unique startup profiles linked to their industry.
   * `funding_deals` (`deal_id`, `startup_id`, `deal_date`, `investors_name`, `investment_type`, `amount_usd`) — Stores individual funding transactions linked to each startup.

---

## 3. Data Cleaning & Standardization
Real-world startup data contained inconsistent formatting, typos, and null values. Key cleaning steps performed in `03_data_cleaning_dml.sql`:
* **Column Standardization:** Renamed raw CSV headers to clean, snake_case SQL column names.
* **Null & Invalid Handling:** Removed empty/corrupt rows and filtered out non-Indian locations (e.g., USA, Singapore, London) during India-specific analysis.
* **Entity Standardization:** Fixed inconsistent city names (e.g., merging *Bangalore* / *Benguluru* into `Bengaluru`) and standardized industry vertical names.
* **Currency & Type Casting:** Cleaned commas and non-numeric characters from `amount_usd` and cast it to `DECIMAL(18,2)`.
* **Date Parsing:** Fixed malformed date strings (e.g., `05/072018`, `12/05.2015`, `22/01//2015`, hidden unicode characters) and converted `deal_date` into standard `DATE` format using `STR_TO_DATE()`.

---

## 4. Key Business Insights

### Ecosystem Overview
* **Scale:** The dataset tracks **2,349 unique startups** operating across **84 distinct Indian cities**.
* **Emerging Tech:** **44 startups** are specifically focused on **Artificial Intelligence (AI), Machine Learning (ML), and Data** sub-verticals.
* **Early-Stage Activity:** **671 funding deals** fall in the **$1M – $5M** range specifically under **Seed Funding** and **Angel Funding** rounds.

### Geographic & Sector Dominance
* **Top 10 Startup Hubs:** Bengaluru leads the country with **611 registered startups**, followed by Mumbai, New Delhi, Gurugram, Pune, Hyderabad, Chennai, Noida, Ahmedabad, and Jaipur (26 startups).
* **Leading Sectors:** **Consumer Internet, Technology, E-Commerce, and Healthcare** account for the highest concentration of startups.
* **Bengaluru's Top Funded Sectors:** Transportation, E-Commerce, Online Jewellery Stores, and Online Marketplaces attracted the highest capital in Bengaluru.

### Funding & Investor Trends
* **Peak Deal Season:** **June (Month 6)** recorded the highest investor activity across the dataset with **293 funding deals** signed.
* **Above-Average Funding:** **332 startups** secured single funding deals above the overall dataset average.
* **Billion-Dollar Sectors:** **1,465 startups** operate within industry verticals that have collectively raised over **$1 Billion** in total funding.
* **Most Active Investors (10+ Deals):** SAIF Partners, Venture Catalysts, Brand Capital, Sequoia Capital, Ratan Tata, Accel Partners, Indian Angel Network, RoundGlass Partners, Kalaari Capital, and Group of Angel Investors.

### Notable Single-Deal Highlights by City
* **Bengaluru:** Rapido — `$3.90B` *(Note: reflects raw dataset entry)*
* **Mumbai:** Loylty Rewardz — `$2.02B`
* **New Delhi:** Mamagoto — `$2.01B`
* **Noida:** Paytm — `$1.40B`

--- This is the end of Datset insights. ---
