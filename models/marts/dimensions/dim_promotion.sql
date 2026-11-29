{{ config(materialized="table") }}

with
    offers as (
        select * from {{ ref("stg_adventure_works__sales_specialoffer") }}
    ),
    promotion as (
        select
            {{
                dbt_utils.generate_surrogate_key(["special_offer_id"])
            }} as promotion_key,
            special_offer_id,
            special_offer_description,
            special_offer_type,
            special_offer_category,
            discount_percent,
            minimum_quantity,
            maximum_quantity,
            cast(start_date as date) as start_date,
            cast(end_date as date) as end_date
        from offers
    ),
    unknown_member as (
        select
            {{ unknown_member_key() }} as promotion_key,
            cast(null as integer) as special_offer_id,
            'Unknown' as special_offer_description,
            'Unknown' as special_offer_type,
            'Unknown' as special_offer_category,
            cast(null as number(10, 4)) as discount_percent,
            cast(null as integer) as minimum_quantity,
            cast(null as integer) as maximum_quantity,
            cast(null as date) as start_date,
            cast(null as date) as end_date
    ),
    not_applicable_member as (
        select
            {{ not_applicable_key() }} as promotion_key,
            cast(null as integer) as special_offer_id,
            'Not applicable' as special_offer_description,
            'Not applicable' as special_offer_type,
            'Not applicable' as special_offer_category,
            cast(null as number(10, 4)) as discount_percent,
            cast(null as integer) as minimum_quantity,
            cast(null as integer) as maximum_quantity,
            cast(null as date) as start_date,
            cast(null as date) as end_date
    )

select *
from promotion
union all
select *
from unknown_member
union all
select *
from not_applicable_member
