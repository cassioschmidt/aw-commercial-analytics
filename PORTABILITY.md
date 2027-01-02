# Portability
 
The assessment runs on Databricks Free Edition as a stand-in for Snowflake, the target
warehouse of AB. This project was built directly on Snowflake, so the table is inverted:
each Snowflake choice comes with its Databricks equivalent.
 
The Databricks column comes from the documentation. It was not run on Databricks.
 
## SQL to change
 
| Snowflake choice | Where | Databricks equivalent |
| --- | --- | --- |
| `to_char(full_date, 'YYYYMMDD')` | `dim_date` | `date_format(full_date, 'yyyyMMdd')` |
| `dayofweekiso(full_date)`, Monday is 1 | `dim_date` | `extract(dayofweek_iso from full_date)` |
| `dateadd('day', 1, ...)`, unit in quotes | `dim_date`, freshness filters in `sources.yml` | `dateadd(day, 1, ...)`, unit without quotes |
| `number(19, 4)` | Staging, intermediate and marts | `decimal(19, 4)` |
| `varchar(3)` in the seed column types | `seeds/_seeds.yml` | `string` |
| `cast(null as varchar)` | `assert_no_unmasked_sensitive_columns_in_marts` | `cast(null as string)` |
 
## SQL that works on both
 
| Choice | Note |
| --- | --- |
| `dbt.dateadd`, `dbt.datediff` | dbt writes the right syntax for each platform |
| `dbt_utils.generate_surrogate_key`, `dbt_utils.date_spine` | Supported on both |
| `monthname`, `dayname` | Three letters on both. On Databricks, `dayname` needs Runtime 16.1 or later |
| `datediff(day, start, end)` | Same syntax |
| `count_if`, `is distinct from`, the `::` cast | Same syntax |
 
## Platform
 
| Area | Snowflake choice | Databricks equivalent | Note |
| --- | --- | --- | --- |
| Compute | X-Small warehouse, auto-suspend after 60 seconds | Serverless SQL warehouse, 2X-Small, with auto stop | Smallest size on both. Free Edition allows one warehouse |
| Structure | Database, schema, table | Catalog, schema, table in Unity Catalog | `database: raw` in `sources.yml` becomes the catalog |
| Object names | Names without quotes are stored in uppercase | Names are stored in lowercase | Keep names without quotes, so the same SQL works on both |
| Table format | Snowflake native tables | Delta tables | No model sets a format, so each adapter uses its default |
| dbt adapter | `dbt-snowflake` | `dbt-databricks` | Set in the dbt connection |
| Sign-in | Service user with a key pair | Service principal with OAuth, or an access token | No secret is stored in the repository |
| Access | Roles and `grant select` on `ANALYTICS.MARTS`, including future tables | Groups and `grant select` on the schema, inherited by new tables | Sigma reads only the marts |
| Ingestion | Fivetran with a Snowflake destination | Fivetran with a Databricks destination | `_fivetran_synced` exists on both |
| Sigma write-back | Separate database | Separate catalog and schema | It holds no analytical data |
| Masking | Done in dbt, as labels | Same code | A Snowflake masking policy was discarded because it depends on the platform. The Databricks version is a column mask |
 