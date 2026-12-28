-- 04_check_data_quality.sql
-- Question: Is anything missing, impossible, or contradictory in the data?
--
-- Returns one row per check, with the number of customers affected.
--   OK      nothing found
--   REVIEW  something to look at, not necessarily an error
--
-- All counts are for all customers combined. Nothing is shown by email group.

WITH joined AS (
    SELECT c.*, o.visit, o.conversion, o.spend
    FROM customers AS c
    JOIN outcomes  AS o ON o.customer_id = c.customer_id
),
missing AS (
    -- Checked in staging, before any conversion, so that blanks can't be hidden
    SELECT COUNT(*) AS n
    FROM staging_email_test
    WHERE NULLIF(TRIM(recency), '')         IS NULL
       OR NULLIF(TRIM(history_segment), '') IS NULL
       OR NULLIF(TRIM(history), '')         IS NULL
       OR NULLIF(TRIM(mens), '')            IS NULL
       OR NULLIF(TRIM(womens), '')          IS NULL
       OR NULLIF(TRIM(zip_code), '')        IS NULL
       OR NULLIF(TRIM(newbie), '')          IS NULL
       OR NULLIF(TRIM(channel), '')         IS NULL
       OR NULLIF(TRIM(segment), '')         IS NULL
       OR NULLIF(TRIM(visit), '')           IS NULL
       OR NULLIF(TRIM(conversion), '')      IS NULL
       OR NULLIF(TRIM(spend), '')           IS NULL
),
wrong_band AS (
    -- Does each past-year spend amount fall inside its labeled band?
    SELECT COUNT(*) AS n
    FROM customers
    WHERE history_segment <> CASE
        WHEN history <  100 THEN '1) $0 - $100'
        WHEN history <  200 THEN '2) $100 - $200'
        WHEN history <  350 THEN '3) $200 - $350'
        WHEN history <  500 THEN '4) $350 - $500'
        WHEN history <  750 THEN '5) $500 - $750'
        WHEN history < 1000 THEN '6) $750 - $1,000'
        ELSE                     '7) $1,000 +'
    END
),
repeats AS (
    -- ROW_NUMBER gives 1 to the first copy of a row and 2, 3, ... to the others
    SELECT COUNT(*) AS n
    FROM (
        SELECT ROW_NUMBER() OVER (
            PARTITION BY recency, history_segment, history, mens, womens, zip_code,
                         newbie, channel, segment, visit, conversion, spend
            ORDER BY customer_id
        ) AS copy_number
        FROM staging_email_test
    ) AS numbered
    WHERE copy_number > 1
),
checks AS (
    SELECT 1 AS check_number, 'Missing or blank value in any column' AS check_name,
           (SELECT n FROM missing) AS customers_affected
    UNION ALL
    SELECT 2, 'Recency outside 1 to 12 months',
           COUNT(*) FILTER (WHERE recency NOT BETWEEN 1 AND 12) FROM joined
    UNION ALL
    SELECT 3, 'Past-year spend of zero or less',
           COUNT(*) FILTER (WHERE history <= 0) FROM joined
    UNION ALL
    SELECT 4, 'Past-year spend outside its labeled band', (SELECT n FROM wrong_band)
    UNION ALL
    SELECT 5, 'Bought neither men''s nor women''s in the past year',
           COUNT(*) FILTER (WHERE mens = 0 AND womens = 0) FROM joined
    UNION ALL
    SELECT 6, 'Spend without a conversion',
           COUNT(*) FILTER (WHERE spend > 0 AND conversion = 0) FROM joined
    UNION ALL
    SELECT 7, 'Conversion without any spend',
           COUNT(*) FILTER (WHERE conversion = 1 AND spend = 0) FROM joined
    UNION ALL
    SELECT 8, 'Conversion without a website visit',
           COUNT(*) FILTER (WHERE conversion = 1 AND visit = 0) FROM joined
    UNION ALL
    SELECT 9, 'Extra copies of identical rows (kept, as planned)', (SELECT n FROM repeats)
    UNION ALL
    SELECT 10, 'Past-year spend of exactly $29.99, the lowest value',
           COUNT(*) FILTER (WHERE history = 29.99) FROM joined
)
SELECT
    check_number,
    check_name,
    customers_affected,
    ROUND(100.0 * customers_affected / (SELECT COUNT(*) FROM customers), 1) AS percent_of_customers,
    CASE WHEN customers_affected = 0 THEN 'OK' ELSE 'REVIEW' END AS result
FROM checks
ORDER BY check_number;
