-- =============================================================================
-- SNOWFLAKE POC: User Experience & Self-Service
-- =============================================================================
-- TIME ESTIMATE: ~1 hour
-- ROLE REQUIRED: Any role with table access
-- MAPS TO: POC criterion #6 (analyst productivity, self-service, NL-to-data)
-- =============================================================================

-- >>> USER INPUT REQUIRED: Update database/schema if different
SET poc_database = 'SNOWFLAKE_POC';        -- <<< CHANGE if different
SET poc_schema = 'POC_TESTS';              -- <<< CHANGE if different

USE DATABASE IDENTIFIER($poc_database);
USE SCHEMA IDENTIFIER($poc_schema);

-- =============================================================================
-- 1. Standard SQL capabilities (no retraining needed)
-- =============================================================================

-- CTEs
WITH high_value_customers AS (
    SELECT
        c.customer_id,
        c.first_name || ' ' || c.last_name AS full_name,
        c.country,
        SUM(t.amount) AS total_spent
    FROM customers c
    JOIN transactions t ON c.customer_id = t.customer_id
    GROUP BY c.customer_id, full_name, c.country
    HAVING SUM(t.amount) > 10000
)
SELECT country, COUNT(*) AS hv_customers, AVG(total_spent) AS avg_spent
FROM high_value_customers
GROUP BY country
ORDER BY hv_customers DESC;

-- PIVOT
SELECT *
FROM (
    SELECT country, txn_type, amount
    FROM transactions t JOIN customers c ON t.customer_id = c.customer_id
)
PIVOT (SUM(amount) FOR txn_type IN ('TRANSFER', 'PAYMENT', 'WITHDRAWAL', 'DEPOSIT'))
ORDER BY country;

-- =============================================================================
-- 2. Snowflake Intelligence (natural language to SQL)
-- =============================================================================
-- Snowflake Intelligence allows business users to ask questions in plain English.
-- Setup:
-- 1. Navigate to Snowsight -> AI & ML -> Snowflake Intelligence
-- 2. Create a new analyst with access to SNOWFLAKE_POC.POC_TESTS tables
-- 3. Users can ask questions like:
--    - "How many customers are in each country?"
--    - "What was the total transaction amount last month?"
--    - "Show me the top 10 customers by transaction volume"
--
-- No SQL skills required for basic data exploration.
-- DOC: https://docs.snowflake.com/en/user-guide/snowflake-intelligence

-- =============================================================================
-- 3. Snowsight features for self-service
-- =============================================================================
-- a. Worksheets: collaborative SQL editing with auto-complete
-- b. Dashboards: drag-and-drop charts from query results
-- c. Filters: dynamic filters across dashboard tiles
-- d. Sharing: share worksheets and dashboards with other users
--
-- To test: Create a simple dashboard from the queries above.
-- Snowsight -> Projects -> Dashboards -> + Dashboard

-- =============================================================================
-- 4. Quick test: verify these work for analysts
-- =============================================================================
-- Switch to analyst role and confirm they can run basic queries:
-- USE ROLE POC_DATA_ANALYST;
-- SELECT country, COUNT(*) FROM customers GROUP BY country;
