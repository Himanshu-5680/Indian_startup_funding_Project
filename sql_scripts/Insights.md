# 📊 Indian Startup Funding Ecosystem — Business Insights & Analysis

> **Database:** `startup_ecosystem_db` (MySQL 8.0) | **Scope:** End-to-End ETL, Normalization & SQL EDA

---

## 🎯 1. Executive Summary (At a Glance)

| Key Metric | Finding |
| :--- | :--- |
| **Unique Startups Analyzed** | `2,349` |
| **Indian Cities Covered** | `84` |
| **Top Startup Hub** | **Bengaluru** (`611` startups) |
| **AI / ML / Data Startups** | `44` |
| **Seed & Angel Deals ($1M–$5M)** | `117` |
| **Peak Deal-Signing Month** | **June** (`293` deals) |
| **Peak Deal-Volume Year** | **2016** (`993` deals) |
| **Startups in $1B+ Sectors** | `1,465` |

---

## 📌 2. Project Objective
This project analyzes the Indian startup funding ecosystem using MySQL to uncover investment trends, top-performing startup hubs, high-growth industry verticals, and active investor behavior. The core objective was to transform a raw, flat CSV dataset into a normalized relational database and answer real-world business questions using SQL.

**Tech Stack:** MySQL 8.0 | Relational Database Design | Data Cleaning & Normalization | Exploratory Data Analysis (EDA)

---

## 🗄️ 3. Database Schema & Normalization
To eliminate data redundancy and enforce referential integrity, the raw flat CSV file was normalized into a 3-table relational schema (`startup_ecosystem_db`):

1. **Staging (`raw_startup_funding`):** Loaded the raw CSV data via `LOAD DATA LOCAL INFILE` using `VARCHAR` columns to safely ingest dirty dates and comma-formatted currency strings without import failures.
2. **Normalized Relational Tables:** Migrated cleaned staging records into three linked tables:
   - `industries` (`industry_id`, `industry_vertical`) — Unique standardized industry sectors.
   - `startups` (`startup_id`, `startup_name`, `sub_vertical`, `city`, `industry_id`) — Startup profiles mapped to their primary industry.
   - `funding_deals` (`deal_id`, `startup_id`, `deal_date`, `investors_name`, `investment_type`, `amount_usd`) — Individual funding transactions mapped to each startup.

---

## 🧹 4. Data Cleaning & Standardization
Key data quality fixes executed in [`03_data_cleaning_dml.sql`](./03_data_cleaning_dml.sql):
- **Column Standardization:** Renamed raw CSV headers to clean, `snake_case` SQL column names and dropped the >85% empty `Remarks` column.
- **Null & Invalid Filtering:** Removed corrupt/empty records and excluded non-Indian locations (e.g., USA, Singapore, London) during India-specific analysis.
- **Entity Standardization:** Unified duplicate city spellings (*Bangalore* / *Benguluru* → `Bengaluru`; *Gurgaon* → `Gurugram`) and cleaned stray Unicode artifacts (`\xc2\xa0`) from industry labels.
- **Currency & Type Casting:** Converted `'Undisclosed'` values to `NULL`, stripped commas from `amount_usd`, and cast it to `DECIMAL(18,2)`.
- **Date Parsing:** Fixed malformed date strings (`05/072018`, `12/05.2015`, `22/01//2015`, 2-digit year anomalies) and converted `deal_date` to standard MySQL `DATE` format using `STR_TO_DATE()`.

---

## 💡 5. Key Business Insights

### Ecosystem & Early-Stage Activity
- **Market Scale:** The cleaned dataset tracks **2,349 unique startups** operating across **84 distinct Indian cities**.
- **Emerging Tech Niche:** **44 startups** specifically operate within **Artificial Intelligence (AI), Machine Learning (ML), and Data** sub-verticals.
- **Early-Stage Sweet Spot:** **117 funding deals** fall in the **$1M – $5M** ticket-size range under **Seed Funding** and **Angel Funding** rounds.

### Geographic & Sector Dominance
- **Top 10 Indian Startup Hubs:** **Bengaluru** leads the ecosystem with **611 registered startups**, followed by Mumbai, New Delhi, Gurugram, Pune, Hyderabad, Chennai, Noida, Ahmedabad, and Jaipur (`26` startups).
- **Most Populated Sectors:** **Consumer Internet, Technology, E-Commerce, and Healthcare** host the highest number of startups.
- **Top 5 Funded Sectors in Bengaluru:**

| Rank | Industry Vertical | Total Funding (USD) |
| :---: | :--- | ---: |
| 1 | **E-Commerce** | `$4.46B` |
| 2 | **Transportation** | `$3.90B` |
| 3 | **Online Jewellery Store** | `$2.02B` |
| 4 | **Consumer Internet** | `$1.23B` |
| 5 | **Car Aggregator & Retail Mobile App** | `$984.50M` |

### Funding & Investor Trends
- **Year-on-Year Activity:** Deal volume peaked in **2016** (`993` deals), followed by **2015** (`935` deals) and **2017** (`687` deals, `$10.43B` raised), before shifting toward fewer, larger late-stage rounds in **2019** (`111` deals, `$9.70B` raised).
- **Peak Deal Season:** **June (Month 6)** recorded the highest investor activity across the dataset with **293 funding deals** signed.
- **Above-Average Rounds:** **332 startups** secured single funding deals above the overall dataset average.
- **Billion-Dollar Verticals:** **1,465 startups** operate within industry verticals that have collectively raised over **$1 Billion**.
- **Most Active Investors (10+ Disclosed Deals):** SAIF Partners, Venture Catalysts, Brand Capital, Sequoia Capital, Ratan Tata, Accel Partners, Indian Angel Network, RoundGlass Partners, Kalaari Capital, and Group of Angel Investors.

### Notable Single-Deal Highlights by City
| City | Startup | Single Deal Amount (USD) |
| :--- | :--- | ---: |
| **Bengaluru** | Rapido | `$3.90B` |
| **Mumbai** | Loylty Rewardz | `$2.02B` |
| **New Delhi** | Mamagoto | `$2.01B` |
| **Noida** | Paytm | `$1.40B` |

---

⬅️ **[Back to Main Project README](../README.md)**
