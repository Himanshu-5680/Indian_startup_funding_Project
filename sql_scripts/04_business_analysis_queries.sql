Level 1: Basic Filtering & Aggregation (Phase 4 — Module 1 + Module 3 Basics)

1. How many total unique startups exist in the database, and across how
many distinct Indian cities are they distributed?

SELECT COUNT(DISTINCT (startup_name)) AS Unique_startups
FROM startups;
-- 2349.

SELECT COUNT(DISTINCT city) AS Served_Indian_cities
FROM startups
WHERE
    city NOT IN(
        'USA',
        'New York',
        'US',
        'Houston',
        'California',
        'NY',
        'Boston',
        'UK',
        'London',
        'SFO',
        'Seattle',
        'Singapore',
        'Nairobi',
        'Cambridge',
        'Santa Monica',
        'Burnsville',
        'San Francisco',
        'N/A'
    )
    AND city NOT LIKE '%New York%'
    AND city NOT LIKE '%Singapore%';
-- 84 indian cities.

2. (ORDER BY, LIMIT): What are the top 10 largest single funding deals (amount_usd ) in Indian
startup history?

SELECT deal_id, amount_usd
FROM funding_deals
WHERE
    amount_usd IS NOT NULL
ORDER BY amount_usd DESC
LIMIT 10;

3.List all startups whose sub_vertical  contains 'Artificial Intelligence' ,
'Machine Learning' , or 'Data'.

SELECT startup_name, sub_vertical
FROM startups
WHERE
    sub_vertical LIKE '%Artificial Intelligence%'
    OR sub_vertical LIKE '%Machine Learning%'
    OR sub_vertical LIKE '%Data%';

4. (Ranges — BETWEEN & IN): Retrieve all funding deals where amount_usd  is between
1000000  ($1M) and 5000000  ($5M) and the round is either 'Seed Funding'  or 'Angel
Funding' .

SELECT *
FROM funding_deals
WHERE
    amount_usd BETWEEN 1000000 AND 5000000
    AND investment_type IN (
        'Seed Funding',
        'Angel Funding'
    );

5. Which are the top 10 Indian cities
with
    the highest number of registered startups ?

SELECT city, count(startup_id) AS No_of_startups
FROM startups
WHERE
    city != 'nan'
GROUP BY
    city
ORDER BY COUNT(startup_id) DESC
LIMIT 10;

6. For each investment_type  (e.g., Private Equity, Seed
Funding, Series A), calculate total deals , total capital invested , and average deal
size .

SELECT
    investment_type,
    count(deal_id) AS Total_deals,
    SUM(amount_usd) as Total_capital_invested,
    AVG(amount_usd) AS Avg_deal_size
FROM funding_deals
GROUP BY
    investment_type;

7.List only those investors (investors_name) who have participated in at least 10
or more funding deals (exclude 'Undisclosed')

SELECT investors_name
FROM funding_deals
WHERE
    investors_name NOT IN(
        'Undisclosed',
        'Undisclosed Investors',
        'Undisclosed Investor',
        'N/A'
    )
GROUP BY
    investors_name
HAVING
    count(deal_id) >= 10;


**Level 2 (Phase 5)**

8. Saal-dar-saal (year-on-year) funding ka trend kya raha hai? Har saal ki total deals aur total funding amount nikaalo, aur saal ke order mein arrange karo.

SELECT
    COUNT(deal_id) AS No_of_deals,
    YEAR(deal_date) AS Deal_year,
    SUM(amount_usd) AS Total_Funding_amount_per_year
FROM funding_deals
GROUP BY
    YEAR(deal_date)
ORDER BY Deal_year;

9. Pure dataset mein saal ke kis mahine (1 se 12) mein investors sabse zyada funding deals sign karte hain ?

SELECT count(deal_id) AS No_of_deals, MONTH(deal_date) AS deal_month
FROM funding_deals
GROUP BY
    MONTH(deal_date)
ORDER BY 1 DESC
LIMIT 1;

10. Top 5 industry sectors kaun se hain jahan sabse zyada startups kaam kar rahe hain ?

SELECT i.industry_vertical as Sectors, COUNT(s.startup_id) as No_of_startups
FROM industries AS i
    JOIN startups as s ON i.industry_id = s.industry_id
GROUP BY
    industry_vertical
ORDER BY No_of_startups DESC
LIMIT 5;

11. Sirf 'Bengaluru' mein top 5 sabse zyada funding paane wali industries aur unka total funding amount nikaalo.

SELECT i.industry_vertical, SUM(fd.amount_usd)
FROM
    industries as i
    JOIN startups as s ON i.industry_id = s.industry_id
    JOIN funding_deals as fd ON s.startup_id = fd.startup_id
WHERE
    s.city = 'Bengaluru'
GROUP BY
    i.industry_vertical
ORDER BY SUM(fd.amount_usd) DESC
LIMIT 5;

12. Un saare startups ka naam aur funding amount nikaalo jinhe pure dataset ke average funding se zyada paisa mila hai.

SELECT s.startup_name, amount_usd
FROM
    startups as s
    JOIN funding_deals as fd ON s.startup_id = fd.startup_id
WHERE
    amount_usd > (
        SELECT AVG(amount_usd)
        FROM funding_deals
    )
ORDER BY 2;

13. Un saare startups ka naam aur city batao jo aisi kisi bhi industry mein hain jise total milakar $1 Billion se zyada funding mili hai.

SELECT startup_name, city
FROM startups
WHERE
    industry_id IN (
        SELECT s.industry_id
        FROM
            funding_deals as fd
            JOIN startups as s ON fd.startup_id = s.startup_id
        GROUP BY
            industry_id
        HAVING
            SUM(amount_usd) > 1000000000
    );

14. Har ek city ke andar sabse badi single funding deal paane wale startup ka naam aur uska deal amount nikaalo.

SELECT s.city, s.startup_name, fd.amount_usd
FROM
    startups as s
    JOIN funding_deals as fd ON fd.startup_id = s.startup_id
WHERE (s.city, fd.amount_usd) IN (
        SELECT s2.city, MAX(fd2.amount_usd)
        FROM
            startups as s2
            JOIN funding_deals as fd2 ON fd2.startup_id = s2.startup_id
        GROUP BY
            s2.city
    )
ORDER BY amount_usd DESC;

15. Ek master report banao jisme yeh details hon: Startup Name, City, Industry Vertical, Total Deals Count,
    Total Funding USD, aur Latest Deal Date — sirf un startups ke liye jinhone kam se kam 2 funding rounds uthaye hain,
    aur sabse zyada total funding wale startups upar rakho.

SELECT
    startup_name,
    city,
    industry_vertical,
    COUNT(deal_id) as No_of_deals,
    SUM(amount_usd) as Total_Funding,
    MAX(deal_date) as Latest_Deal_Date
FROM
    funding_deals as fd
    JOIN startups AS s ON s.startup_id = fd.startup_id
    JOIN industries as i ON s.industry_id = i.industry_id
GROUP BY
    startup_name,
    city,
    industry_vertical
HAVING
    count(deal_id) >= 2
ORDER BY SUM(amount_usd) DESC;

### Phase 6: Documentation & GitHub Portfolio Presentation
    
1. **Project Objective:** Project ka main goal kya tha.
2. **Database Schema:** Kaise ek flat CSV file ko 3 relational tables mein badla.
3. **Data Cleaning Steps:** Dirty data ko kaise clean aur standardize kiya.
4. **Key Business Insights:** Aapke analysis se kya main findings nikal kar aayi.
