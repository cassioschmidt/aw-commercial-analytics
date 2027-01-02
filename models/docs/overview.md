{% docs __overview__ %}

# AW Commercial Performance Pack

Governed analytics layer for Adventure Works. It feeds the Sigma workbook of the same
name.

CSV files in Google Drive → Fivetran → Snowflake (`RAW`) → dbt (`ANALYTICS`) → Sigma

## How to navigate

| Look for | Where |
| --- | --- |
| Raw tables, freshness and source tests | Sources, `adventure_works` |
| One model per source table, names and types only | `models/staging` |
| Shared rules: cost versions, tax and freight split, exchange rates | `models/intermediate` |
| Star schemas, the only layer the report reads | `models/marts` |
| The report and every model it uses | Exposures |

Names: `stg_` for staging, `int_` for intermediate, `dim_`, `fct_` and `bridge_` for the
marts. A column that ends in `_key` is a surrogate key. One that ends in `_id` comes from
the source.

Refresh: the production job runs every Monday at 09:00 UTC. It checks the freshness of
the sources, builds and tests the project, and publishes these docs.

## Business rules

| Rule | Definition | Test that protects it |
| --- | --- | --- |
| Fiscal year | July 1 to June 30, named by the year it ends | `assert_dim_date_fiscal_boundaries` |
| Gross Sales | Quantity times unit price, before discounts | `assert_gross_sales_2011_matches_audited` |
| Net Sales | Gross Sales minus the discount of the line | `assert_fact_totals_tie_to_order_header` |
| Tax and freight by line | The order amount, split by the share of each line in Net Sales | `assert_allocated_tax_and_freight_tie_to_order_header` |
| Gross Margin | Net Sales minus the standard cost in force on the order date | `scd2_integrity` on `dim_product` |
| Sales reason | One order is split between its reasons, and the weights add up to 1 | `assert_bridge_weights_sum_to_one_per_order` |
| Quota | Belongs to the fiscal quarter that holds its date | `assert_one_quota_per_salesperson_and_quarter` |
| Local currency | One currency per country and the average rate of the order date. A missing rate is never invented | `expression_is_true` on `fct_sales_order_line` |
| Missing and not applicable values | They point to the members Unknown and Not applicable | `relationships` on every key |
| Late work order | It ended after its due date | `expression_is_true` on `fct_work_order` |
| Weak credit | Credit rating 5, the only one below average | `accepted_values` on `dim_vendor` |
| Personal data | Full names and card numbers never reach the marts | `assert_no_unmasked_sensitive_columns_in_marts` |

## Data-quality log

Volumes measured on the data loaded for this assessment.

| Issue found | Rows affected | Rule applied | Test |
| --- | --- | --- | --- |
| Money and rates arrived as FLOAT, which is not exact | 39 columns in 20 tables | Staging converts them to exact decimals | Reconciliation tests, 0.01 tolerance |
| Cost history ends before some orders | 64 order lines, 24 products | Use the last known cost. `source_end_date` marks these versions | `scd2_integrity` |
| Products without cost history | 211 of 504 products | One version with the cost of the product table, valid since 1900 | `scd2_integrity` |
| Orders after or without a territory record of the salesperson | 134 orders, 4 salespeople | A version marked Not recorded. The salesperson is kept | `assert_salesperson_versions_cover_all_dates` |
| Current territory differs from the last one in the history | 5 salespeople | The history decides, because it has dates | None, measured by query |
| No exchange rate after May 31, 2014 | 584 orders, $30,332.61 | Local amount stays empty and the status is Missing | `expression_is_true` on `fct_sales_order_line` |
| Order currency differs from the currency of the country | 178 orders | Country currency for analysis. The order currency is kept apart | `relationships` on both keys |
| Online orders without a sales reason | 4,647 orders | Reason Unknown with weight 1 | `assert_bridge_weights_sum_to_one_per_order` |
| Reseller orders never have a sales reason | 3,806 orders | Reason Not applicable with weight 1 | `assert_net_sales_by_sales_reason_adds_up_to_total` |
| Orders without a credit card | 1,131 orders | Card type Unknown | `relationships` on `order_profile_key` |
| Line has an offer but no discount | 2,151 order lines | Use the discount of the line, never the one of the offer | `assert_fact_totals_tie_to_order_header` |
| Tax and freight rates above the usual 8% and 2.5% | 12% of the orders | Split the real amount of each order, not a fixed rate | `assert_allocated_tax_and_freight_tie_to_order_header` |
| Yearly totals of the territory table do not match the orders | 10 territories | Left out. All amounts come from the facts | None, columns not used |
| Sales without a quota | 16 salesperson quarters, $3,416,763.86 | Attainment stays empty, not zero | `assert_salesperson_quarter_ties_to_facts` |
| Every order ships in 7 or 8 days | 31,465 orders | On-time shipment is always 100%, and the report warns about it | `date_not_before` |
| Incomplete months | May 2011, June 2011 and June 2014 | The report does not compare them | None, rule of the report |
| Work orders older than the first cost of the product | 7,307 work orders | Use the first version, because the fact needs the product and not its cost | `assert_work_order_fact_ties_to_source` |
| Purchases older than the first cost of the product | 188 purchase lines | Same rule | `assert_purchase_fact_ties_to_order_header` |
| Status codes without a description | Sales and purchase orders | Codes stay as in the source | `accepted_values` in the sources |

{% enddocs %}
