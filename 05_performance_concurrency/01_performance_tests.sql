-- =============================================================================
-- SNOWFLAKE POC: Performance, Latency & Concurrency Testing
-- =============================================================================
-- TIME ESTIMATE: ~2-4 hours (including JMeter setup)
-- ROLE REQUIRED: ACCOUNTADMIN or role with warehouse access
-- MAPS TO: Requirements #12 (performance insights), POC criterion #5
-- =============================================================================

-- >>> USER INPUT REQUIRED: Update database/schema/warehouse
SET poc_database = 'SNOWFLAKE_POC';        -- <<< CHANGE if different
SET poc_schema = 'POC_TESTS';              -- <<< CHANGE if different
SET poc_warehouse = 'POC_WH';             -- <<< CHANGE if different

USE ROLE ACCOUNTADMIN;
USE DATABASE IDENTIFIER($poc_database);
USE SCHEMA IDENTIFIER($poc_schema);
USE WAREHOUSE IDENTIFIER($poc_warehouse);

-- =============================================================================
-- Step 1: Disable result caching for fair benchmarks
-- =============================================================================
ALTER SESSION SET USE_CACHED_RESULT = FALSE;

-- =============================================================================
-- Step 2: Sample complex queries for benchmarking
-- =============================================================================

-- Query A: Aggregation with joins
SELECT
    c.country,
    c.business_unit,
    t.txn_type,
    t.currency,
    COUNT(*) AS txn_count,
    SUM(t.amount) AS total_amount,
    AVG(t.amount) AS avg_amount,
    MIN(t.amount) AS min_amount,
    MAX(t.amount) AS max_amount
FROM transactions t
JOIN customers c ON t.customer_id = c.customer_id
WHERE t.txn_date >= DATEADD(month, -6, CURRENT_TIMESTAMP())
GROUP BY c.country, c.business_unit, t.txn_type, t.currency
ORDER BY total_amount DESC;

-- Query B: Window functions
SELECT
    customer_id,
    txn_date,
    amount,
    SUM(amount) OVER (PARTITION BY customer_id ORDER BY txn_date ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS running_total,
    ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY txn_date DESC) AS recency_rank
FROM transactions
WHERE txn_date >= DATEADD(month, -3, CURRENT_TIMESTAMP())
QUALIFY recency_rank <= 5;

-- Query C: Subquery with EXISTS
SELECT c.*
FROM customers c
WHERE EXISTS (
    SELECT 1 FROM transactions t
    WHERE t.customer_id = c.customer_id
      AND t.amount > 500
      AND t.txn_date >= DATEADD(month, -1, CURRENT_TIMESTAMP())
);

-- =============================================================================
-- Step 3: Check query performance details
-- =============================================================================

-- Get the query ID of the last query and inspect its profile
SELECT
    query_id,
    query_text,
    warehouse_name,
    ROUND(total_elapsed_time / 1000, 2) AS elapsed_sec,
    ROUND(compilation_time / 1000, 2) AS compile_sec,
    ROUND(execution_time / 1000, 2) AS exec_sec,
    partitions_total,
    partitions_scanned,
    bytes_scanned,
    rows_produced,
    ROUND(percentage_scanned_from_cache * 100, 1) AS cache_pct
FROM TABLE(INFORMATION_SCHEMA.QUERY_HISTORY())
WHERE query_text NOT ILIKE '%INFORMATION_SCHEMA%'
ORDER BY start_time DESC
LIMIT 10;

-- =============================================================================
-- Step 4: Auto-scaling test (multi-cluster warehouse)
-- =============================================================================

-- >>> USER INPUT REQUIRED: Adjust min/max clusters and size
CREATE OR REPLACE WAREHOUSE POC_SCALING_WH
  WAREHOUSE_SIZE = 'SMALL'
  MIN_CLUSTER_COUNT = 1                     -- <<< CHANGE: minimum clusters
  MAX_CLUSTER_COUNT = 4                     -- <<< CHANGE: maximum clusters
  SCALING_POLICY = 'STANDARD'
  AUTO_SUSPEND = 60
  AUTO_RESUME = TRUE;

-- Use JMeter or a load testing tool to simulate concurrent sessions against
-- POC_SCALING_WH and observe scaling behavior in:
-- Snowsight -> Admin -> Warehouses -> POC_SCALING_WH -> Activity

-- =============================================================================
-- Step 5: Warehouse isolation test (no cross-workload interference)
-- =============================================================================

-- Create separate warehouses for BI vs Ingest workloads
CREATE WAREHOUSE IF NOT EXISTS POC_BI_WH
  WAREHOUSE_SIZE = 'MEDIUM'
  AUTO_SUSPEND = 60
  AUTO_RESUME = TRUE
  INITIALLY_SUSPENDED = TRUE;

CREATE WAREHOUSE IF NOT EXISTS POC_INGEST_WH
  WAREHOUSE_SIZE = 'LARGE'
  AUTO_SUSPEND = 60
  AUTO_RESUME = TRUE
  INITIALLY_SUSPENDED = TRUE;

-- Run BI queries on POC_BI_WH and ingestion on POC_INGEST_WH simultaneously
-- to demonstrate workload isolation.

-- =============================================================================
-- Step 6: Compare Iceberg performance (if Iceberg tables exist)
-- =============================================================================
-- Run the same query against:
--   1. Native Snowflake table
--   2. Snowflake-managed Iceberg table
--   3. Externally-managed Iceberg table
-- Compare elapsed_sec and partitions_scanned from query history.

-- Cleanup
-- DROP WAREHOUSE IF EXISTS POC_SCALING_WH;
-- DROP WAREHOUSE IF EXISTS POC_BI_WH;
-- DROP WAREHOUSE IF EXISTS POC_INGEST_WH;
