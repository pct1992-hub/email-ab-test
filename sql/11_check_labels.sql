-- 11_check_labels.sql
-- Question: Do the past-year labels behave the way their names suggest?
--
-- Written after the segment results, to follow up two patterns that looked odd.
-- It describes the source data and does not change any result. Nothing is shown by
-- email group.

SELECT
    COUNT(*) FILTER (WHERE history >= 500)                 AS spent_500_or_more,
    COUNT(*) FILTER (WHERE history >= 500 AND newbie = 1)  AS spent_500_or_more_and_new,
    COUNT(*) FILTER (WHERE mens = 1 AND womens = 1)        AS bought_both,
    MIN(history) FILTER (WHERE mens = 1 AND womens = 1)    AS lowest_spend_bought_both,
    ROUND(100.0 * AVG(newbie), 1)                          AS percent_new
FROM customers;
