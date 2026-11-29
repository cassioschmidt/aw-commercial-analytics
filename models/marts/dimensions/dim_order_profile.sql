{{ config(materialized="table") }}

with
    orders as (select * from {{ ref("stg_adventure_works__sales_salesorderheader") }}),
    cards as (select * from {{ ref("stg_adventure_works__sales_creditcard") }}),
    combinations as (
        select distinct
            orders.is_online_order,
            orders.status as order_status_code,
            coalesce(cards.card_type, 'Unknown') as card_type
        from orders
        left join cards on orders.credit_card_id = cards.credit_card_id
    ),
    order_profile as (
        select
            {{
                dbt_utils.generate_surrogate_key(
                    ["is_online_order", "order_status_code", "card_type"]
                )
            }} as order_profile_key,
            case
                when is_online_order then 'Online' else 'Reseller'
            end as sales_channel,
            order_status_code,
            card_type
        from combinations
    ),
    unknown_member as (
        select
            {{ unknown_member_key() }} as order_profile_key,
            'Unknown' as sales_channel,
            cast(null as integer) as order_status_code,
            'Unknown' as card_type
    ),
    not_applicable_member as (
        select
            {{ not_applicable_key() }} as order_profile_key,
            'Not applicable' as sales_channel,
            cast(null as integer) as order_status_code,
            'Not applicable' as card_type
    )

select *
from order_profile
union all
select *
from unknown_member
union all
select *
from not_applicable_member
