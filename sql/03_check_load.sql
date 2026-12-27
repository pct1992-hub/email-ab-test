-- 03_check_load.sql
-- Question: Did every row arrive, and did the split keep every value?
--
-- Returns one row per check, with OK or PROBLEM. It shows nothing by email group.
--
-- The last check joins the three tables back together and compares the result with
-- the staging table, row by row. Numbers are compared as numbers, so 0 and 0.00
-- count as equal.

WITH rebuilt AS (
    SELECT
        c.customer_id, c.recency, c.history_segment, c.history, c.mens, c.womens,
        c.zip_code, c.newbie, c.channel, a.email_group, o.visit, o.conversion, o.spend
    FROM customers AS c
    JOIN email_assignments AS a ON a.customer_id = c.customer_id
    JOIN outcomes          AS o ON o.customer_id = c.customer_id
),
original AS (
    SELECT
        customer_id, recency::numeric, history_segment, history::numeric, mens::numeric,
        womens::numeric, zip_code, newbie::numeric, channel, segment, visit::numeric,
        conversion::numeric, spend::numeric
    FROM staging_email_test
),
changed AS (
    -- Rows in the original that have no exact match after the split
    SELECT * FROM original
    EXCEPT
    SELECT * FROM rebuilt
),
checks AS (
    SELECT 1 AS check_number, 'Rows in staging' AS check_name,
           64000 AS expected, (SELECT COUNT(*) FROM staging_email_test) AS actual
    UNION ALL
    SELECT 2, 'Rows in customers',         64000, (SELECT COUNT(*) FROM customers)
    UNION ALL
    SELECT 3, 'Rows in email_assignments', 64000, (SELECT COUNT(*) FROM email_assignments)
    UNION ALL
    SELECT 4, 'Rows in outcomes',          64000, (SELECT COUNT(*) FROM outcomes)
    UNION ALL
    SELECT 5, 'Rows after joining all three tables', 64000, (SELECT COUNT(*) FROM rebuilt)
    UNION ALL
    SELECT 6, 'Rows changed by the split',     0, (SELECT COUNT(*) FROM changed)
)
SELECT
    check_number,
    check_name,
    expected,
    actual,
    CASE WHEN actual = expected THEN 'OK' ELSE 'PROBLEM' END AS result
FROM checks
ORDER BY check_number;
