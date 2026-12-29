{{ config(materialized="table") }}

with

    quotas as (
        select * from {{ ref("stg_adventure_works__sales_salespersonquotahistory") }}
    ),

    salespeople as (select * from {{ ref("dim_salesperson") }}),

    dates as (select * from {{ ref("dim_date") }}),

    quota_context as (
        select
            sales_person_id, cast(quota_date as date) as quota_date, sales_quota_amount
        from quotas
    ),

    joined as (
        select
            quota_context.quota_date,
            quota_context.sales_quota_amount,
            salespeople.salesperson_key,
            dates.fiscal_quarter_key
        from quota_context
        left join
            salespeople
            on salespeople.sales_person_id = quota_context.sales_person_id
            and quota_context.quota_date
            between salespeople.valid_from and salespeople.valid_to
        left join dates on dates.full_date = quota_context.quota_date
    )

select
    coalesce(fiscal_quarter_key, -1) as fiscal_quarter_key,
    coalesce(salesperson_key, {{ unknown_member_key() }}) as salesperson_key,
    quota_date,
    sales_quota_amount
from joined
