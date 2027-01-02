# AW Commercial Performance Pack: dbt project
 
Governed analytics layer for Adventure Works, feeding the Sigma
Commercial Performance Pack.
 
CSV files in Google Drive → Fivetran → Snowflake (`RAW`) → dbt (`ANALYTICS`) → Sigma
 
The fiscal year runs from July 1 to June 30. The reporting currency is USD.
 
## Setup
 
### 1. Snowflake
 
| Object | Purpose |
| --- | --- |
| Database `RAW`, schema `adventure_works` | Source tables exactly as Fivetran loads them |
| Database `ANALYTICS` | Everything dbt builds |
| Separate write-back database | Reserved for Sigma input tables, holds no analytical data |
| X-Small warehouses, auto-suspend after 60 seconds | Smallest size, enough for this volume of data |
| One role and one service user per tool | Fivetran writes only to `RAW`. Sigma reads only `ANALYTICS.MARTS` |
 
Service users sign in with key pairs. Private keys never enter this repository.
 
### 2. Fivetran
 
1. Create a Google Drive connection in Magic Folder mode, with one table per file.
2. Choose Snowflake native tables as the destination format.
3. Choose Fivetran naming. Source naming creates quoted lowercase names, which dbt
   does not find.
4. Load into the schema `adventure_works`.
 
### 3. dbt platform
 
1. Connect the project to this repository and to Snowflake, with a key pair.
2. In the development environment, set your own schema, for example `dbt_yourname`.
3. Run the project for the first time:
 
```bash
dbt deps
dbt source freshness
dbt build --exclude package:dbt_project_evaluator
```
 
| Environment | Target name | Where models are built |
| --- | --- | --- |
| Development | default | Your own schema |
| CI | `ci` | A temporary schema for each pull request |
| Production | `prod` | `STAGING`, `INTERMEDIATE` and `MARTS` |
 
The macro `generate_schema_name` makes this choice. Only the target `prod` writes to
the official schemas.
 
### Jobs
 
| Job | When | What it runs |
| --- | --- | --- |
| Production build | Every Monday, 09:00 UTC | Source freshness, then `dbt build`, then the docs |
| CI | Every pull request | `state:modified+`, compared with production |
 
### Source freshness
 
`loaded_at_field` is `_fivetran_synced`. The data is a one-off load, so the arrival
cadence below is an assumption.
 
| Cadence | Tables | Warn after | Error after |
| --- | --- | --- | --- |
| Monthly | Orders, order lines, order reasons, work orders, currency rates | 35 days | 45 days |
| Quarterly | Customers, products, people, salespeople, offers, histories | 95 days | 120 days |
| Yearly | Countries, currencies, categories, reasons, territories | 380 days | 400 days |
 
When the loads become recurrent, `dbt build --select source_status:fresher+` can
rebuild only what new data affects. It compares the current freshness result
(`sources.json`) with the one of the previous run, given in `--state`. Then it selects
the sources that received newer data and builds the models that depend on them. The
production job does not use it yet, because the source does not change.
 
## Git workflow
 
- `main` is protected: changes land only through pull requests.
- Branch naming: `feat/<topic>`, `fix/<topic>`, `docs/<topic>`, `chore/<topic>`.
- Commit messages follow Conventional Commits (`feat:`, `fix:`, `docs:`, `test:`,
  `chore:`).
- Merge strategy: squash merge. Branches are deleted after the merge.
- The `sqlfmt` check (GitHub Actions) must pass before a merge.
 
## Conventions
 
### Layers
 
| Layer | Folder | Materialization | Role |
| --- | --- | --- | --- |
| Staging | `models/staging` | View | One model per source table: names, types and no business rules |
| Intermediate | `models/intermediate` | View | Business rules used by more than one mart or too long for one |
| Marts | `models/marts` | Table | Star schemas, the only layer Sigma reads |
 
