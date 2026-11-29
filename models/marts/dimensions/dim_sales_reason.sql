{{ config(materialized="table") }}

with
    reasons as (
        select * from {{ ref("stg_adventure_works__sales_salesreason"
    ) }}),
    sales_reason as (
        select
            {{
                dbt_utils.generate_surrogate_key(["sales_reason_id"])
            }} as sales_reason_key,
            sales_reason_id,
            regexp_replace(trim(sales_reason_name), ' +', ' ') as sales_reason_name,
            reason_type as sales_reason_type
        from reasons
    ),
    unknown_member as (
        select
            {{ unknown_member_key() }} as sales_reason_key,
            cast(null as integer) as sales_reason_id,
            'Unknown' as sales_reason_name,
            'Unknown' as sales_reason_type
    ),
    not_applicable_member as (
        select
            {{ not_applicable_key() }} as sales_reason_key,
            cast(null as integer) as sales_reason_id,
            'Not applicable' as sales_reason_name,
            'Not applicable' as sales_reason_type
    )

select *
from sales_reason
union all
select *
from unknown_member
union all
select *
from not_applicable_member
