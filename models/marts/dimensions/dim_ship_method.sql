{{ config(materialized="table") }}

with
    methods as (
        select * from {{ ref("stg_adventure_works__purchasing_shipmethod") }}
    ),
    ship_method as (
        select
            {{
                dbt_utils.generate_surrogate_key(["ship_method_id"])
            }} as ship_method_key,
            ship_method_id,
            ship_method_name,
            ship_base_amount,
            ship_rate_amount
        from methods
    ),
    unknown_member as (
        select
            {{ unknown_member_key() }} as ship_method_key,
            cast(null as integer) as ship_method_id,
            'Unknown' as ship_method_name,
            cast(null as number(19, 4)) as ship_base_amount,
            cast(null as number(19, 4)) as ship_rate_amount
    ),
    not_applicable_member as (
        select
            {{ not_applicable_key() }} as ship_method_key,
            cast(null as integer) as ship_method_id,
            'Not applicable' as ship_method_name,
            cast(null as number(19, 4)) as ship_base_amount,
            cast(null as number(19, 4)) as ship_rate_amount
    )

select *
from ship_method
union all
select *
from unknown_member
union all
select *
from not_applicable_member