Staging and intermediate are views because only dbt reads them, and a view stores no
copy of the data. Marts are tables because the report reads them many times.
 
### Names
 
| Pattern | Meaning |
| --- | --- |
| `stg_adventure_works__<schema>_<table>` | Staging model of one source table |
| `int_<topic>` | Intermediate model |
| `dim_<entity>` | Dimension |
| `fct_<process>` | Fact |
| `bridge_<relationship>` | Many-to-many relationship |
| `<entity>_key` | Surrogate key, or a date as `YYYYMMDD` |
| `<entity>_id` | Key of the source system |
| `assert_<rule>` | Singular test |
 
### Facts and grain
 
| Model | One row per |
| --- | --- |
| `fct_sales_order_line` | Order line |
| `fct_sales_order` | Order |
| `fct_sales_quota` | Quota of a salesperson in a fiscal quarter |
| `fct_salesperson_quarter` | Salesperson and fiscal quarter |
| `fct_fx_rate` | Currency pair and day |
| `fct_work_order` | Manufacturing work order |
| `fct_purchase_order_line` | Purchase order line |
| `bridge_sales_order_reason` | Order and sales reason, with a weight |
 
### Modeling rules
 
- Every foreign key of a fact finds a row in its dimension. Missing values go to the
  `Unknown` member, and values that cannot exist go to `Not applicable`.
- `dim_product` and `dim_salesperson` keep history (type 2). Each order uses the
  version in force on the order date.
- Customer and salesperson full names do not reach the marts. People appear as labels,
  such as a customer code.
- Salesperson bonus and commission are in the marts and classified as compensation.
  Hiding them from users outside HR is a rule for the reporting tool.
- Columns in yml files describe the rule, not the volume of data.
 
### Variables
 
| Variable | Value | Use |
| --- | --- | --- |
| `fiscal_year_start_month` | 7 | First month of the fiscal year |
| `date_dim_start`, `date_dim_end` | 2010-07-01, 2016-06-30 | Period of `dim_date` |
 
## Model-cap budget (Developer plan, 3,000 models/month)
 
| Use | Models | Estimate per month |
| --- | --- | --- |
| Production job, weekly | 56 per run | About 240 |
| CI job | Only modified models and their children, 56 at most | Up to 560 for 10 pull requests |
| Development | Only the models being changed | The rest of the cap |
 
How the project stays under the cap:
 
- The production job is weekly, not daily.
- CI builds only what the pull request changes.
- In development, run `dbt build --select <model>+` instead of the whole project.
- `dbt_project_evaluator` creates dozens of models, so it stays out of the production
  job.
 
## Test coverage
 
Every test runs with severity `error` and stores its failures. The amount tests accept a
difference of up to 0.01 per order, which is rounding. Each `where` filter in a grain
test has its reason next to it in the yml file.
 
