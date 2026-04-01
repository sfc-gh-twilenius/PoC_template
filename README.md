# Snowflake POC - Evaluation

Structured test scripts for the Snowflake POC evaluation.

## Project Structure

Run the scripts **in order**. Each file header shows the estimated time, required role, and which POC requirement it maps to.

```
poc_template/
├── README.md                              ← You are here
├── 00_setup/
│   ├── 01_account_setup.sql               ← Database, warehouse, sample data
│   └── 02_roles_and_users.sql             ← RBAC roles simulating AD groups
├── 01_governance_security/
│   ├── 01_tag_based_masking.sql           ← PII masking via tags (Req #16)
│   ├── 02_row_access_policy.sql           ← Row-level security (Req #6)
│   ├── 03_access_audit.sql                ← Data access logs (Req #14)
│   └── 04_resource_monitors.sql           ← Resource limits per team (Req #15)
├── 02_business_continuity/
│   └── 01_failover_dr.sql                 ← Cross-region DR & PrivateLink (Req #18, Criterion #2)
├── 03_cost_management/
│   └── 01_cost_monitoring.sql             ← FinOps, metering, budgets (Req #17, Criterion #3)
├── 04_iceberg_data_sharing/
│   ├── 01_external_volume_and_catalog.sql ← Storage, PrivateLink, Glue REST catalog (Req #1)
│   ├── 02_create_iceberg_tables.sql       ← Catalog-linked DB + managed Iceberg (Req #1, #11)
│   └── 03_data_sharing.sql               ← Cross-account sharing (Criterion #4)
├── 05_performance_concurrency/
│   └── 01_performance_tests.sql           ← Benchmarks, scaling, isolation (Req #12, Criterion #5)
├── 06_connectivity/
│   └── 01_connectivity_guide.sql          ← ODBC/JDBC, Power BI, SAP, DBeaver (Req #7-10)
└── 07_user_experience/
    └── 01_self_service.sql                ← SQL features, Snowflake Intelligence (Criterion #6)
```

## Where User Input Is Required

Every script marks places where you **must** provide values with:

```sql
-- >>> USER INPUT REQUIRED: description
-- <<< CHANGE: what to replace
```

### Summary of required inputs

| File | What you need |
|------|---------------|
| `00_setup/01_account_setup.sql` | Database name, schema name, warehouse name |
| `00_setup/02_roles_and_users.sql` | Role names matching AD groups, test user credentials |
| `01_governance_security/01_tag_based_masking.sql` | Database/schema names |
| `01_governance_security/02_row_access_policy.sql` | Role-to-business-unit mapping |
| `01_governance_security/04_resource_monitors.sql` | Credit quotas, query timeout limits |
| `02_business_continuity/01_failover_dr.sql` | **2nd Snowflake account** in different region, VPC details for PrivateLink |
| `03_cost_management/01_cost_monitoring.sql` | Budget spending limits (optional) |
| `04_iceberg_data_sharing/01_external_volume_and_catalog.sql` | **S3 bucket path**, **IAM role ARN**, **Glue VPC endpoint**, **AWS account ID**, **SigV4 IAM role** |
| `04_iceberg_data_sharing/02_create_iceberg_tables.sql` | Glue namespace/table names (lowercase + double quotes), Delta table paths |
| `04_iceberg_data_sharing/03_data_sharing.sql` | Secondary account locator |
| `05_performance_concurrency/01_performance_tests.sql` | Warehouse sizing preferences, cluster counts |
| `06_connectivity/01_connectivity_guide.sql` | Connection parameters for each tool |

## Execution Order

1. **`00_setup/`** - Run first. Creates database, tables, roles, sample data.
2. **`01_governance_security/`** - Depends on setup. Tests masking, RLS, audit.
3. **`04_iceberg_data_sharing/01_*`** - Create external volume, provision PrivateLink, create Glue REST catalog integration.
4. **`04_iceberg_data_sharing/02_*`** - Create catalog-linked database (Glue) + Snowflake-managed Iceberg tables.
5. **Remaining folders** - Can be run in any order after setup and Iceberg config.

## POC Requirements Mapping

| # | Requirement | Test File(s) |
|---|-------------|--------------|
| 1 | Read/write Iceberg tables via Glue/Polaris | `04_*/01_*`, `04_*/02_*` |
| 2 | Teams connect to catalog, create tables | `04_*/01_*`, `04_*/02_*` |
| 3 | User/group management, AD mapping | `00_setup/02_*`, `01_*/01_*` |
| 6 | Schema/object/granular access | `01_*/02_*` |
| 7 | SAP Business Objects | `06_*/01_*` |
| 8 | Power BI live query | `06_*/01_*` |
| 9 | SAP Data Services ODBC | `06_*/01_*` |
| 10 | ODBC/JDBC DBeaver | `06_*/01_*` |
| 11 | Iceberg full feature set | `04_*/02_*` |
| 12 | Performance insights | `05_*/01_*` |
| 14 | Data access logs | `01_*/03_*` |
| 15 | Resource limits per user/group | `01_*/04_*` |
| 16 | PII/sensitive data masking | `01_*/01_*` |
| 17 | Cost estimation | `03_*/01_*` |
| 18 | Secure channel (PrivateLink) | `02_*/01_*` |
