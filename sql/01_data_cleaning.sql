-- =====================================================================
-- RFM Customer Segmentation & Retention ROI Analysis
-- Step 1: Schema Setup, Union & Data Cleaning (PostgreSQL)
-- =====================================================================

CREATE SCHEMA IF NOT EXISTS customer_analysis;

-- 1. Create raw staging tables for both years (loaded as TEXT)
CREATE TABLE customer_analysis.retail_09_10 (
    invoice       TEXT,
    stock_code    TEXT,
    description   TEXT,
    quantity      TEXT,
    invoice_date  TEXT,
    price         TEXT,
    customer_id   TEXT,
    country       TEXT
);

CREATE TABLE customer_analysis.retail_10_11 (
    invoice       TEXT,
    stock_code    TEXT,
    description   TEXT,
    quantity      TEXT,
    invoice_date  TEXT,
    price         TEXT,
    customer_id   TEXT,
    country       TEXT
);

-- 2. Combine both yearly tables into one table
CREATE TABLE customer_analysis.retail_combined AS
SELECT * FROM customer_analysis.retail_09_10
UNION ALL
SELECT * FROM customer_analysis.retail_10_11;

-- Total combined records check
SELECT COUNT(*) AS total_records
FROM customer_analysis.retail_combined;

-- 3. Check exact duplicates
SELECT
    invoice,
    stock_code,
    description,
    quantity,
    invoice_date,
    price,
    customer_id,
    country,
    COUNT(*) AS duplicate_count
FROM customer_analysis.retail_combined
GROUP BY
    invoice,
    stock_code,
    description,
    quantity,
    invoice_date,
    price,
    customer_id,
    country
HAVING COUNT(*) > 1
ORDER BY duplicate_count DESC;

-- 4. Assign unique row_id to help remove duplicates safely
ALTER TABLE customer_analysis.retail_combined
ADD COLUMN row_id BIGINT GENERATED ALWAYS AS IDENTITY;

-- 5. Copy raw combined data to a separate cleaning table
CREATE TABLE customer_analysis.retail_cleaning AS
SELECT * FROM customer_analysis.retail_combined;

-- 6. Delete duplicate rows (keeping the first occurrence)
WITH duplicate_cte AS (
    SELECT
        row_id,
        RANK() OVER (
            PARTITION BY
                invoice,
                stock_code,
                description,
                quantity,
                invoice_date,
                price,
                customer_id,
                country
            ORDER BY row_id
        ) AS rnk
    FROM customer_analysis.retail_cleaning
)
DELETE FROM customer_analysis.retail_cleaning
WHERE row_id IN (
    SELECT row_id
    FROM duplicate_cte
    WHERE rnk > 1
);

-- 7. Convert columns to proper data types
ALTER TABLE customer_analysis.retail_cleaning
    ALTER COLUMN invoice TYPE VARCHAR(20),
    ALTER COLUMN stock_code TYPE VARCHAR(30),
    ALTER COLUMN quantity TYPE INTEGER USING NULLIF(TRIM(quantity), '')::INTEGER,
    ALTER COLUMN invoice_date TYPE TIMESTAMP USING TO_TIMESTAMP(invoice_date, 'DD-MM-YYYY HH24:MI'),
    ALTER COLUMN price TYPE NUMERIC(10,2) USING NULLIF(TRIM(price), '')::NUMERIC(10,2),
    ALTER COLUMN customer_id TYPE INTEGER USING NULLIF(TRIM(customer_id), '')::INTEGER,
    ALTER COLUMN country TYPE VARCHAR(50);

-- Verify updated data types
SELECT column_name, data_type
FROM information_schema.columns
WHERE table_schema = 'customer_analysis'
  AND table_name = 'retail_cleaning'
ORDER BY ordinal_position;

-- 8. Missing values check
SELECT
    COUNT(*) AS total_records,
    COUNT(*) FILTER (WHERE invoice IS NULL) AS missing_invoice,
    COUNT(*) FILTER (WHERE stock_code IS NULL) AS missing_stock_code,
    COUNT(*) FILTER (WHERE description IS NULL) AS missing_description,
    COUNT(*) FILTER (WHERE quantity IS NULL) AS missing_quantity,
    COUNT(*) FILTER (WHERE invoice_date IS NULL) AS missing_invoice_date,
    COUNT(*) FILTER (WHERE price IS NULL) AS missing_price,
    COUNT(*) FILTER (WHERE customer_id IS NULL) AS missing_customer_id,
    COUNT(*) FILTER (WHERE country IS NULL) AS missing_country
FROM customer_analysis.retail_cleaning;

-- Remove records without customer_id (cannot be used for customer-level RFM analysis)
DELETE FROM customer_analysis.retail_cleaning
WHERE customer_id IS NULL;

-- 9. Check and remove cancelled invoices (starting with 'C')
SELECT
    COUNT(*) AS total_records,
    COUNT(*) FILTER (WHERE invoice LIKE 'C%') AS cancelled_records,
    COUNT(*) FILTER (WHERE invoice NOT LIKE 'C%') AS normal_records
FROM customer_analysis.retail_cleaning;

DELETE FROM customer_analysis.retail_cleaning
WHERE invoice LIKE 'C%';

-- 10. Validate quantities (Final valid records: 779,495)
SELECT
    COUNT(*) AS total_records,
    COUNT(*) FILTER (WHERE quantity < 0) AS negative_quantity,
    COUNT(*) FILTER (WHERE quantity = 0) AS zero_quantity,
    COUNT(*) FILTER (WHERE quantity > 0) AS positive_quantity
FROM customer_analysis.retail_cleaning;

-- 11. Check price anomalies (0-price rows represent complimentary items)
SELECT
    COUNT(*) AS total_records,
    COUNT(*) FILTER (WHERE price < 0) AS negative_price,
    COUNT(*) FILTER (WHERE price = 0) AS zero_price,
    COUNT(*) FILTER (WHERE price > 0) AS positive_price
FROM customer_analysis.retail_cleaning;

-- 12. Check and trim extra whitespace in text columns
SELECT
    COUNT(*) FILTER (WHERE description <> TRIM(description)) AS description_extra_spaces,
    COUNT(*) FILTER (WHERE country <> TRIM(country)) AS country_extra_spaces
FROM customer_analysis.retail_cleaning;

UPDATE customer_analysis.retail_cleaning
SET description = TRIM(description)
WHERE description <> TRIM(description);

-- 13. Add calculated revenue column (quantity * price)
ALTER TABLE customer_analysis.retail_cleaning
ADD COLUMN revenue NUMERIC(12,2);

UPDATE customer_analysis.retail_cleaning
SET revenue = quantity * price;
