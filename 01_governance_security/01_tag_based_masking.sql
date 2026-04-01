-- =============================================================================
-- SNOWFLAKE POC: Tag-Based Dynamic Data Masking
-- =============================================================================
-- TIME ESTIMATE: ~30 minutes
-- ROLE REQUIRED: ACCOUNTADMIN
-- MAPS TO: Requirements #3, #16 (PII masking for user groups based on AD groups)
-- DOC: https://docs.snowflake.com/user-guide/tag-based-masking-policies
-- =============================================================================

-- >>> USER INPUT REQUIRED: Update database/schema if different from setup
SET poc_database = 'SNOWFLAKE_POC';          -- <<< CHANGE if different
SET poc_schema = 'POC_TESTS';              -- <<< CHANGE if different

USE ROLE ACCOUNTADMIN;
USE DATABASE IDENTIFIER($poc_database);
USE SCHEMA IDENTIFIER($poc_schema);

-- Step 1: Create tags for classifying sensitive data
CREATE OR ALTER TAG pii_type
  ALLOWED_VALUES 'EMAIL', 'PHONE', 'PERSONAL_ID', 'NAME', 'DOB'
  COMMENT = 'Classifies PII data types for masking';

CREATE OR ALTER TAG business_unit
  ALLOWED_VALUES 'finance', 'engineering', 'sales'
  COMMENT = 'Business unit classification for data access';

-- Step 2: Create masking policies per data type
CREATE OR REPLACE MASKING POLICY mask_string AS (val STRING) RETURNS STRING ->
  CASE
    WHEN CURRENT_ROLE() IN ('ACCOUNTADMIN', 'POC_DATA_ENGINEER') THEN val
    WHEN CURRENT_ROLE() = 'POC_FINANCE_TEAM'
         AND SYSTEM$GET_TAG_ON_CURRENT_COLUMN('business_unit') = 'finance' THEN val
    ELSE '***MASKED***'
  END;

CREATE OR REPLACE MASKING POLICY mask_email AS (val STRING) RETURNS STRING ->
  CASE
    WHEN CURRENT_ROLE() IN ('ACCOUNTADMIN', 'POC_DATA_ENGINEER') THEN val
    ELSE REGEXP_REPLACE(val, '.+@', '****@')
  END;

CREATE OR REPLACE MASKING POLICY mask_phone AS (val STRING) RETURNS STRING ->
  CASE
    WHEN CURRENT_ROLE() IN ('ACCOUNTADMIN', 'POC_DATA_ENGINEER') THEN val
    ELSE CONCAT(LEFT(val, 5), '*******')
  END;

CREATE OR REPLACE MASKING POLICY mask_personal_id AS (val STRING) RETURNS STRING ->
  CASE
    WHEN CURRENT_ROLE() IN ('ACCOUNTADMIN', 'POC_DATA_ENGINEER') THEN val
    ELSE CONCAT('***', RIGHT(val, 4))
  END;

CREATE OR REPLACE MASKING POLICY mask_date AS (val DATE) RETURNS DATE ->
  CASE
    WHEN CURRENT_ROLE() IN ('ACCOUNTADMIN', 'POC_DATA_ENGINEER') THEN val
    ELSE DATE_FROM_PARTS(YEAR(val), 1, 1)
  END;

-- Step 3: Assign masking policies to the PII tag
ALTER TAG pii_type SET
  MASKING POLICY mask_email   FOR TYPE = 'EMAIL',
  MASKING POLICY mask_phone   FOR TYPE = 'PHONE',
  MASKING POLICY mask_personal_id FOR TYPE = 'PERSONAL_ID',
  MASKING POLICY mask_string  FOR TYPE = 'NAME',
  MASKING POLICY mask_date    FOR TYPE = 'DOB';

-- Step 4: Apply tags to the customers table columns
ALTER TABLE customers MODIFY COLUMN email       SET TAG pii_type = 'EMAIL';
ALTER TABLE customers MODIFY COLUMN phone       SET TAG pii_type = 'PHONE';
ALTER TABLE customers MODIFY COLUMN personal_id SET TAG pii_type = 'PERSONAL_ID';
ALTER TABLE customers MODIFY COLUMN first_name  SET TAG pii_type = 'NAME';
ALTER TABLE customers MODIFY COLUMN last_name   SET TAG pii_type = 'NAME';
ALTER TABLE customers MODIFY COLUMN date_of_birth SET TAG pii_type = 'DOB';

-- Step 5: Verify tags are assigned
SELECT *
FROM TABLE(INFORMATION_SCHEMA.TAG_REFERENCES_ALL_COLUMNS('customers', 'TABLE'));

-- Step 6: Test masking with different roles
-- As ACCOUNTADMIN (full access):
SELECT first_name, last_name, email, phone, personal_id, date_of_birth
FROM customers LIMIT 5;

-- >>> USER INPUT REQUIRED: Switch to analyst role and re-run to see masking
-- USE ROLE POC_DATA_ANALYST;
-- SELECT first_name, last_name, email, phone, personal_id, date_of_birth
-- FROM customers LIMIT 5;
-- Expected: all PII columns should be masked

-- USE ROLE POC_FINANCE_TEAM;
-- SELECT first_name, last_name, email, phone, personal_id, date_of_birth
-- FROM customers LIMIT 5;
-- Expected: PII masked, but finance BU data may show depending on policy
