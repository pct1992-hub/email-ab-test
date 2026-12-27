-- 06_check_balance.sql
-- Question: Did the three groups look alike before the email was sent?
--
-- Compares the groups on every characteristic known before the email. It does not
-- touch the outcomes table.
--
-- Averages can't be compared directly, because months, dollars, and shares have
-- different units. The standardized difference fixes that: the gap between the
-- highest and lowest group average, divided by the characteristic's typical spread.
--
-- Rule from the analysis plan: investigate anything above 0.03.
--
-- For yes/no characteristics, the average is a share (0.45 means 45%).

WITH characteristics AS (
    -- Turns each customer into one row per characteristic, so that a single
    -- calculation covers them all
    SELECT a.email_group, x.sort_order, x.characteristic, x.value
    FROM customers AS c
    JOIN email_assignments AS a ON a.customer_id = c.customer_id
    CROSS JOIN LATERAL (VALUES
        ( 1, 'Months since last purchase',      c.recency::numeric),
        ( 2, 'Past-year spend ($)',             c.history),
        ( 3, 'Bought men''s merchandise',       c.mens::numeric),
        ( 4, 'Bought women''s merchandise',     c.womens::numeric),
        ( 5, 'New customer',                    c.newbie::numeric),
        ( 6, 'Area: urban',                     (c.zip_code = 'Urban')::int::numeric),
        ( 7, 'Area: suburban',                  (c.zip_code = 'Surburban')::int::numeric), -- spelled this way in the source
        ( 8, 'Area: rural',                     (c.zip_code = 'Rural')::int::numeric),
        ( 9, 'Channel: web only',               (c.channel = 'Web')::int::numeric),
        (10, 'Channel: phone only',             (c.channel = 'Phone')::int::numeric),
        (11, 'Channel: more than one',          (c.channel = 'Multichannel')::int::numeric),
        (12, 'Past-year spend: under $100',     (c.history_segment LIKE '1)%')::int::numeric),
        (13, 'Past-year spend: $100 to $200',   (c.history_segment LIKE '2)%')::int::numeric),
        (14, 'Past-year spend: $200 to $350',   (c.history_segment LIKE '3)%')::int::numeric),
        (15, 'Past-year spend: $350 to $500',   (c.history_segment LIKE '4)%')::int::numeric),
        (16, 'Past-year spend: $500 to $750',   (c.history_segment LIKE '5)%')::int::numeric),
        (17, 'Past-year spend: $750 to $1,000', (c.history_segment LIKE '6)%')::int::numeric),
        (18, 'Past-year spend: $1,000 or more', (c.history_segment LIKE '7)%')::int::numeric)
    ) AS x (sort_order, characteristic, value)
),
by_group AS (
    SELECT
        sort_order,
        characteristic,
        email_group,
        AVG(value)      AS average,
        VARIANCE(value) AS variance
    FROM characteristics
    GROUP BY sort_order, characteristic, email_group
),
side_by_side AS (
    SELECT
        sort_order,
        characteristic,
        MAX(average) FILTER (WHERE email_group = 'No E-Mail')     AS no_email,
        MAX(average) FILTER (WHERE email_group = 'Mens E-Mail')   AS mens_email,
        MAX(average) FILTER (WHERE email_group = 'Womens E-Mail') AS womens_email,
        (MAX(average) - MIN(average)) / SQRT(AVG(variance))       AS standardized_difference
    FROM by_group
    GROUP BY sort_order, characteristic
)
SELECT
    characteristic,
    ROUND(no_email, 3)                AS no_email,
    ROUND(mens_email, 3)              AS mens_email,
    ROUND(womens_email, 3)            AS womens_email,
    ROUND(standardized_difference, 4) AS largest_standardized_difference,
    CASE WHEN standardized_difference > 0.03 THEN 'INVESTIGATE' ELSE 'OK' END AS result
FROM side_by_side
ORDER BY sort_order;
