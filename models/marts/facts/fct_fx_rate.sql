{{ config(materialized="table") }}

with

    rates as (select * from {{ ref("stg_adventure_works__sales_currencyrate") }}),

    dates as (select * from {{ ref("dim_date") }}),

    currencies as (select * from {{ ref("dim_currency") }}),

    joined as (
        select
            dates.date_key,
            from_currencies.currency_key as from_currency_key,
            to_currencies.currency_key as to_currency_key,
            rates.average_rate,
            rates.end_of_day_rate
        from rates
        left join dates on dates.full_date = cast(rates.currency_rate_date as date)
        left join
            currencies as from_currencies
            on from_currencies.currency_code = rates.from_currency_code
        left join
            currencies as to_currencies
            on to_currencies.currency_code = rates.to_currency_code
    )

select
    coalesce(date_key, -1) as rate_date_key,
    coalesce(from_currency_key, {{ unknown_member_key() }}) as from_currency_key,
    coalesce(to_currency_key, {{ unknown_member_key() }}) as to_currency_key,
    average_rate,
    end_of_day_rate
from joined
