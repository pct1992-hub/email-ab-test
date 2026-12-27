-- 05_check_group_sizes.sql
-- Question: Did the random split give each email group a third of the customers?
--
-- This is a sample ratio mismatch test. The chi-square statistic adds up how far
-- each group is from its expected size. The p-value says how often a fair split
-- would land at least this far from even.
--
-- Rule from the analysis plan: a p-value below 0.01 means stop and investigate.
--
-- With three groups there are 2 degrees of freedom, and in that one case the
-- p-value has an exact formula: EXP(-chi_square / 2).

WITH sizes AS (
    SELECT email_group, COUNT(*) AS customers
    FROM email_assignments
    GROUP BY email_group
),
compared AS (
    SELECT
        email_group,
        customers,
        SUM(customers) OVER () / 3.0 AS expected
    FROM sizes
),
tested AS (
    SELECT
        *,
        SUM((customers - expected) ^ 2 / expected) OVER () AS chi_square
    FROM compared
)
SELECT
    email_group,
    customers,
    ROUND(expected, 1)                             AS expected,
    ROUND(customers - expected, 1)                 AS difference,
    ROUND(100.0 * customers / SUM(customers) OVER (), 2) AS percent_of_customers,
    ROUND(chi_square, 3)                           AS chi_square,
    ROUND(EXP(-chi_square / 2), 3)                 AS p_value,
    CASE WHEN EXP(-chi_square / 2) < 0.01 THEN 'STOP AND INVESTIGATE' ELSE 'OK' END AS result
FROM tested
ORDER BY email_group;