| Area | Business rule | Test |
| --- | --- | --- |
| Sources | Keys are unique, mandatory columns are filled and order status codes are valid | Generic tests in `sources.yml` |
| Grain | Each model has one row per declared grain | `unique`, `not_null`, `unique_combination_of_columns` |
| Grain | One quota, and one result, per salesperson and fiscal quarter | `assert_one_quota_per_salesperson_and_quarter`, `assert_one_row_per_salesperson_and_quarter` |
| Referential integrity | Every fact foreign key finds its dimension row | `relationships` on each key |
| Reconciliation | 2011 Gross Sales equals the audited $12,646,112.16 | `assert_gross_sales_2011_matches_audited` |
| Reconciliation | No order or order line is lost | `assert_order_fact_count_matches_source`, `assert_fact_line_count_matches_source` |
| Reconciliation | Net Sales and Total Due match each order header | `assert_fact_totals_tie_to_order_header` |
| Reconciliation | Tax and freight split across lines add up to the order | `assert_allocated_tax_and_freight_tie_to_order_header` |
| Reconciliation | The order fact matches the line fact | `assert_order_fact_ties_to_line_fact` |
| Reconciliation | Quotas and exchange rates match the source | `assert_quota_fact_ties_to_source`, `assert_fx_rate_fact_ties_to_source` |
| Reconciliation | Work orders and purchases match the source | `assert_work_order_fact_ties_to_source`, `assert_purchase_fact_ties_to_order_header` |
| Reconciliation | Quarterly results match the facts they come from | `assert_salesperson_quarter_ties_to_facts` |
| Business rules | Sales by reason add up to total Net Sales | `assert_bridge_weights_sum_to_one_per_order`, `assert_net_sales_by_sales_reason_adds_up_to_total` |
| Business rules | Amounts are not negative and dates follow a valid order | `non_negative`, `date_not_before` |
| Business rules | The fiscal calendar starts on July 1 | `assert_dim_date_fiscal_boundaries`, `assert_dim_fiscal_quarter_covers_every_day` |
| Business rules | No day is missing between the first and the last rate of a currency | `assert_fx_rates_have_no_missing_days` |
| Business rules | The On Promotion sales reason exists | `assert_on_promotion_reason_exists` |
| History | Versions have no gap or overlap, and one is open | `scd2_integrity` |
| History | Every salesperson has a version for any date | `assert_salesperson_versions_cover_all_dates` |
| Sensitive data | No personal or payment column reaches the marts unmasked | `assert_no_unmasked_sensitive_columns_in_marts` |
 
`non_negative`, `date_not_before` and `scd2_integrity` are custom generic tests. Their
arguments are documented in `tests/generic/_generic_tests.yml`.
 
## Documentation, exposure and selectors
 
- `models/docs/overview.md` is the home page of the dbt docs. It has the business rules
  and the data-quality log: each issue, the rows affected, the rule and the test.
- `models/exposures.yml` declares the Sigma workbook and the marts it uses.
- `selectors.yml` names the common selections:
 
```bash
dbt build --selector project_build    # everything except dbt_project_evaluator
dbt build --selector report_tables    # only what the Sigma workbook needs
dbt test --selector source_tests      # raw tables, before any transformation
dbt build --selector marts_only       # only the star schemas
```
 
## Semantic models and metrics
 
A semantic model says what each column means: the keys, the dates and the attributes
used as filters. A metric is the formula of a KPI, written once on top of it.
 
| Where | What it holds |
| --- | --- |
| `_dim_*__models.yml` in `models/marts/dimensions` | Keys and the attributes used as filters |
| `_fct_*__models.yml` in `models/marts/facts` | Keys, dates and simple metrics, such as Net Sales |
| `models/marts/metrics.yml` | Ratio, derived and cumulative metrics, such as Gross Margin % |
| `dim_date` | Time spine of the metrics, with the fiscal year and fiscal quarter |
 
```bash
dbt ls --resource-type metric    # lists the metrics
dbt sl validate                  # checks the definitions, also in Snowflake
```
 
The Developer plan validates metrics but does not query them, so the report repeats the
formulas. These KPIs exist only in the report:
 
| KPI | Why it is not a metric |
| --- | --- |
| Target Attainment % | The adjusted target is typed in the report and does not reach dbt |
| Fiscal Year to Date | Cumulative metrics do not accept a custom fiscal year |
| Top-10 Concentration % | Metrics do not rank customers |
| Cohort Retention % | The rule by fiscal quarter does not fit a metric type |
| Margin Change at Current Cost | No fact has the current cost of the product |
 
## Known gaps
 
- Inventory has no mart.
- The report reads a copy of the marts exported as CSV, not a live connection.
- Not built yet: snapshots, a microbatch model, model versions and groups.
- Some source and staging columns still have no description.
 
Choices that depend on Snowflake are listed in [PORTABILITY.md](PORTABILITY.md).
 
## Local formatting
 
```bash
pip install -r requirements-dev.txt
sqlfmt .            # format
sqlfmt --check .    # same check CI runs
```
 