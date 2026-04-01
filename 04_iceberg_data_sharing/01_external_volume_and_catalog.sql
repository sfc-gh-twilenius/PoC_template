-- =============================================================================
-- SNOWFLAKE POC: Iceberg Tables - External Volume & Catalog Integration
-- =============================================================================
-- TIME ESTIMATE: ~30 minutes
-- ROLE REQUIRED: ACCOUNTADMIN
-- EDITION REQUIRED: Business Critical (for private connectivity)
-- MAPS TO: Requirements #1, #11 (Iceberg read/write, full feature set)
-- DOC: https://docs.snowflake.com/en/user-guide/tables-iceberg
-- DOC: https://docs.snowflake.com/en/user-guide/tables-iceberg-configure-catalog-integration-rest-private
-- =============================================================================

USE ROLE ACCOUNTADMIN;

-- =============================================================================
-- PART A: External Volume (storage access)
-- =============================================================================

-- >>> USER INPUT REQUIRED: Replace ALL placeholder values below

-- Option 1: AWS S3
CREATE OR REPLACE EXTERNAL VOLUME poc_iceberg_vol
  STORAGE_LOCATIONS = (
    (
      NAME = 'poc-s3'
      STORAGE_PROVIDER = 'S3'
      STORAGE_BASE_URL = 's3://<YOUR_BUCKET>/<PREFIX>/'  -- <<< CHANGE: S3 bucket path
      STORAGE_AWS_ROLE_ARN = 'arn:aws:iam::<ACCOUNT_ID>:role/<ROLE_NAME>'  -- <<< CHANGE: IAM role ARN
    )
  )
  ALLOW_WRITES = TRUE;

-- After creating, retrieve the IAM trust policy details:
DESC EXTERNAL VOLUME poc_iceberg_vol;
-- >>> USER INPUT REQUIRED: Use STORAGE_AWS_IAM_USER_ARN and STORAGE_AWS_EXTERNAL_ID
-- from the output to update the trust policy on your IAM role in AWS.
-- Required IAM permissions:
--   s3:GetObject, s3:GetObjectVersion, s3:ListBucket, s3:GetBucketLocation
--   s3:PutObject, s3:DeleteObject (because ALLOW_WRITES = TRUE)

-- =============================================================================
-- PART B: Provision PrivateLink Endpoint for Glue REST Catalog
-- =============================================================================
-- Snowflake connects to AWS Glue Iceberg REST API via private connectivity.
-- This requires Business Critical edition.
-- DOC: https://docs.snowflake.com/en/user-guide/tables-iceberg-configure-catalog-integration-rest-private

-- Step 1: Provision the PrivateLink endpoint for the Glue VPC endpoint
-- >>> USER INPUT REQUIRED: Replace the VPC endpoint service ID and host
-- For AWS Glue, the VPC endpoint service is the Glue service endpoint in your region.
-- See: https://docs.aws.amazon.com/glue/latest/dg/vpc-endpoint.html

SELECT SYSTEM$PROVISION_PRIVATELINK_ENDPOINT(
  'com.amazonaws.eu-central-1.glue',                  -- <<< CHANGE: Glue VPC endpoint service name for your region
  'glue.eu-central-1.amazonaws.com'                    -- <<< CHANGE: Glue service hostname for your region
);

-- Step 2: Verify the endpoint status (wait until status = 'available')
SELECT SYSTEM$GET_PRIVATELINK_ENDPOINTS_INFO();

-- Step 3: Monitor PrivateLink endpoints (optional)
-- SELECT * FROM SNOWFLAKE.ACCOUNT_USAGE.OUTBOUND_PRIVATELINK_ENDPOINTS;

-- =============================================================================
-- PART C: Catalog Integration for Glue REST with Private Connectivity
-- =============================================================================
-- Uses CATALOG_SOURCE = ICEBERG_REST with CATALOG_API_TYPE = AWS_PRIVATE_GLUE
-- and SigV4 authentication for AWS Glue Iceberg REST API.
-- DOC: https://docs.snowflake.com/en/sql-reference/sql/create-catalog-integration-rest

-- >>> USER INPUT REQUIRED: Replace ALL placeholder values below

CREATE OR REPLACE CATALOG INTEGRATION poc_glue_catalog
  CATALOG_SOURCE = ICEBERG_REST
  TABLE_FORMAT = ICEBERG
  CATALOG_NAMESPACE = '<GLUE_DATABASE_NAME>'                             -- <<< CHANGE: Glue database (namespace)
  REST_CONFIG = (
    CATALOG_URI = 'https://glue.eu-central-1.amazonaws.com/iceberg'      -- <<< CHANGE: Glue REST endpoint for your region
    CATALOG_API_TYPE = AWS_PRIVATE_GLUE                                  -- Private connectivity to Glue
    CATALOG_NAME = '<AWS_ACCOUNT_ID>'                                    -- <<< CHANGE: 12-digit AWS account ID
  )
  REST_AUTHENTICATION = (
    TYPE = SIGV4
    SIGV4_IAM_ROLE = 'arn:aws:iam::<ACCOUNT_ID>:role/<GLUE_ROLE_NAME>'  -- <<< CHANGE: IAM role with Glue access
    SIGV4_SIGNING_REGION = 'eu-central-1'                                -- <<< CHANGE: AWS region
  )
  ENABLED = TRUE;

-- After creating, retrieve the IAM details for the trust policy:
DESC CATALOG INTEGRATION poc_glue_catalog;
-- >>> USER INPUT REQUIRED: Use the IAM_USER_ARN and EXTERNAL_ID from the output
-- to update the trust policy on the Glue IAM role in AWS.
--
-- Required IAM permissions on the Glue role:
--   glue:GetDatabase, glue:GetDatabases
--   glue:GetTable, glue:GetTables
--   glue:GetPartitions
--   glue:GetTableVersion, glue:GetTableVersions
--   glue:UpdateTable, glue:CreateTable, glue:DeleteTable    (for write support)
--   glue:CreateDatabase, glue:DeleteDatabase                (for schema creation)
--
-- Trust policy template:
-- {
--   "Version": "2012-10-17",
--   "Statement": [
--     {
--       "Effect": "Allow",
--       "Principal": {
--         "AWS": "<IAM_USER_ARN from DESC output>"
--       },
--       "Action": "sts:AssumeRole",
--       "Condition": {
--         "StringEquals": {
--           "sts:ExternalId": "<EXTERNAL_ID from DESC output>"
--         }
--       }
--     }
--   ]
-- }

-- Step 4: Verify the catalog integration (checks connectivity + credentials)
SELECT SYSTEM$VERIFY_CATALOG_INTEGRATION('poc_glue_catalog');

-- =============================================================================
-- PART D: Catalog Integration for Delta Lake files (from Delta docs)
-- =============================================================================

CREATE OR REPLACE CATALOG INTEGRATION poc_delta_catalog
  CATALOG_SOURCE = OBJECT_STORE
  TABLE_FORMAT = DELTA
  ENABLED = TRUE;

-- =============================================================================
-- PART E: Catalog Integration for Snowflake-managed Iceberg
-- =============================================================================
-- No catalog integration needed; Snowflake manages it internally.
-- Just use CATALOG = 'SNOWFLAKE' when creating the table.

-- =============================================================================
-- Verify
-- =============================================================================
SHOW EXTERNAL VOLUMES;
SHOW CATALOG INTEGRATIONS;
