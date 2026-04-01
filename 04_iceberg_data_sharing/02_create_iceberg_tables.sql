-- =============================================================================
-- SNOWFLAKE POC: Creating Iceberg Tables via Catalog-Linked Database
-- =============================================================================
-- TIME ESTIMATE: ~1 hour
-- ROLE REQUIRED: ACCOUNTADMIN (or role with CREATE ICEBERG TABLE)
-- MAPS TO: Requirements #1, #11 (read/write Iceberg, full feature set)
-- DOC: https://docs.snowflake.com/en/user-guide/tables-iceberg-catalog-linked-database
-- =============================================================================

USE ROLE ACCOUNTADMIN;

-- =============================================================================
-- STEP 1: Create the Catalog-Linked Database
-- =============================================================================
-- A catalog-linked database auto-discovers ALL namespaces and tables
-- from Glue and syncs them into Snowflake.
--
-- PREREQUISITES:
--   1. External volume created (01_ file, Part A)
--   2. PrivateLink endpoint provisioned for Glue (01_ file, Part B)
--   3. Catalog integration created with AWS_PRIVATE_GLUE (01_ file, Part C)
--   4. SYSTEM$VERIFY_CATALOG_INTEGRATION passed (01_ file, Part C)

-- >>> USER INPUT REQUIRED: Adjust EXTERNAL_VOLUME if using a different volume name.

CREATE DATABASE poc_glue_db
  LINKED_CATALOG = (
    CATALOG = 'poc_glue_catalog'
    EXTERNAL_VOLUME = 'poc_iceberg_vol'        -- <<< CHANGE: must match 01_ file
  );

-- =============================================================================
-- STEP 2: Verify Configuration & Sync Status
-- =============================================================================

SELECT SYSTEM$GET_CATALOG_LINKED_DATABASE_CONFIG('poc_glue_db');

-- Run this periodically; default sync interval is 30 seconds.
SELECT SYSTEM$CATALOG_LINK_STATUS('poc_glue_db');

-- List discovered Iceberg tables
SHOW ICEBERG TABLES IN DATABASE poc_glue_db;

-- =============================================================================
-- STEP 3: Query Discovered Tables
-- =============================================================================
-- >>> USER INPUT REQUIRED: Replace with actual Glue namespace and table names.
-- IMPORTANT (Glue case sensitivity): For databases linked to AWS Glue, you MUST
-- use lowercase letters and surround schema, table, and column names in double quotes.
-- DOC: https://docs.snowflake.com/en/user-guide/tables-iceberg-catalog-linked-database#requirements-for-identifier-resolution

-- SELECT * FROM poc_glue_db."my_namespace"."my_table" LIMIT 10;    -- <<< CHANGE
-- SELECT * FROM poc_glue_db."analytics"."transactions" LIMIT 10;   -- <<< CHANGE

-- =============================================================================
-- STEP 4: Create Schemas in Glue via Snowflake
-- =============================================================================
-- DOC: https://docs.snowflake.com/en/user-guide/tables-iceberg-externally-managed-writes

-- MUST use lowercase + double quotes for Glue:
-- CREATE SCHEMA poc_glue_db."new_namespace";                       -- <<< CHANGE

-- =============================================================================
-- STEP 5: Create Iceberg Tables in Glue via Snowflake
-- =============================================================================
-- MUST use lowercase + double quotes for Glue:

-- CREATE ICEBERG TABLE poc_glue_db."new_namespace"."new_table" (   -- <<< CHANGE
--   id INT,
--   name STRING,
--   created_at TIMESTAMP
-- );

-- =============================================================================
-- STEP 6: Write to Tables
-- =============================================================================

-- INSERT INTO poc_glue_db."my_namespace"."my_table"                -- <<< CHANGE
-- VALUES (1, 'test', CURRENT_TIMESTAMP());

-- =============================================================================
-- STEP 7: Test Iceberg Feature Set (Requirement #11)
-- =============================================================================
-- Run these against any discovered or created table.

-- Time Travel (replace with your actual table reference):
-- SELECT * FROM poc_glue_db."my_namespace"."my_table"              -- <<< CHANGE
--   AT (OFFSET => -60)
-- LIMIT 10;

-- Schema inspection:
-- DESCRIBE ICEBERG TABLE poc_glue_db."my_namespace"."my_table";    -- <<< CHANGE

-- Filter push-down (check query plan):
-- EXPLAIN
-- SELECT * FROM poc_glue_db."my_namespace"."my_table"              -- <<< CHANGE
-- WHERE id = 1;

-- =============================================================================
-- Monitor Credit Usage
-- =============================================================================

-- SELECT * FROM SNOWFLAKE.ACCOUNT_USAGE.CATALOG_LINKED_DATABASE_USAGE_HISTORY
--   WHERE DATABASE_NAME = 'POC_GLUE_DB'
--   ORDER BY START_TIME DESC;

SHOW ICEBERG TABLES IN DATABASE poc_glue_db;
