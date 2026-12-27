-- 01_create_staging.sql
-- Question: How do we get the source file into PostgreSQL exactly as published?
--
-- Creates one "staging" table that mirrors the CSV. Every column is text, so the
-- import can't fail on, or quietly change, an unexpected value. Types are applied
-- in 02_split_tables.sql.
--
-- The source has no customer ID. PostgreSQL numbers the rows as they arrive, so
-- customer_id 1 is the first customer in the file.
--
-- Run this first, then import the CSV into staging_email_test.
-- Running it again deletes the table and starts over.

DROP TABLE IF EXISTS staging_email_test;

CREATE TABLE staging_email_test (
    customer_id     integer GENERATED ALWAYS AS IDENTITY,
    recency         text,
    history_segment text,
    history         text,
    mens            text,
    womens          text,
    zip_code        text,
    newbie          text,
    channel         text,
    segment         text,
    visit           text,
    conversion      text,
    spend           text
);
