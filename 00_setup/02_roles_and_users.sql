-- =============================================================================
-- SNOWFLAKE POC: Roles & Users Setup (simulating AD group mapping)
-- =============================================================================
-- TIME ESTIMATE: 10 minutes
-- ROLE REQUIRED: USERADMIN / ACCOUNTADMIN
-- MAPS TO: Requirement #3 (user/group management, AD security groups)
-- =============================================================================

USE ROLE USERADMIN;

-- >>> USER INPUT REQUIRED: Replace with actual AD group names / user names
-- These roles simulate the AD security groups that will be mapped via SCIM

CREATE ROLE IF NOT EXISTS POC_DATA_ENGINEER;
CREATE ROLE IF NOT EXISTS POC_DATA_ANALYST;
CREATE ROLE IF NOT EXISTS POC_FINANCE_TEAM;
CREATE ROLE IF NOT EXISTS POC_ENGINEERING_TEAM;
CREATE ROLE IF NOT EXISTS POC_SALES_TEAM;
CREATE ROLE IF NOT EXISTS POC_ADMIN;

USE ROLE SECURITYADMIN;

GRANT ROLE POC_DATA_ENGINEER TO ROLE POC_ADMIN;
GRANT ROLE POC_DATA_ANALYST TO ROLE POC_ADMIN;
GRANT ROLE POC_FINANCE_TEAM TO ROLE POC_ADMIN;
GRANT ROLE POC_ENGINEERING_TEAM TO ROLE POC_ADMIN;
GRANT ROLE POC_SALES_TEAM TO ROLE POC_ADMIN;
GRANT ROLE POC_ADMIN TO ROLE SYSADMIN;

-- >>> USER INPUT REQUIRED: Replace with actual Snowflake account details
-- Database/schema/warehouse names must match what was created in 01_account_setup.sql
SET poc_database = 'SNOWFLAKE_POC';        -- <<< CHANGE if different
SET poc_schema = 'POC_TESTS';              -- <<< CHANGE if different
SET poc_warehouse = 'POC_WH';             -- <<< CHANGE if different

USE ROLE ACCOUNTADMIN;

GRANT USAGE ON DATABASE IDENTIFIER($poc_database) TO ROLE POC_DATA_ENGINEER;
GRANT USAGE ON DATABASE IDENTIFIER($poc_database) TO ROLE POC_DATA_ANALYST;
GRANT USAGE ON DATABASE IDENTIFIER($poc_database) TO ROLE POC_FINANCE_TEAM;
GRANT USAGE ON DATABASE IDENTIFIER($poc_database) TO ROLE POC_ENGINEERING_TEAM;
GRANT USAGE ON DATABASE IDENTIFIER($poc_database) TO ROLE POC_SALES_TEAM;

GRANT USAGE ON SCHEMA IDENTIFIER($poc_database || '.' || $poc_schema) TO ROLE POC_DATA_ENGINEER;
GRANT USAGE ON SCHEMA IDENTIFIER($poc_database || '.' || $poc_schema) TO ROLE POC_DATA_ANALYST;
GRANT USAGE ON SCHEMA IDENTIFIER($poc_database || '.' || $poc_schema) TO ROLE POC_FINANCE_TEAM;
GRANT USAGE ON SCHEMA IDENTIFIER($poc_database || '.' || $poc_schema) TO ROLE POC_ENGINEERING_TEAM;
GRANT USAGE ON SCHEMA IDENTIFIER($poc_database || '.' || $poc_schema) TO ROLE POC_SALES_TEAM;

GRANT SELECT ON ALL TABLES IN SCHEMA IDENTIFIER($poc_database || '.' || $poc_schema) TO ROLE POC_DATA_ANALYST;
GRANT SELECT ON ALL TABLES IN SCHEMA IDENTIFIER($poc_database || '.' || $poc_schema) TO ROLE POC_FINANCE_TEAM;
GRANT SELECT ON ALL TABLES IN SCHEMA IDENTIFIER($poc_database || '.' || $poc_schema) TO ROLE POC_ENGINEERING_TEAM;
GRANT SELECT ON ALL TABLES IN SCHEMA IDENTIFIER($poc_database || '.' || $poc_schema) TO ROLE POC_SALES_TEAM;

GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA IDENTIFIER($poc_database || '.' || $poc_schema) TO ROLE POC_DATA_ENGINEER;

GRANT USAGE ON WAREHOUSE IDENTIFIER($poc_warehouse) TO ROLE POC_DATA_ENGINEER;
GRANT USAGE ON WAREHOUSE IDENTIFIER($poc_warehouse) TO ROLE POC_DATA_ANALYST;
GRANT USAGE ON WAREHOUSE IDENTIFIER($poc_warehouse) TO ROLE POC_FINANCE_TEAM;
GRANT USAGE ON WAREHOUSE IDENTIFIER($poc_warehouse) TO ROLE POC_ENGINEERING_TEAM;
GRANT USAGE ON WAREHOUSE IDENTIFIER($poc_warehouse) TO ROLE POC_SALES_TEAM;

-- >>> USER INPUT REQUIRED: Create test users or map existing users
-- Replace with actual test user names for the POC
-- CREATE USER IF NOT EXISTS poc_test_analyst
--   PASSWORD = '<<< CHANGE: strong password >>>'  -- <<< CHANGE
--   DEFAULT_ROLE = POC_DATA_ANALYST
--   DEFAULT_WAREHOUSE = 'POC_WH';
-- GRANT ROLE POC_DATA_ANALYST TO USER poc_test_analyst;

-- For production: use SCIM integration with Entra ID / AD
-- https://docs.snowflake.com/en/user-guide/admin-security-fed-auth-configure-idp

SHOW ROLES LIKE 'POC_%';
