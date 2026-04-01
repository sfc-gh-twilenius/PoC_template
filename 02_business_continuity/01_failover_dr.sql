-- =============================================================================
-- SNOWFLAKE POC: Business Continuity & Disaster Recovery (DORA)
-- =============================================================================
-- TIME ESTIMATE: ~4 hours (most time is waiting for initial replication)
-- ROLE REQUIRED: ACCOUNTADMIN on BOTH accounts
-- MAPS TO: Requirement #18 (secure channel), POC criterion #2
-- DOC: https://docs.snowflake.com/en/sql-reference/sql/create-failover-group
-- =============================================================================

-- >>> USER INPUT REQUIRED: You need TWO Snowflake accounts in DIFFERENT regions
-- Account 1 (primary): your current POC account
-- Account 2 (secondary): <<< CHANGE: create a 2nd account in a different region >>>

-- Replace these with actual values:
SET primary_account = '<YOUR_ACCOUNT_LOCATOR>.<REGION>';    -- <<< Your current account
SET secondary_account = '<ORG.ACCOUNT_NAME>';    -- <<< CHANGE: 2nd account locator
SET poc_database = 'SNOWFLAKE_POC';              -- <<< CHANGE if different

-- =============================================================================
-- RUN ON ACCOUNT 1 (PRIMARY)
-- =============================================================================

USE ROLE ACCOUNTADMIN;

-- Step 1: Enable replication for the account (if not already)
-- This may already be enabled; check with:
SHOW REPLICATION ACCOUNTS;

-- Step 2: Create a failover group
-- >>> USER INPUT REQUIRED: Add all databases and external volumes to replicate
CREATE FAILOVER GROUP IF NOT EXISTS poc_dr_group
  OBJECT_TYPES = DATABASES, ROLES, WAREHOUSES, INTEGRATIONS
  ALLOWED_DATABASES = SNOWFLAKE_POC                -- <<< CHANGE: add your databases
  ALLOWED_INTEGRATION_TYPES = SECURITY INTEGRATIONS
  ALLOWED_ACCOUNTS = <ORG.SECONDARY_ACCOUNT>     -- <<< CHANGE: org.account format
  REPLICATION_SCHEDULE = '10 MINUTE';            -- <<< CHANGE: replication frequency

-- Step 3: Verify the failover group
SHOW FAILOVER GROUPS;

-- Check replication status
SELECT *
FROM TABLE(INFORMATION_SCHEMA.REPLICATION_GROUP_REFRESH_HISTORY('POC_DR_GROUP'))
ORDER BY phase_name;

-- =============================================================================
-- RUN ON ACCOUNT 2 (SECONDARY) - switch connection to 2nd account
-- =============================================================================

-- Step 4: Create the replica failover group on the secondary account
-- >>> USER INPUT REQUIRED: Run these commands on the SECONDARY account
-- USE ROLE ACCOUNTADMIN;
--
-- CREATE FAILOVER GROUP poc_dr_group
--   AS REPLICA OF <ORG>.<PRIMARY_ACCOUNT>.poc_dr_group;  -- <<< CHANGE

-- Step 5: Wait for initial replication (can take hours for large datasets)
-- Monitor progress:
-- SELECT *
-- FROM TABLE(INFORMATION_SCHEMA.REPLICATION_GROUP_REFRESH_PROGRESS('POC_DR_GROUP'));

-- =============================================================================
-- FAILOVER TEST (run on SECONDARY account)
-- =============================================================================

-- Step 6: Initiate failover to secondary
-- >>> USER INPUT REQUIRED: Run this on the SECONDARY account to simulate DR
-- ALTER FAILOVER GROUP poc_dr_group PRIMARY;

-- Step 7: Verify data is accessible on the new primary
-- USE DATABASE SNOWFLAKE_POC;
-- SELECT COUNT(*) FROM POC_TESTS.customers;
-- SELECT COUNT(*) FROM POC_TESTS.transactions;

-- Step 8: Verify writes work on new primary
-- INSERT INTO POC_TESTS.customers (first_name, last_name, email, country, business_unit)
-- VALUES ('DR_Test', 'User', 'dr@test.com', 'Estonia', 'engineering');

-- =============================================================================
-- FAILBACK (run on original PRIMARY after test)
-- =============================================================================
-- ALTER FAILOVER GROUP poc_dr_group PRIMARY;

-- =============================================================================
-- NETWORK SECURITY: Private connectivity (Requirement #18)
-- =============================================================================
-- For AWS PrivateLink setup:
-- https://docs.snowflake.com/en/user-guide/admin-security-privatelink
--
-- >>> USER INPUT REQUIRED: Your AWS VPC ID and subnet details
-- Step 1: Enable PrivateLink on the Snowflake account
-- SELECT SYSTEM$GET_PRIVATELINK_CONFIG();
--
-- Step 2: Use the output to create a VPC endpoint in your AWS account
-- pointing to the Snowflake PrivateLink endpoint.
