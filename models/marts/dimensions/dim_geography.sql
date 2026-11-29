{{ config(materialized="table") }}

with
    addresses as (select * from {{ ref("stg_adventure_works__person_address") }}),
    state_provinces as (
        select * from {{ ref("stg_adventure_works__person_stateprovince") }}
    ),
    countries as (select * from {{ ref("stg_adventure_works__person_countryregion") }}),
    locations as (select distinct state_province_id, city, postal_code from addresses),
    geography as (
        select
            {{
                dbt_utils.generate_surrogate_key(
                    [
                        "locations.state_province_id",
                        "locations.city",
                        "locations.postal_code",
                    ]
                )
            }} as geography_key,
            locations.state_province_id,
            coalesce(countries.country_region_code, 'Unknown') as country_region_code,
            coalesce(countries.country_region_name, 'Unknown') as country_region_name,
            coalesce(
                state_provinces.state_province_code, 'Unknown'
            ) as state_province_code,
            coalesce(
                state_provinces.state_province_name, 'Unknown'
            ) as state_province_name,
            locations.city,
            locations.postal_code
        from locations
        left join
            state_provinces
            on locations.state_province_id = state_provinces.state_province_id
        left join
            countries
            on state_provinces.country_region_code = countries.country_region_code
    ),
    unknown_member as (
        select
            {{ unknown_member_key() }} as geography_key,
            cast(null as integer) as state_province_id,
            'Unknown' as country_region_code,
            'Unknown' as country_region_name,
            'Unknown' as state_province_code,
            'Unknown' as state_province_name,
            'Unknown' as city,
            'Unknown' as postal_code
    ),
    not_applicable_member as (
        select
            {{ not_applicable_key() }} as geography_key,
            cast(null as integer) as state_province_id,
            'Not applicable' as country_region_code,
            'Not applicable' as country_region_name,
            'Not applicable' as state_province_code,
            'Not applicable' as state_province_name,
            'Not applicable' as city,
            'Not applicable' as postal_code
    )

select *
from geography
union all
select *
from unknown_member
union all
select *
from not_applicable_member
