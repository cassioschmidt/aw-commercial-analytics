with
    orders as (select * from {{ ref("stg_adventure_works__sales_salesorderheader") }}),

    territories as (
        select * from {{ ref("stg_adventure_works__sales_salesterritory") }}
    ),

    local_currencies as (select * from {{ ref("country_currency") }}),

    rates as (select * from {{ ref("stg_adventure_works__sales_currencyrate") }}),

    order_context as (
        select
            orders.sales_order_id,
            cast(orders.order_date as date) as order_date,
            orders.currency_rate_id,
            local_currencies.currency_code as local_currency_code
        from orders
        inner join territories on territories.territory_id = orders.territory_id
        left join
            local_currencies
            on local_currencies.country_region_code = territories.country_region_code
    ),

    with_rates as (
        select
            order_context.sales_order_id,
            order_context.local_currency_code,
            own_rates.to_currency_code as order_currency_code,
            own_rates.average_rate as order_currency_rate,
            daily_rates.average_rate as daily_local_rate
        from order_context
        left join
            rates as own_rates
            on own_rates.currency_rate_id = order_context.currency_rate_id
        left join
            rates as daily_rates
            on daily_rates.to_currency_code = order_context.local_currency_code
            and cast(daily_rates.currency_rate_date as date) = order_context.order_date
    )

select
    sales_order_id,
    local_currency_code,
    case
        when local_currency_code = 'USD'
        then cast(1 as number(19, 4))
        else daily_local_rate
    end as local_currency_rate,
    case
        when local_currency_code = 'USD'
        then 'Not needed'
        when daily_local_rate is not null
        then 'Daily rate'
        else 'Missing'
    end as fx_rate_status,
    order_currency_code,
    order_currency_rate
from with_rates
