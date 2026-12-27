-- 02_split_tables.sql
-- Question: How would a company store this data, instead of as one flat file?
--
-- Splits the staging table into three:
--   customers          what was known before the email
--   email_assignments  which group each customer was randomly put in
--   outcomes           what happened in the two weeks after
--
-- The split is by design, since the source is a single table.
--
-- Everything runs as one transaction: if any row breaks a rule, nothing is saved.
-- Running it again deletes the three tables and rebuilds them from staging.

BEGIN;

DROP TABLE IF EXISTS outcomes;
DROP TABLE IF EXISTS email_assignments;
DROP TABLE IF EXISTS customers;

-- Yes/no columns are stored as 1 and 0, as in the source, so that their average
-- is a rate (for example, AVG(visit) is the visit rate).

CREATE TABLE customers (
    customer_id     integer       PRIMARY KEY,
    recency         smallint      NOT NULL,   -- months since last purchase
    history_segment text          NOT NULL,   -- category of past-year spend
    history         numeric(10,2) NOT NULL,   -- dollars spent in the past year
    mens            smallint      NOT NULL CHECK (mens   IN (0, 1)),
    womens          smallint      NOT NULL CHECK (womens IN (0, 1)),
    zip_code        text          NOT NULL,   -- type of area, not an actual zip code
    newbie          smallint      NOT NULL CHECK (newbie IN (0, 1)),
    channel         text          NOT NULL
);

-- The source calls this column "segment". It is renamed email_group here, because
-- the analysis uses "segment" for types of customer.

CREATE TABLE email_assignments (
    customer_id integer PRIMARY KEY REFERENCES customers (customer_id),
    email_group text    NOT NULL
        CHECK (email_group IN ('Mens E-Mail', 'Womens E-Mail', 'No E-Mail'))
);

CREATE TABLE outcomes (
    customer_id integer       PRIMARY KEY REFERENCES customers (customer_id),
    visit       smallint      NOT NULL CHECK (visit      IN (0, 1)),
    conversion  smallint      NOT NULL CHECK (conversion IN (0, 1)),
    spend       numeric(10,2) NOT NULL CHECK (spend >= 0)
);

-- customers is filled first, because the other two tables refer to it.

INSERT INTO customers
    (customer_id, recency, history_segment, history, mens, womens, zip_code, newbie, channel)
SELECT
    customer_id,
    recency::smallint,
    history_segment,
    history::numeric(10,2),
    mens::smallint,
    womens::smallint,
    zip_code,
    newbie::smallint,
    channel
FROM staging_email_test;

INSERT INTO email_assignments (customer_id, email_group)
SELECT customer_id, segment
FROM staging_email_test;

INSERT INTO outcomes (customer_id, visit, conversion, spend)
SELECT
    customer_id,
    visit::smallint,
    conversion::smallint,
    spend::numeric(10,2)
FROM staging_email_test;

COMMIT;
