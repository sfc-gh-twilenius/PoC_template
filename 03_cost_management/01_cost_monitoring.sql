-- =============================================================================
-- SNOWFLAKE POC: Total Cost of Ownership & FinOps
-- =============================================================================
-- TIME ESTIMATE: ~15 minutes
-- ROLE REQUIRED: ACCOUNTADMIN
-- MAPS TO: Requirement #17 (cost estimation), POC criterion #3
-- DOC: https://docs.snowflake.com/en/user-guide/cost-understanding-overall
-- =============================================================================

USE ROLE ACCOUNTADMIN;

-- =============================================================================
-- 1. Overall credit consumption (daily)
-- =============================================================================
SELECT
    usage_date,
    service_type,
    SUM(credits_used) AS total_credits
FROM SNOWFLAKE.ACCOUNT_USAGE.METERING_DAILY_HISTORY
WHERE usage_date >= DATEADD(day, -30, CURRENT_DATE())
GROUP BY usage_date, service_type
ORDER BY usage_date DESC, total_credits DESC;

-- =============================================================================
-- 2. Credit consumption by warehouse
-- =============================================================================
SELECT
    warehouse_name,
    SUM(credits_used) AS total_credits,
    SUM(credits_used_compute) AS compute_credits,
    SUM(credits_used_cloud_services) AS cloud_services_credits,
    COUNT(*) AS num_intervals
FROM SNOWFLAKE.ACCOUNT_USAGE.WAREHOUSE_METERING_HISTORY
WHERE start_time >= DATEADD(day, -30, CURRENT_TIMESTAMP())
GROUP BY warehouse_name
ORDER BY total_credits DESC;

-- =============================================================================
-- 3. Storage costs
-- =============================================================================
SELECT
    usage_date,
    ROUND(average_stage_bytes / POWER(1024, 4), 4) AS stage_tb,
    ROUND(average_database_bytes / POWER(1024, 4), 4) AS database_tb,
    ROUND(average_failsafe_bytes / POWER(1024, 4), 4) AS failsafe_tb
FROM SNOWFLAKE.ACCOUNT_USAGE.STORAGE_USAGE
WHERE usage_date >= DATEADD(day, -30, CURRENT_DATE())
ORDER BY usage_date DESC;

-- =============================================================================
-- 4. Most expensive queries
-- =============================================================================
SELECT
    query_id,
    user_name,
    warehouse_name,
    execution_status,
    ROUND(total_elapsed_time / 1000, 2) AS elapsed_sec,
    partitions_scanned,
    bytes_scanned,
    rows_produced,
    query_text
FROM SNOWFLAKE.ACCOUNT_USAGE.QUERY_HISTORY
WHERE start_time >= DATEADD(day, -7, CURRENT_TIMESTAMP())
  AND warehouse_name IS NOT NULL
ORDER BY total_elapsed_time DESC
LIMIT 20;

-- =============================================================================
-- 5. Serverless feature costs (auto-refresh, Snowpipe, etc.)
-- =============================================================================
SELECT
    service_type,
    usage_date,
    SUM(credits_used) AS credits
FROM SNOWFLAKE.ACCOUNT_USAGE.METERING_DAILY_HISTORY
WHERE service_type IN (
    'PIPE', 'AUTO_CLUSTERING', 'MATERIALIZED_VIEW',
    'SEARCH_OPTIMIZATION', 'REPLICATION', 'SNOWPIPE_STREAMING'
)
AND usage_date >= DATEADD(day, -30, CURRENT_DATE())
GROUP BY service_type, usage_date
ORDER BY usage_date DESC, credits DESC;

-- =============================================================================
-- 6. Iceberg auto-refresh costs (Delta-based tables)
-- =============================================================================
SELECT *
FROM SNOWFLAKE.ACCOUNT_USAGE.PIPE_USAGE_HISTORY
WHERE pipe_name IS NULL
ORDER BY start_time DESC
LIMIT 20;

-- =============================================================================
-- 7. Create a budget alert (optional)
-- =============================================================================
-- >>> USER INPUT REQUIRED: Set spending limit and notification email
-- Navigate in Snowsight: Admin -> Cost Management -> Budgets
-- Or use SQL:
-- CREATE BUDGET poc_budget
--   ON ACCOUNT
--   WITH SPENDING_LIMIT = 500        -- <<< CHANGE: credit limit
--   NOTIFICATION_INTEGRATION = <integration_name>; -- <<< CHANGE

-- =============================================================================
-- UI Alternative: Snowsight -> Admin -> Cost Management -> Account Overview
-- https://docs.snowflake.com/en/user-guide/cost-exploring-overall
-- =============================================================================
