create database Customers_transactions;
SET SQL_SAFE_UPDATES = 0;
UPDATE customers 
SET gender = NULL 
WHERE Gender = '';
SET SQL_SAFE_UPDATES = 1;
SET SQL_SAFE_UPDATES = 0;
UPDATE customers 
SET age = NULL 
WHERE age = '';
SET SQL_SAFE_UPDATES = 1;

alter table customers modify age int null;

select * from customers;

create table Transactions 
(
	date_new	DATE,
    Id_check	int,
    ID_client	int,
    Count_products	decimal(10,3),
    Sum_payment	decimal(10,2)
);

LOAD DATA LOCAL INFILE "C:\\ProgramData\\MySQL\\MySQL Server 8.0\\Uploads\\TRANSACTIONS_final.csv"
INTO TABLE transactions
FIELDS TERMINATED BY ','
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

show variables like 'secure_file_priv';
select * from transactions;


#1
WITH checks AS (
    SELECT
        date_new,
        ID_client,
        Id_check,
        SUM(Sum_payment) AS check_sum
    FROM transactions
    WHERE date_new >= '2015-06-01'
      AND date_new < '2016-06-01'
    GROUP BY date_new, ID_client, Id_check
),
client_months AS (
    SELECT
        ID_client,
        DATE_FORMAT(date_new, '%Y-%m') AS ym
    FROM checks
    GROUP BY ID_client, DATE_FORMAT(date_new, '%Y-%m')
),
continuous_clients AS (
    SELECT
        ID_client
    FROM client_months
    GROUP BY ID_client
    HAVING COUNT(*) = 12
),
monthly_client_sum AS (
    SELECT
        ID_client,
        DATE_FORMAT(date_new, '%Y-%m') AS ym,
        SUM(check_sum) AS month_sum
    FROM checks
    GROUP BY ID_client, DATE_FORMAT(date_new, '%Y-%m')
)
SELECT
    c.ID_client,
    ROUND(AVG(c.check_sum), 2) AS avg_check_period,
    ROUND(AVG(mcs.month_sum), 2) AS avg_month_sum,
    COUNT(DISTINCT c.Id_check) AS total_operations
FROM checks c
JOIN continuous_clients cc
    ON c.ID_client = cc.ID_client
JOIN monthly_client_sum mcs
    ON c.ID_client = mcs.ID_client
GROUP BY c.ID_client
ORDER BY c.ID_client;

#2.1
WITH checks AS (
    SELECT
        date_new,
        Id_check,
        ID_client,
        SUM(Sum_payment) AS check_sum
    FROM transactions
    WHERE date_new >= '2015-06-01'
      AND date_new < '2016-06-01'
    GROUP BY date_new, Id_check, ID_client
)
SELECT
    DATE_FORMAT(date_new, '%Y-%m') AS month_,
    ROUND(AVG(check_sum), 2) AS avg_check_month
FROM checks
GROUP BY DATE_FORMAT(date_new, '%Y-%m')
ORDER BY month_;

#2.2
WITH checks AS (
    SELECT
        date_new,
        Id_check,
        ID_client
    FROM transactions
    WHERE date_new >= '2015-06-01'
      AND date_new < '2016-06-01'
    GROUP BY date_new, Id_check, ID_client
),
client_month_ops AS (
    SELECT
        DATE_FORMAT(date_new, '%Y-%m') AS month_,
        ID_client,
        COUNT(*) AS ops_cnt
    FROM checks
    GROUP BY DATE_FORMAT(date_new, '%Y-%m'), ID_client
)
SELECT
    month_,
    ROUND(AVG(ops_cnt), 2) AS avg_operations_per_client
FROM client_month_ops
GROUP BY month_
ORDER BY month_;

#2.3
WITH checks AS (
    SELECT
        date_new,
        Id_check,
        ID_client
    FROM transactions
    WHERE date_new >= '2015-06-01'
      AND date_new < '2016-06-01'
    GROUP BY date_new, Id_check, ID_client
)
SELECT
    DATE_FORMAT(date_new, '%Y-%m') AS month_,
    COUNT(DISTINCT ID_client) AS active_clients
FROM checks
GROUP BY DATE_FORMAT(date_new, '%Y-%m')
ORDER BY month_;

