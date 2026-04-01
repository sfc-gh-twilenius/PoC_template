-- =============================================================================
-- SNOWFLAKE POC: Connectivity Testing
-- =============================================================================
-- TIME ESTIMATE: ~1-2 hours across tools
-- ROLE REQUIRED: Depends on the tool
-- MAPS TO: Requirements #7-10 (SAP BO, Power BI, SAP DS, ODBC/JDBC)
-- =============================================================================

-- =============================================================================
-- 1. ODBC / JDBC CONNECTION PARAMETERS (Requirement #10)
-- =============================================================================
-- Use these settings in DBeaver, DataGrip, or any JDBC/ODBC client:
--
-- >>> USER INPUT REQUIRED: Replace placeholders
--
-- | Parameter        | Value                                              |
-- |------------------|----------------------------------------------------|
-- | Account          | <YOUR_ACCOUNT_LOCATOR>.<REGION>                               |
-- | Host             | <YOUR_ACCOUNT_LOCATOR>.<REGION>.snowflakecomputing.com        |
-- | Port             | 443                                                |
-- | Database         | SNOWFLAKE_POC          <<< CHANGE if different       |
-- | Schema           | POC_TESTS            <<< CHANGE if different       |
-- | Warehouse        | POC_WH       <<< CHANGE if different       |
-- | Role             | POC_DATA_ANALYST <<< CHANGE to appropriate role |
-- | Authentication   | Username/Password or SSO (Entra ID)                |
--
-- JDBC URL format:
-- jdbc:snowflake://<YOUR_ACCOUNT_LOCATOR>.<REGION>.snowflakecomputing.com/?db=SNOWFLAKE_POC&schema=POC_TESTS&warehouse=POC_WH&role=POC_DATA_ANALYST
--
-- ODBC DSN setup:
-- Download driver: https://docs.snowflake.com/en/developer-guide/odbc/odbc-download
-- Configure DSN with the above parameters.

-- =============================================================================
-- 2. POWER BI - LIVE QUERY (Requirement #8)
-- =============================================================================
-- Power BI supports DirectQuery (live query) mode with Snowflake.
--
-- Steps:
-- 1. In Power BI Desktop: Get Data -> Snowflake
-- 2. Server: <YOUR_ACCOUNT_LOCATOR>.<REGION>.snowflakecomputing.com
-- 3. Warehouse: POC_WH               <<< CHANGE if different
-- 4. Select "DirectQuery" (NOT Import) for live queries
-- 5. Authenticate via SSO (Microsoft Entra ID) or username/password
-- 6. Browse to SNOWFLAKE_POC -> POC_TESTS -> select tables
--
-- DOC: https://docs.snowflake.com/en/user-guide/odbc-powerbi
-- NOTE: DirectQuery is fully supported. For best performance, use
--       a dedicated warehouse for BI workloads.

-- =============================================================================
-- 3. SAP BUSINESS OBJECTS (Requirement #7)
-- =============================================================================
-- SAP BusinessObjects connects via ODBC or JDBC.
--
-- Steps:
-- 1. Install the Snowflake ODBC driver on the BO server
-- 2. Create a System DSN with the parameters from section 1
-- 3. In CMC (Central Management Console), create a new ODBC connection
-- 4. Use the DSN to connect
-- 5. Build universes / reports using the Snowflake tables
--
-- Alternatively, use JDBC:
-- 1. Place the Snowflake JDBC driver .jar in the BO lib folder
-- 2. Configure a JDBC connection in the universe designer
--
-- DOC: https://docs.snowflake.com/en/user-guide/odbc-download

-- =============================================================================
-- 4. SAP DATA SERVICES (Requirement #9)
-- =============================================================================
-- SAP Data Services connects via ODBC.
--
-- Steps:
-- 1. Install Snowflake ODBC driver on the DS server
-- 2. Create System DSN (see section 1 parameters)
-- 3. In DS Designer, create a new ODBC datastore pointing to the DSN
-- 4. Import metadata and build data flows
--
-- >>> USER INPUT REQUIRED: If native connector is available in your SAP DS
-- version, use that instead. Check SAP DS version compatibility.

-- =============================================================================
-- 5. DBeaver (Requirement #10)
-- =============================================================================
-- DBeaver has native Snowflake support:
-- 1. New Connection -> Snowflake
-- 2. Host: <YOUR_ACCOUNT_LOCATOR>.<REGION>.snowflakecomputing.com
-- 3. Database: SNOWFLAKE_POC                    <<< CHANGE if different
-- 4. Warehouse: POC_WH                <<< CHANGE if different
-- 5. User / Password or SSO
-- 6. Test Connection -> Finish

-- =============================================================================
-- VALIDATION QUERY: Run this from any connected tool to verify
-- =============================================================================
SELECT
    CURRENT_ACCOUNT() AS account,
    CURRENT_USER() AS connected_user,
    CURRENT_ROLE() AS active_role,
    CURRENT_WAREHOUSE() AS warehouse,
    CURRENT_DATABASE() AS database_name,
    CURRENT_SCHEMA() AS schema_name,
    CURRENT_TIMESTAMP() AS server_time,
    'Connection successful' AS status;
