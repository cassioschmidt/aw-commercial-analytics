{{ config(materialized="table") }}

with

    days as (
        select date_key, full_date, fiscal_year, fiscal_quarter, fiscal_quarter_label
        from {{ ref("dim_date") }}
        where full_date is not null
    ),

    quarters as (
        select
            min(date_key) as fiscal_quarter_key,
            fiscal_year,
            fiscal_quarter,
            'FY' || fiscal_year as fiscal_year_label,
            fiscal_quarter_label,
            min(full_date) as quarter_start_date,
            max(full_date) as quarter_end_date,
            count(*) as days_in_quarter
        from days
        group by fiscal_year, fiscal_quarter, fiscal_quarter_label
    ),

    unknown_member as (
        select
            -1 as fiscal_quarter_key,
            cast(null as integer) as fiscal_year,
            cast(null as integer) as fiscal_quarter,
            'Unknown' as fiscal_year_label,
            'Unknown' as fiscal_quarter_label,
            cast(null as date) as quarter_start_date,
            cast(null as date) as quarter_end_date,
            cast(null as integer) as days_in_quarter
    )

select *
from quarters
union all
select *
from unknown_member