#2.4
	WITH checks AS (
    SELECT
        date_new,
        Id_check,
        ID_client,
        SUM(Sum_payment) AS check_sum
    FROM transactions
    WHERE date_new >= '2015-06-01'
      AND date_new < '2016-06-01'
    GROUP BY date_new, Id_check, ID_client
),
year_totals AS (
    SELECT
        COUNT(*) AS total_ops_year,
        SUM(check_sum) AS total_sum_year
    FROM checks
),
month_stats AS (
    SELECT
        DATE_FORMAT(date_new, '%Y-%m') AS month_,
        COUNT(*) AS ops_cnt,
        SUM(check_sum) AS sum_month
    FROM checks
    GROUP BY DATE_FORMAT(date_new, '%Y-%m')
)
SELECT
    ms.month_,
    ms.ops_cnt,
    ROUND(ms.ops_cnt * 100.0 / yt.total_ops_year, 2) AS pct_ops_of_year,
    ROUND(ms.sum_month, 2) AS sum_month,
    ROUND(ms.sum_month * 100.0 / yt.total_sum_year, 2) AS pct_sum_of_year
FROM month_stats ms
CROSS JOIN year_totals yt
ORDER BY ms.month_;

#3
WITH checks AS (
    SELECT
        date_new,
        Id_check,
        ID_client,
        SUM(Sum_payment) AS check_sum
    FROM transactions
    WHERE date_new >= '2015-06-01'
      AND date_new < '2016-06-01'
    GROUP BY date_new, Id_check, ID_client
),
month_gender AS (
    SELECT
        DATE_FORMAT(ch.date_new, '%Y-%m') AS month_,
        CASE
            WHEN cu.Gender = 'M' THEN 'M'
            WHEN cu.Gender = 'F' THEN 'F'
            ELSE 'NA'
        END AS gender_group,
        COUNT(DISTINCT ch.ID_client) AS clients_cnt,
        COUNT(*) AS ops_cnt,
        SUM(ch.check_sum) AS spend_sum
    FROM checks ch
    LEFT JOIN customers cu
        ON ch.ID_client = cu.Id_client
    GROUP BY
        DATE_FORMAT(ch.date_new, '%Y-%m'),
        CASE
            WHEN cu.Gender = 'M' THEN 'M'
            WHEN cu.Gender = 'F' THEN 'F'
            ELSE 'NA'
        END
),
month_total AS (
    SELECT
        DATE_FORMAT(ch.date_new, '%Y-%m') AS month_,
        COUNT(DISTINCT ch.ID_client) AS total_clients,
        SUM(ch.check_sum) AS total_spend
    FROM checks ch
    GROUP BY DATE_FORMAT(ch.date_new, '%Y-%m')
)
SELECT
    mg.month_,
    mg.gender_group,
    mg.clients_cnt,
    ROUND(mg.clients_cnt * 100.0 / mt.total_clients, 2) AS pct_clients,
    ROUND(mg.spend_sum, 2) AS spend_sum,
    ROUND(mg.spend_sum * 100.0 / mt.total_spend, 2) AS pct_spend
FROM month_gender mg
JOIN month_total mt
    ON mg.month_ = mt.month_
ORDER BY mg.month_, mg.gender_group;

#4.1
WITH checks AS (
    SELECT
        date_new,
        Id_check,
        ID_client,
        SUM(Sum_payment) AS check_sum
    FROM transactions
    WHERE date_new >= '2015-06-01'
      AND date_new < '2016-06-01'
    GROUP BY date_new, Id_check, ID_client
)
SELECT
    CASE
        WHEN cu.Age IS NULL THEN 'NA'
        WHEN cu.Age BETWEEN 0 AND 9 THEN '0-9'
        WHEN cu.Age BETWEEN 10 AND 19 THEN '10-19'
        WHEN cu.Age BETWEEN 20 AND 29 THEN '20-29'
        WHEN cu.Age BETWEEN 30 AND 39 THEN '30-39'
        WHEN cu.Age BETWEEN 40 AND 49 THEN '40-49'
        WHEN cu.Age BETWEEN 50 AND 59 THEN '50-59'
        WHEN cu.Age BETWEEN 60 AND 69 THEN '60-69'
        ELSE '70+'
    END AS age_group,
    COUNT(*) AS operations_cnt,
    ROUND(SUM(ch.check_sum), 2) AS total_sum
