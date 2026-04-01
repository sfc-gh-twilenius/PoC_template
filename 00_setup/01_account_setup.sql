-- =============================================================================
-- SNOWFLAKE POC: Initial Account Setup
-- =============================================================================
-- TIME ESTIMATE: 15 minutes
-- ROLE REQUIRED: ACCOUNTADMIN
-- =============================================================================

-- >>> USER INPUT REQUIRED: Set your desired database and schema names
-- Replace these values with your preferred naming convention
SET poc_database = 'SNOWFLAKE_POC';        -- <<< CHANGE: Database name
SET poc_schema = 'POC_TESTS';              -- <<< CHANGE: Schema name
SET poc_warehouse = 'POC_WH';             -- <<< CHANGE: Warehouse name

USE ROLE ACCOUNTADMIN;

CREATE DATABASE IF NOT EXISTS IDENTIFIER($poc_database);
CREATE SCHEMA IF NOT EXISTS IDENTIFIER($poc_database || '.' || $poc_schema);

CREATE WAREHOUSE IF NOT EXISTS IDENTIFIER($poc_warehouse)
  WAREHOUSE_SIZE = 'MEDIUM'
  AUTO_SUSPEND = 60
  AUTO_RESUME = TRUE
  INITIALLY_SUSPENDED = TRUE
  COMMENT = 'Snowflake POC warehouse';

USE DATABASE IDENTIFIER($poc_database);
USE SCHEMA IDENTIFIER($poc_schema);
USE WAREHOUSE IDENTIFIER($poc_warehouse);

-- Create sample tables for testing governance, masking, and performance
CREATE OR REPLACE TABLE customers (
    customer_id NUMBER AUTOINCREMENT,
    first_name VARCHAR(100),
    last_name VARCHAR(100),
    email VARCHAR(255),
    phone VARCHAR(50),
    personal_id VARCHAR(20),
    date_of_birth DATE,
    country VARCHAR(50),
    business_unit VARCHAR(50),
    created_at TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

CREATE OR REPLACE TABLE transactions (
    txn_id NUMBER AUTOINCREMENT,
    customer_id NUMBER,
    txn_date TIMESTAMP_NTZ,
    amount DECIMAL(18,2),
    currency VARCHAR(3),
    txn_type VARCHAR(50),
    description VARCHAR(500),
    branch_code VARCHAR(10),
    business_unit VARCHAR(50)
);

INSERT INTO customers (first_name, last_name, email, phone, personal_id, date_of_birth, country, business_unit)
SELECT
    'FirstName_' || SEQ4(),
    'LastName_' || SEQ4(),
    'user' || SEQ4() || '@example.test',
    '+372-' || LPAD(SEQ4() % 10000000, 7, '0'),
    LPAD(SEQ4() % 100000000000, 11, '0'),
    DATEADD(day, -UNIFORM(7000, 25000, RANDOM()), CURRENT_DATE()),
    CASE UNIFORM(1, 3, RANDOM())
        WHEN 1 THEN 'Estonia'
        WHEN 2 THEN 'Latvia'
        WHEN 3 THEN 'Lithuania'
    END,
    CASE UNIFORM(1, 3, RANDOM())
        WHEN 1 THEN 'finance'
        WHEN 2 THEN 'engineering'
        WHEN 3 THEN 'sales'
    END
FROM TABLE(GENERATOR(ROWCOUNT => 10000));

INSERT INTO transactions (customer_id, txn_date, amount, currency, txn_type, description, branch_code, business_unit)
SELECT
    UNIFORM(1, 10000, RANDOM()),
    DATEADD(second, -UNIFORM(0, 31536000, RANDOM()), CURRENT_TIMESTAMP()),
    ROUND(UNIFORM(1, 100000, RANDOM()) / 100.0, 2),
    CASE UNIFORM(1, 3, RANDOM()) WHEN 1 THEN 'EUR' WHEN 2 THEN 'USD' WHEN 3 THEN 'GBP' END,
    CASE UNIFORM(1, 4, RANDOM()) WHEN 1 THEN 'TRANSFER' WHEN 2 THEN 'PAYMENT' WHEN 3 THEN 'WITHDRAWAL' WHEN 4 THEN 'DEPOSIT' END,
    'Transaction description ' || SEQ4(),
    'BR' || LPAD(UNIFORM(1, 50, RANDOM()), 3, '0'),
    CASE UNIFORM(1, 3, RANDOM()) WHEN 1 THEN 'finance' WHEN 2 THEN 'engineering' WHEN 3 THEN 'sales' END
FROM TABLE(GENERATOR(ROWCOUNT => 100000));

SELECT 'Setup complete. customers: ' || (SELECT COUNT(*) FROM customers) ||
       ', transactions: ' || (SELECT COUNT(*) FROM transactions) AS status;
