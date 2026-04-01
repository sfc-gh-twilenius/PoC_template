-- =============================================================================
-- SNOWFLAKE POC: Data Access Audit Logs
-- =============================================================================
-- TIME ESTIMATE: ~15 minutes
-- ROLE REQUIRED: ACCOUNTADMIN
-- MAPS TO: Requirement #14 (who, how and when accessed data)
-- =============================================================================

USE ROLE ACCOUNTADMIN;

-- >>> USER INPUT REQUIRED: Update database name if different
SET poc_database = 'SNOWFLAKE_POC';          -- <<< CHANGE if different

-- Query 1: Who accessed which tables and when (last 7 days)
SELECT
    qh.user_name,
    qh.role_name,
    ah.query_id,
    ah.direct_objects_accessed,
    qh.start_time,
    qh.end_time,
    qh.execution_status,
    qh.warehouse_name
FROM SNOWFLAKE.ACCOUNT_USAGE.ACCESS_HISTORY ah
JOIN SNOWFLAKE.ACCOUNT_USAGE.QUERY_HISTORY qh
  ON ah.query_id = qh.query_id
WHERE qh.start_time >= DATEADD(day, -7, CURRENT_TIMESTAMP())
  AND ARRAY_SIZE(ah.direct_objects_accessed) > 0
ORDER BY qh.start_time DESC
LIMIT 50;

-- Query 2: Column-level access tracking
SELECT
    qh.user_name,
    qh.role_name,
    obj.value:"objectName"::STRING AS object_name,
    col.value:"columnName"::STRING AS column_name,
    qh.start_time
FROM SNOWFLAKE.ACCOUNT_USAGE.ACCESS_HISTORY ah
JOIN SNOWFLAKE.ACCOUNT_USAGE.QUERY_HISTORY qh
  ON ah.query_id = qh.query_id,
LATERAL FLATTEN(input => ah.direct_objects_accessed) obj,
LATERAL FLATTEN(input => obj.value:"columns") col
WHERE qh.start_time >= DATEADD(day, -7, CURRENT_TIMESTAMP())
  AND obj.value:"objectName"::STRING ILIKE '%CUSTOMERS%'
ORDER BY qh.start_time DESC
LIMIT 50;

-- Query 3: Login history (who connected, from where)
SELECT
    user_name,
    client_ip,
    reported_client_type,
    first_authentication_factor,
    is_success,
    error_message,
    event_timestamp
FROM SNOWFLAKE.ACCOUNT_USAGE.LOGIN_HISTORY
WHERE event_timestamp >= DATEADD(day, -7, CURRENT_TIMESTAMP())
ORDER BY event_timestamp DESC
LIMIT 50;

-- Query 4: Summary of data access by user and object
SELECT
    qh.user_name,
    obj.value:"objectName"::STRING AS object_accessed,
    COUNT(*) AS access_count,
    MIN(qh.start_time) AS first_access,
    MAX(qh.start_time) AS last_access
FROM SNOWFLAKE.ACCOUNT_USAGE.ACCESS_HISTORY ah
JOIN SNOWFLAKE.ACCOUNT_USAGE.QUERY_HISTORY qh
  ON ah.query_id = qh.query_id,
LATERAL FLATTEN(input => ah.direct_objects_accessed) obj
WHERE qh.start_time >= DATEADD(day, -30, CURRENT_TIMESTAMP())
GROUP BY qh.user_name, obj.value:"objectName"::STRING
ORDER BY access_count DESC
LIMIT 100;