FROM checks ch
LEFT JOIN customers cu
    ON ch.ID_client = cu.Id_client
GROUP BY
    CASE
        WHEN cu.Age IS NULL THEN 'NA'
        WHEN cu.Age BETWEEN 0 AND 9 THEN '0-9'
        WHEN cu.Age BETWEEN 10 AND 19 THEN '10-19'
        WHEN cu.Age BETWEEN 20 AND 29 THEN '20-29'
        WHEN cu.Age BETWEEN 30 AND 39 THEN '30-39'
        WHEN cu.Age BETWEEN 40 AND 49 THEN '40-49'
        WHEN cu.Age BETWEEN 50 AND 59 THEN '50-59'
        WHEN cu.Age BETWEEN 60 AND 69 THEN '60-69'
        ELSE '70+'
    END
ORDER BY age_group;

#4.2
WITH checks AS (
    SELECT
        date_new,
        Id_check,
        ID_client,
        SUM(Sum_payment) AS check_sum
    FROM transactions
    WHERE date_new >= '2015-06-01'
      AND date_new < '2016-06-01'
    GROUP BY date_new, Id_check, ID_client
),
age_quarter AS (
    SELECT
        CONCAT(YEAR(ch.date_new), '-Q', QUARTER(ch.date_new)) AS quarter_,
        CASE
            WHEN cu.Age IS NULL THEN 'NA'
            WHEN cu.Age BETWEEN 0 AND 9 THEN '0-9'
            WHEN cu.Age BETWEEN 10 AND 19 THEN '10-19'
            WHEN cu.Age BETWEEN 20 AND 29 THEN '20-29'
            WHEN cu.Age BETWEEN 30 AND 39 THEN '30-39'
            WHEN cu.Age BETWEEN 40 AND 49 THEN '40-49'
            WHEN cu.Age BETWEEN 50 AND 59 THEN '50-59'
            WHEN cu.Age BETWEEN 60 AND 69 THEN '60-69'
            ELSE '70+'
        END AS age_group,
        COUNT(*) AS ops_cnt,
        SUM(ch.check_sum) AS sum_pay,
        AVG(ch.check_sum) AS avg_check
    FROM checks ch
    LEFT JOIN customers cu
        ON ch.ID_client = cu.Id_client
    GROUP BY
        CONCAT(YEAR(ch.date_new), '-Q', QUARTER(ch.date_new)),
        CASE
            WHEN cu.Age IS NULL THEN 'NA'
            WHEN cu.Age BETWEEN 0 AND 9 THEN '0-9'
            WHEN cu.Age BETWEEN 10 AND 19 THEN '10-19'
            WHEN cu.Age BETWEEN 20 AND 29 THEN '20-29'
            WHEN cu.Age BETWEEN 30 AND 39 THEN '30-39'
            WHEN cu.Age BETWEEN 40 AND 49 THEN '40-49'
            WHEN cu.Age BETWEEN 50 AND 59 THEN '50-59'
            WHEN cu.Age BETWEEN 60 AND 69 THEN '60-69'
            ELSE '70+'
        END
),
quarter_total AS (
    SELECT
        CONCAT(YEAR(date_new), '-Q', QUARTER(date_new)) AS quarter_,
        COUNT(*) AS total_ops,
        SUM(check_sum) AS total_sum
    FROM checks
    GROUP BY CONCAT(YEAR(date_new), '-Q', QUARTER(date_new))
)
SELECT
    aq.quarter_,
    aq.age_group,
    aq.ops_cnt,
    ROUND(aq.sum_pay, 2) AS sum_pay,
    ROUND(aq.avg_check, 2) AS avg_check,
    ROUND(aq.ops_cnt * 100.0 / qt.total_ops, 2) AS pct_ops_quarter,
    ROUND(aq.sum_pay * 100.0 / qt.total_sum, 2) AS pct_sum_quarter
FROM age_quarter aq
JOIN quarter_total qt
    ON aq.quarter_ = qt.quarter_
ORDER BY aq.quarter_, aq.age_group;






