-- 08_define_segments.sql
-- Question: Which segment does each customer belong to?
--
-- Creates a view with one row per customer and segment type, using the four types
-- and cut points fixed in section 5 of the analysis plan. All of them use only
-- information known before the email.
--
-- A view stores the query, not the data, so it always matches the tables.
-- Run this before 09_measure_segments.sql.

CREATE OR REPLACE VIEW customer_segments AS
WITH cut_points AS (
    -- Two past-year spend amounts that divide all customers into equal thirds
    SELECT
        PERCENTILE_CONT(1.0 / 3) WITHIN GROUP (ORDER BY history) AS lower_cut,
        PERCENTILE_CONT(2.0 / 3) WITHIN GROUP (ORDER BY history) AS upper_cut
    FROM customers
)
SELECT c.customer_id, s.type_order, s.segment_type, s.segment_order, s.segment
FROM customers AS c
CROSS JOIN cut_points AS p
CROSS JOIN LATERAL (VALUES
    (1, 'Past merchandise',
        CASE WHEN c.mens = 1 AND c.womens = 0 THEN 1
             WHEN c.mens = 0 AND c.womens = 1 THEN 2
             WHEN c.mens = 1 AND c.womens = 1 THEN 3 ELSE 4 END,
        CASE WHEN c.mens = 1 AND c.womens = 0 THEN 'Men''s only'
             WHEN c.mens = 0 AND c.womens = 1 THEN 'Women''s only'
             WHEN c.mens = 1 AND c.womens = 1 THEN 'Both' ELSE 'Neither' END),
    (2, 'Recency',
        CASE WHEN c.recency <= 6 THEN 1 ELSE 2 END,
        CASE WHEN c.recency <= 6 THEN '6 months ago or less' ELSE 'More than 6 months ago' END),
    (3, 'Past-year spend',
        CASE WHEN c.history <= p.lower_cut THEN 1 WHEN c.history <= p.upper_cut THEN 2 ELSE 3 END,
        CASE WHEN c.history <= p.lower_cut THEN 'Lowest third'
             WHEN c.history <= p.upper_cut THEN 'Middle third' ELSE 'Highest third' END),
    (4, 'New or existing',
        CASE WHEN c.newbie = 1 THEN 1 ELSE 2 END,
        CASE WHEN c.newbie = 1 THEN 'New' ELSE 'Existing' END)
) AS s (type_order, segment_type, segment_order, segment);

-- Check: each segment type should add up to 64,000 customers
SELECT
    segment_type,
    segment,
    COUNT(*) AS customers,
    MIN(c.history) AS lowest_past_year_spend,
    MAX(c.history) AS highest_past_year_spend,
    SUM(COUNT(*)) OVER (PARTITION BY segment_type) AS customers_in_type
FROM customer_segments AS s
JOIN customers AS c ON c.customer_id = s.customer_id
GROUP BY type_order, segment_type, segment_order, segment
ORDER BY type_order, segment_order;
