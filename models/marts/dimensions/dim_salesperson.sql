{{ config(materialized="table") }}

with
    versions as (select * from {{ ref("int_salesperson_versions") }}),

    salespeople as (select * from {{ ref("stg_adventure_works__sales_salesperson") }}),

    persons as (select * from {{ ref("stg_adventure_works__person_person") }}),

    territories as (select * from {{ ref("dim_sales_territory") }}),

    salesperson as (
        select
            {{
                dbt_utils.generate_surrogate_key(
                    ["versions.sales_person_id", "versions.valid_from"]
                )
            }} as salesperson_key,
            versions.sales_person_id,
            coalesce(
                persons.first_name
                || ' '
                || left(persons.last_name, 1)
                || '. ('
                || versions.sales_person_id
                || ')',
                'Salesperson ' || versions.sales_person_id
            ) as salesperson_label,
            coalesce(
                territories.territory_key, {{ unknown_member_key() }}
            ) as covered_territory_key,
            coalesce(territories.territory_name, 'Unknown') as territory_name,
            coalesce(territories.territory_group, 'Unknown') as territory_group,
            versions.territory_status,
            salespeople.bonus_amount,
            salespeople.commission_percent,
            versions.valid_from,
            versions.valid_to,
            versions.source_end_date,
            versions.is_latest_version
        from versions
        inner join salespeople on salespeople.sales_person_id = versions.sales_person_id
        left join persons on persons.person_id = versions.sales_person_id
        left join territories on territories.territory_id = versions.territory_id
    ),

    unknown_member as (
        select
            {{ unknown_member_key() }} as salesperson_key,
            cast(null as integer) as sales_person_id,
            'Unknown' as salesperson_label,
            {{ unknown_member_key() }} as covered_territory_key,
            'Unknown' as territory_name,
            'Unknown' as territory_group,
            'Unknown' as territory_status,
            cast(null as number(19, 4)) as bonus_amount,
            cast(null as number(10, 4)) as commission_percent,
            cast('1900-01-01' as date) as valid_from,
            cast('9999-12-31' as date) as valid_to,
            cast(null as date) as source_end_date,
            true as is_latest_version
    ),

    not_applicable_member as (
        select
            {{ not_applicable_key() }} as salesperson_key,
            cast(null as integer) as sales_person_id,
            'Not applicable' as salesperson_label,
            {{ not_applicable_key() }} as covered_territory_key,
            'Not applicable' as territory_name,
            'Not applicable' as territory_group,
            'Not applicable' as territory_status,
            cast(null as number(19, 4)) as bonus_amount,
            cast(null as number(10, 4)) as commission_percent,
            cast('1900-01-01' as date) as valid_from,
            cast('9999-12-31' as date) as valid_to,
            cast(null as date) as source_end_date,
            true as is_latest_version
    )

select *
from salesperson
union all
select *
from unknown_member
union all
select *
from not_applicable_member
