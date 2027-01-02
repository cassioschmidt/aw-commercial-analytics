{{ config(materialized="table") }}

with
    reasons as (select * from {{ ref("stg_adventure_works__production_scrapreason") }}),
    scrap_reason as (
        select
            {{ dbt_utils.generate_surrogate_key(["scrap_reason_id"]) }}
            as scrap_reason_key,
            scrap_reason_id,
            scrap_reason_name
        from reasons
    ),
    unknown_member as (
        select
            {{ unknown_member_key() }} as scrap_reason_key,
            cast(null as integer) as scrap_reason_id,
            'Unknown' as scrap_reason_name
    ),
    not_applicable_member as (
        select
            {{ not_applicable_key() }} as scrap_reason_key,
            cast(null as integer) as scrap_reason_id,
            'Not applicable' as scrap_reason_name
    )

select *
from scrap_reason
union all
select *
from unknown_member
union all
select *
from not_applicable_member
