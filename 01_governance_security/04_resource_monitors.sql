-- =============================================================================
-- SNOWFLAKE POC: Resource Monitors (limit resources per user/group)
-- =============================================================================
-- TIME ESTIMATE: ~15 minutes
-- ROLE REQUIRED: ACCOUNTADMIN
-- MAPS TO: Requirement #15 (limit resources per user or user group)
-- =============================================================================

USE ROLE ACCOUNTADMIN;

-- >>> USER INPUT REQUIRED: Set credit limits appropriate for the POC
-- These values control how many credits each team's warehouse can consume

-- Step 1: Create separate warehouses per team for resource isolation
CREATE WAREHOUSE IF NOT EXISTS POC_FINANCE_WH
  WAREHOUSE_SIZE = 'SMALL'
  AUTO_SUSPEND = 60
  AUTO_RESUME = TRUE
  INITIALLY_SUSPENDED = TRUE
  STATEMENT_TIMEOUT_IN_SECONDS = 300       -- <<< CHANGE: max query runtime (seconds)
  STATEMENT_QUEUED_TIMEOUT_IN_SECONDS = 60;

CREATE WAREHOUSE IF NOT EXISTS POC_ENGINEERING_WH
  WAREHOUSE_SIZE = 'SMALL'
  AUTO_SUSPEND = 60
  AUTO_RESUME = TRUE
  INITIALLY_SUSPENDED = TRUE
  STATEMENT_TIMEOUT_IN_SECONDS = 600       -- <<< CHANGE: max query runtime (seconds)
  STATEMENT_QUEUED_TIMEOUT_IN_SECONDS = 120;

-- Step 2: Create resource monitors with credit limits
-- >>> USER INPUT REQUIRED: Adjust CREDIT_QUOTA per team
CREATE OR REPLACE RESOURCE MONITOR poc_finance_monitor
  WITH CREDIT_QUOTA = 100                  -- <<< CHANGE: monthly credit limit
  FREQUENCY = MONTHLY
  START_TIMESTAMP = IMMEDIATELY
  TRIGGERS
    ON 75 PERCENT DO NOTIFY
    ON 90 PERCENT DO NOTIFY
    ON 100 PERCENT DO SUSPEND;

CREATE OR REPLACE RESOURCE MONITOR poc_engineering_monitor
  WITH CREDIT_QUOTA = 200                  -- <<< CHANGE: monthly credit limit
  FREQUENCY = MONTHLY
  START_TIMESTAMP = IMMEDIATELY
  TRIGGERS
    ON 75 PERCENT DO NOTIFY
    ON 90 PERCENT DO NOTIFY
    ON 100 PERCENT DO SUSPEND;

-- Step 3: Assign resource monitors to warehouses
ALTER WAREHOUSE POC_FINANCE_WH SET RESOURCE_MONITOR = poc_finance_monitor;
ALTER WAREHOUSE POC_ENGINEERING_WH SET RESOURCE_MONITOR = poc_engineering_monitor;

-- Step 4: Grant warehouse access to the appropriate roles
GRANT USAGE ON WAREHOUSE POC_FINANCE_WH TO ROLE POC_FINANCE_TEAM;
GRANT USAGE ON WAREHOUSE POC_ENGINEERING_WH TO ROLE POC_ENGINEERING_TEAM;

-- Verify
SHOW RESOURCE MONITORS;
SHOW WAREHOUSES LIKE 'POC_%';
