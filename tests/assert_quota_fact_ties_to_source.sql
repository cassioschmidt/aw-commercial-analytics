-- Every quota of the source must reach the quota fact, with the same row count and
-- the same total amount.
with
    source_quotas as (
        select count(*) as quota_count, sum(sales_quota_amount) as quota_amount
        from {{ ref("stg_adventure_works__sales_salespersonquotahistory") }}
    ),
    fact_quotas as (
        select count(*) as quota_count, sum(sales_quota_amount) as quota_amount
        from {{ ref("fct_sales_quota") }}
    )
select
    source_quotas.quota_count as source_count,
    fact_quotas.quota_count as fact_count,
    source_quotas.quota_amount as source_amount,
    fact_quotas.quota_amount as fact_amount
from source_quotas
cross join fact_quotas
where
    source_quotas.quota_count <> fact_quotas.quota_count
    or source_quotas.quota_amount is distinct from fact_quotas.quota_amount
