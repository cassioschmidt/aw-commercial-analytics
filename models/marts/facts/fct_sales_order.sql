{{ config(materialized="table") }}

with
    orders as (select * from {{ ref("stg_adventure_works__sales_salesorderheader") }}),

    line_totals as (
        select sales_order_id, count(*) as line_count
        from {{ ref("int_sales_order_lines") }}
        group by sales_order_id
    ),

    fx as (select * from {{ ref("int_sales_order_fx") }}),

    addresses as (select * from {{ ref("stg_adventure_works__person_address") }}),

    cards as (select * from {{ ref("stg_adventure_works__sales_creditcard") }}),

    salespeople as (select * from {{ ref("dim_salesperson") }}),

    dates as (select * from {{ ref("dim_date") }}),

    order_context as (
        select
            orders.sales_order_id,
            cast(orders.order_date as date) as order_date,
            cast(orders.due_date as date) as due_date,
            cast(orders.ship_date as date) as ship_date,
            orders.customer_id,
            orders.sales_person_id,
            orders.territory_id,
            orders.ship_method_id,
            orders.is_online_order,
            orders.status as order_status_code,
            orders.subtotal_amount,
            orders.tax_amount,
            orders.freight_amount,
            orders.total_due_amount,
            addresses.state_province_id as ship_to_state_province_id,
            addresses.city as ship_to_city,
            addresses.postal_code as ship_to_postal_code,
            coalesce(cards.card_type, 'Unknown') as card_type
        from orders
        left join addresses on addresses.address_id = orders.ship_to_address_id
        left join cards on cards.credit_card_id = orders.credit_card_id
    ),

    joined as (
        select
            order_context.*,
            line_totals.line_count,
            salespeople.salesperson_key,
            fx.local_currency_code,
            fx.order_currency_code,
            order_dates.date_key as order_date_key,
            due_dates.date_key as due_date_key,
            ship_dates.date_key as ship_date_key
        from order_context
        left join
            line_totals on line_totals.sales_order_id = order_context.sales_order_id
        left join fx on fx.sales_order_id = order_context.sales_order_id
        left join
            salespeople
            on salespeople.sales_person_id = order_context.sales_person_id
            and order_context.order_date
            between salespeople.valid_from and salespeople.valid_to
        left join
            dates as order_dates on order_dates.full_date = order_context.order_date
        left join dates as due_dates on due_dates.full_date = order_context.due_date
        left join dates as ship_dates on ship_dates.full_date = order_context.ship_date
    )

select
    sales_order_id,
    coalesce(order_date_key, -1) as order_date_key,
    coalesce(due_date_key, -1) as due_date_key,
    coalesce(ship_date_key, -1) as ship_date_key,
    {{ dbt_utils.generate_surrogate_key(["customer_id"]) }} as customer_key,
    case
        when sales_person_id is null
        then {{ not_applicable_key() }}
        else coalesce(salesperson_key, {{ unknown_member_key() }})
    end as salesperson_key,
    {{ dbt_utils.generate_surrogate_key(["territory_id"]) }} as territory_key,
    {{
        dbt_utils.generate_surrogate_key(
            ["ship_to_state_province_id", "ship_to_city", "ship_to_postal_code"]
        )
    }} as ship_to_geography_key,
    {{ dbt_utils.generate_surrogate_key(["ship_method_id"]) }} as ship_method_key,
    {{
        dbt_utils.generate_surrogate_key(
            ["is_online_order", "order_status_code", "card_type"]
        )
    }} as order_profile_key,
    case
        when local_currency_code is null
        then {{ unknown_member_key() }}
        else {{ dbt_utils.generate_surrogate_key(["local_currency_code"]) }}
    end as local_currency_key,
    case
        when order_currency_code is null
        then {{ not_applicable_key() }}
        else {{ dbt_utils.generate_surrogate_key(["order_currency_code"]) }}
    end as order_currency_key,
    1 as order_count,
    line_count,
    subtotal_amount,
    tax_amount,
    freight_amount,
    total_due_amount,
    datediff(day, order_date, ship_date) as days_to_ship,
    datediff(day, order_date, due_date) as days_to_due,
    datediff(day, ship_date, due_date) as days_ship_before_due,
    case
        when ship_date is null then null else ship_date <= due_date
    end as is_shipped_on_time
from joined
