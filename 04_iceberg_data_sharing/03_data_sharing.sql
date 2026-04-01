-- =============================================================================
-- SNOWFLAKE POC: Data Sharing (cross-account)
-- =============================================================================
-- TIME ESTIMATE: ~2 hours
-- ROLE REQUIRED: ACCOUNTADMIN on both accounts
-- MAPS TO: POC criterion #4 (secure data sharing without copy/ETL)
-- DOC: https://docs.snowflake.com/en/user-guide/data-sharing-provider
-- =============================================================================

USE ROLE ACCOUNTADMIN;

-- >>> USER INPUT REQUIRED: Replace with your secondary account details
SET secondary_account = '<ORG.ACCOUNT_NAME>';  -- <<< CHANGE: target account locator
SET poc_database = 'SNOWFLAKE_POC';            -- <<< CHANGE if different
SET poc_schema = 'POC_TESTS';                  -- <<< CHANGE if different

-- =============================================================================
-- SAME-REGION SHARING (simple share)
-- =============================================================================

-- Step 1: Create a share
CREATE OR REPLACE SHARE poc_data_share
  COMMENT = 'POC data share for cross-account testing';

-- Step 2: Grant access to objects
GRANT USAGE ON DATABASE IDENTIFIER($poc_database) TO SHARE poc_data_share;
GRANT USAGE ON SCHEMA IDENTIFIER($poc_database || '.' || $poc_schema) TO SHARE poc_data_share;
GRANT SELECT ON TABLE IDENTIFIER($poc_database || '.' || $poc_schema || '.customers') TO SHARE poc_data_share;
GRANT SELECT ON TABLE IDENTIFIER($poc_database || '.' || $poc_schema || '.transactions') TO SHARE poc_data_share;

-- Step 3: Add the consumer account
-- >>> USER INPUT REQUIRED: Replace with the target account
-- ALTER SHARE poc_data_share ADD ACCOUNTS = <ORG.ACCOUNT_NAME>;  -- <<< CHANGE

-- Verify the share
SHOW SHARES;
DESC SHARE poc_data_share;

-- =============================================================================
-- ON THE CONSUMER ACCOUNT (secondary):
-- =============================================================================
-- SHOW SHARES;   -- should list poc_data_share
-- CREATE DATABASE poc_shared_data FROM SHARE <ORG.PRIMARY_ACCOUNT>.poc_data_share;
-- SELECT COUNT(*) FROM poc_shared_data.POC_TESTS.customers;

-- =============================================================================
-- CROSS-REGION SHARING (via private listing)
-- =============================================================================
-- If accounts are in different regions, use a private listing instead:
-- 1. Go to Snowsight -> Data Products -> Provider Studio
-- 2. Create a new listing, select "Private"
-- 3. Add the tables/views
-- 4. Add the consumer account
-- DOC: https://docs.snowflake.com/en/collaboration/provider-listings-creating-publishing
