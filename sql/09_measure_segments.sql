-- 09_measure_segments.sql
-- Question: How much did each email change spend per customer within each segment?
--
-- One row per segment, with the difference from no email, the men's email against
-- the women's email, and a standard error for each.
--
-- These rows can't show on their own that an email works better in one segment than
-- in another. R/03_test_segments.R tests that, as the analysis plan requires.

WITH by_group AS (
    SELECT
        s.type_order, s.segment_type, s.segment_order, s.segment,
        COUNT(*) AS customers,
        AVG(o.spend) FILTER (WHERE a.email_group = 'No E-Mail')     AS no_email,
        AVG(o.spend) FILTER (WHERE a.email_group = 'Mens E-Mail')   AS mens_email,
        AVG(o.spend) FILTER (WHERE a.email_group = 'Womens E-Mail') AS womens_email,
        -- Variance divided by group size: how uncertain each average is
        VARIANCE(o.spend) FILTER (WHERE a.email_group = 'No E-Mail')
            / COUNT(*) FILTER (WHERE a.email_group = 'No E-Mail')     AS no_email_error,
        VARIANCE(o.spend) FILTER (WHERE a.email_group = 'Mens E-Mail')
            / COUNT(*) FILTER (WHERE a.email_group = 'Mens E-Mail')   AS mens_error,
        VARIANCE(o.spend) FILTER (WHERE a.email_group = 'Womens E-Mail')
            / COUNT(*) FILTER (WHERE a.email_group = 'Womens E-Mail') AS womens_error
    FROM customer_segments AS s
    JOIN email_assignments AS a ON a.customer_id = s.customer_id
    JOIN outcomes          AS o ON o.customer_id = s.customer_id
    GROUP BY s.type_order, s.segment_type, s.segment_order, s.segment
)
SELECT
    segment_type,
    segment,
    customers,
    ROUND(no_email, 5)                          AS no_email,
    ROUND(mens_email, 5)                        AS mens_email,
    ROUND(womens_email, 5)                      AS womens_email,
    ROUND(mens_email - no_email, 5)             AS mens_vs_none,
    ROUND(SQRT(mens_error + no_email_error), 5) AS mens_vs_none_error,
    ROUND(womens_email - no_email, 5)             AS womens_vs_none,
    ROUND(SQRT(womens_error + no_email_error), 5) AS womens_vs_none_error,
    ROUND(mens_email - womens_email, 5)       AS mens_vs_womens,
    ROUND(SQRT(mens_error + womens_error), 5) AS mens_vs_womens_error
FROM by_group
ORDER BY type_order, segment_order;
