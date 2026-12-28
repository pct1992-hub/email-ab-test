-- 10_describe_spend.sql
-- Question: How is two-week spend spread out across all customers?
--
-- Most customers spend nothing and a few spend a lot. The standard deviation
-- decides the smallest effect that the test can reliably detect (section 6 of the
-- plan), and the 99th percentile of buyers' spend is the cap used in one of the
-- checks (section 4).
--
-- All figures are for all customers combined. Nothing is shown by email group.

SELECT
    COUNT(*)                                             AS customers,
    COUNT(*) FILTER (WHERE spend > 0)                    AS buyers,
    ROUND(100.0 * COUNT(*) FILTER (WHERE spend > 0) / COUNT(*), 2) AS percent_buying,
    ROUND(AVG(spend), 4)                                 AS average_spend,
    ROUND(STDDEV(spend), 4)                              AS standard_deviation,
    PERCENTILE_CONT(0.99) WITHIN GROUP (ORDER BY spend)
        FILTER (WHERE spend > 0)                         AS buyers_99th_percentile,
    MIN(spend) FILTER (WHERE spend > 0)                  AS smallest_spend,
    COUNT(*) FILTER (WHERE spend = (SELECT MIN(spend) FROM outcomes WHERE spend > 0))
                                                         AS customers_at_smallest,
    MAX(spend)                                           AS largest_spend,
    COUNT(*) FILTER (WHERE spend = (SELECT MAX(spend) FROM outcomes))
                                                         AS customers_at_largest
FROM outcomes;
