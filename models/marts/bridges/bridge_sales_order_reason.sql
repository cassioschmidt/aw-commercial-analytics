{{ config(materialized="table") }}

with
    orders as (select * from {{ ref("stg_adventure_works__sales_salesorderheader") }}),

    order_reasons as (
        select *
        from {{ ref("stg_adventure_works__sales_salesorderheadersalesreason") }}
    ),

    reason_counts as (
        select sales_order_id, count(*) as reasons_count
        from order_reasons
        group by sales_order_id
    ),

    recorded_reasons as (
        select
            order_reasons.sales_order_id,
            {{ dbt_utils.generate_surrogate_key(["order_reasons.sales_reason_id"]) }}
            as sales_reason_key,
            reason_counts.reasons_count,
            round(1.0 / reason_counts.reasons_count, 6) as equal_weight,
            row_number() over (
                partition by order_reasons.sales_order_id
                order by order_reasons.sales_reason_id
            )
            = 1 as is_first_reason
        from order_reasons
        inner join
            reason_counts
            on reason_counts.sales_order_id = order_reasons.sales_order_id
    ),

    weighted_reasons as (
        select
            sales_order_id,
            sales_reason_key,
            case
                when is_first_reason
                then 1 - equal_weight * (reasons_count - 1)
                else equal_weight
            end as reason_weight
        from recorded_reasons
    ),

    orders_without_reason as (
        select
            orders.sales_order_id,
            case
                when orders.is_online_order
                then {{ unknown_member_key() }}
                else {{ not_applicable_key() }}
            end as sales_reason_key,
            cast(1 as number(10, 6)) as reason_weight
        from orders
        left join reason_counts on reason_counts.sales_order_id = orders.sales_order_id
        where reason_counts.sales_order_id is null
    )

select *
from weighted_reasons
union all
select *
from orders_without_reason
