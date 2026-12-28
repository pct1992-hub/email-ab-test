-- 07_measure_effects.sql
-- Question: What did each group do in the two weeks after the email, and how
-- different were they?
--
-- Returns one row per comparison and measure. Spend per customer is the main
-- measure. Visit rate and conversion rate are supporting evidence.
--
-- Every customer counts in the group they were assigned to, including those who
-- spent nothing. The standard error says how much a difference would move around
-- by chance. The tests that decide each result are in R/02_measure_effects.R.

WITH values_by_customer AS (
    -- One row per customer and measure, so that one calculation covers all three
    SELECT a.email_group, m.measure, m.value
    FROM email_assignments AS a
    JOIN outcomes          AS o ON o.customer_id = a.customer_id
    CROSS JOIN LATERAL (VALUES
        ('spend_per_customer', o.spend),
        ('visit_rate',         o.visit::numeric),
        ('conversion_rate',    o.conversion::numeric)
    ) AS m (measure, value)
),
by_group AS (
    SELECT
        measure,
        email_group,
        COUNT(*)        AS customers,
        AVG(value)      AS average,
        VARIANCE(value) AS variance
    FROM values_by_customer
    GROUP BY measure, email_group
),
comparisons (sort_order, comparison, group_a, group_b) AS (
    VALUES
        (1, 'Men''s email vs no email',      'Mens E-Mail',   'No E-Mail'),
        (2, 'Women''s email vs no email',    'Womens E-Mail', 'No E-Mail'),
        (3, 'Men''s email vs women''s email', 'Mens E-Mail',   'Womens E-Mail')
)
SELECT
    a.measure,
    c.comparison,
    ROUND(a.average, 5)             AS first_group_average,
    ROUND(b.average, 5)             AS second_group_average,
    ROUND(a.average - b.average, 5) AS difference,
    ROUND(SQRT(a.variance / a.customers + b.variance / b.customers), 5) AS standard_error
FROM comparisons AS c
JOIN by_group AS a ON a.email_group = c.group_a
JOIN by_group AS b ON b.email_group = c.group_b AND b.measure = a.measure
ORDER BY
    CASE a.measure WHEN 'spend_per_customer' THEN 1 WHEN 'visit_rate' THEN 2 ELSE 3 END,
    c.sort_order;
