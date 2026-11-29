{{ config(materialized="table") }}

with
    territories as (
        select * from {{ ref("stg_adventure_works__sales_salesterritory") }}
    ),

    countries as (select * from {{ ref("stg_adventure_works__person_countryregion") }}),

    keyed as (
        select
            {{ dbt_utils.generate_surrogate_key(["territory_id"]) }} as territory_key,
            territory_id,
            territory_name,
            country_region_code,
            territory_group
        from territories
    ),

    territory as (
        select
            keyed.territory_key,
            keyed.territory_id,
            keyed.territory_name,
            coalesce(keyed.country_region_code, 'Unknown') as country_region_code,
            coalesce(countries.country_region_name, 'Unknown') as country_region_name,
            coalesce(keyed.territory_group, 'Unknown') as territory_group
        from keyed
        left join countries on keyed.country_region_code = countries.country_region_code
    ),

    unknown_member as (
        select
            {{ unknown_member_key() }} as territory_key,
            cast(null as integer) as territory_id,
            'Unknown' as territory_name,
            'Unknown' as country_region_code,
            'Unknown' as country_region_name,
            'Unknown' as territory_group
    ),

    not_applicable_member as (
        select
            {{ not_applicable_key() }} as territory_key,
            cast(null as integer) as territory_id,
            'Not applicable' as territory_name,
            'Not applicable' as country_region_code,
            'Not applicable' as country_region_name,
            'Not applicable' as territory_group
    )

select *
from territory
union all
select *
from unknown_member
union all
select *
from not_applicable_member
