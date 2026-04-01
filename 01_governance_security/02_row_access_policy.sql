-- =============================================================================
-- SNOWFLAKE POC: Row-Level Security (Row Access Policies)
-- =============================================================================
-- TIME ESTIMATE: ~30 minutes
-- ROLE REQUIRED: ACCOUNTADMIN
-- MAPS TO: Requirement #6 (access by schema/object/granular level)
-- DOC: https://docs.snowflake.com/en/user-guide/security-row-intro
-- =============================================================================

-- >>> USER INPUT REQUIRED: Update database/schema if different from setup
SET poc_database = 'SNOWFLAKE_POC';          -- <<< CHANGE if different
SET poc_schema = 'POC_TESTS';              -- <<< CHANGE if different

USE ROLE ACCOUNTADMIN;
USE DATABASE IDENTIFIER($poc_database);
USE SCHEMA IDENTIFIER($poc_schema);

-- Step 1: Create a mapping table that links roles to business units
CREATE OR REPLACE TABLE role_bu_mapping (
    role_name VARCHAR(100),
    business_unit VARCHAR(50)
);

-- >>> USER INPUT REQUIRED: Adjust role-to-BU mapping for actual AD groups
INSERT INTO role_bu_mapping VALUES
    ('POC_FINANCE_TEAM', 'finance'),
    ('POC_ENGINEERING_TEAM', 'engineering'),
    ('POC_SALES_TEAM', 'sales'),
    ('POC_DATA_ENGINEER', 'finance'),
    ('POC_DATA_ENGINEER', 'engineering'),
    ('POC_DATA_ENGINEER', 'sales'),
    ('POC_DATA_ANALYST', 'finance'),
    ('POC_DATA_ANALYST', 'engineering'),
    ('POC_DATA_ANALYST', 'sales');

-- Step 2: Create row access policy
CREATE OR REPLACE ROW ACCESS POLICY rap_business_unit AS (bu VARCHAR) RETURNS BOOLEAN ->
  CURRENT_ROLE() IN ('ACCOUNTADMIN', 'SYSADMIN')
  OR EXISTS (
    SELECT 1 FROM role_bu_mapping
    WHERE role_name = CURRENT_ROLE()
      AND business_unit = bu
  );

-- Step 3: Apply the policy to tables
ALTER TABLE customers ADD ROW ACCESS POLICY rap_business_unit ON (business_unit);
ALTER TABLE transactions ADD ROW ACCESS POLICY rap_business_unit ON (business_unit);

-- Step 4: Verify - ACCOUNTADMIN sees all rows
SELECT business_unit, COUNT(*) AS row_count
FROM customers
GROUP BY business_unit
ORDER BY business_unit;

-- >>> USER INPUT REQUIRED: Test with team-specific roles
-- USE ROLE POC_FINANCE_TEAM;
-- SELECT business_unit, COUNT(*) AS row_count
-- FROM customers
-- GROUP BY business_unit;
-- Expected: only 'finance' rows visible

-- USE ROLE POC_ENGINEERING_TEAM;
-- SELECT business_unit, COUNT(*) AS row_count
-- FROM customers
-- GROUP BY business_unit;
-- Expected: only 'engineering' rows visible

-- Cleanup (run only if removing the test):
-- ALTER TABLE customers DROP ROW ACCESS POLICY rap_business_unit;
-- ALTER TABLE transactions DROP ROW ACCESS POLICY rap_business_unit;
