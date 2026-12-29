with
    salespeople as (select * from {{ ref("stg_adventure_works__sales_salesperson") }}),
    history as (
        select * from {{ ref("stg_adventure_works__sales_salesterritoryhistory") }}
    ),
    recorded_versions as (
        select
            sales_person_id,
            territory_id,
            cast(start_date as date) as valid_from,
            cast(end_date as date) as source_end_date,
            coalesce(cast(end_date as date), cast('9999-12-31' as date)) as valid_to,
            'Recorded' as territory_status,
            row_number() over (partition by sales_person_id order by start_date desc)
            = 1 as is_last_recorded
        from history
    ),
    versions_after_end as (
        select
            sales_person_id,
            cast(null as integer) as territory_id,
            {{ dbt.dateadd("day", 1, "source_end_date") }} as valid_from,
            cast(null as date) as source_end_date,
            cast('9999-12-31' as date) as valid_to,
            'Not recorded' as territory_status
        from recorded_versions
        where is_last_recorded and source_end_date is not null
    ),
    versions_without_history as (
        select
            sales_person_id,
            cast(null as integer) as territory_id,
            cast('1900-01-01' as date) as valid_from,
            cast(null as date) as source_end_date,
            cast('9999-12-31' as date) as valid_to,
            'Not recorded' as territory_status
        from salespeople
        where
            not exists (
                select 1
                from history
                where history.sales_person_id = salespeople.sales_person_id
            )
    ),
    versions_before_first as (
        select
            sales_person_id,
            cast(null as integer) as territory_id,
            cast('1900-01-01' as date) as valid_from,
            cast(null as date) as source_end_date,
            {{ dbt.dateadd("day", -1, "min(valid_from)") }} as valid_to,
            'Not recorded' as territory_status
        from recorded_versions
        group by sales_person_id
    ),
    all_versions as (
        select
            sales_person_id,
            territory_id,
            valid_from,
            source_end_date,
            valid_to,
            territory_status
        from recorded_versions
        union all
        select *
        from versions_after_end
        union all
        select *
        from versions_without_history
        union all
        select *
        from versions_before_first
    )
select
    sales_person_id,
    territory_id,
    valid_from,
    source_end_date,
    valid_to,
    territory_status,
    row_number() over (partition by sales_person_id order by valid_from desc)
    = 1 as is_latest_version
from all_versions
