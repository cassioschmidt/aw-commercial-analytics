{{ config(materialized="table") }}

with
    lines as (select * from {{ ref("int_sales_order_lines") }}),

    orders as (select * from {{ ref("stg_adventure_works__sales_salesorderheader") }}),

    fx as (select * from {{ ref("int_sales_order_fx") }}),

    addresses as (select * from {{ ref("stg_adventure_works__person_address") }}),

    cards as (select * from {{ ref("stg_adventure_works__sales_creditcard") }}),

    products as (select * from {{ ref("dim_product") }}),

    salespeople as (select * from {{ ref("dim_salesperson") }}),

    dates as (select * from {{ ref("dim_date") }}),

    order_lines as (
        select
            lines.*,
            cast(orders.order_date as date) as order_date,
            cast(orders.due_date as date) as due_date,
            cast(orders.ship_date as date) as ship_date,
            orders.customer_id,
            orders.sales_person_id,
            orders.territory_id,
            orders.ship_method_id,
            orders.is_online_order,
            orders.status as order_status_code,
            addresses.state_province_id as ship_to_state_province_id,
            addresses.city as ship_to_city,
            addresses.postal_code as ship_to_postal_code,
            coalesce(cards.card_type, 'Unknown') as card_type
        from lines
        inner join orders on orders.sales_order_id = lines.sales_order_id
        left join addresses on addresses.address_id = orders.ship_to_address_id
        left join cards on cards.credit_card_id = orders.credit_card_id
    ),

    joined as (
        select
            order_lines.*,
            products.product_key,
            products.standard_cost,
            salespeople.salesperson_key,
            fx.local_currency_code,
            fx.local_currency_rate,
            fx.fx_rate_status,
            fx.order_currency_code,
            fx.order_currency_rate,
            order_dates.date_key as order_date_key,
            due_dates.date_key as due_date_key,
            ship_dates.date_key as ship_date_key
        from order_lines
        left join fx on fx.sales_order_id = order_lines.sales_order_id
        left join
            products
            on products.product_id = order_lines.product_id
            and order_lines.order_date between products.valid_from and products.valid_to
        left join
            salespeople
            on salespeople.sales_person_id = order_lines.sales_person_id
            and order_lines.order_date
            between salespeople.valid_from and salespeople.valid_to
        left join dates as order_dates on order_dates.full_date = order_lines.order_date
        left join dates as due_dates on due_dates.full_date = order_lines.due_date
        left join dates as ship_dates on ship_dates.full_date = order_lines.ship_date
    ),

    costed as (
        select *, order_quantity * standard_cost as standard_cost_amount from joined
    )

select
    sales_order_id,
    sales_order_detail_id,
    coalesce(order_date_key, -1) as order_date_key,
    coalesce(due_date_key, -1) as due_date_key,
    coalesce(ship_date_key, -1) as ship_date_key,
    {{ dbt_utils.generate_surrogate_key(["customer_id"]) }} as customer_key,
    coalesce(product_key, {{ unknown_member_key() }}) as product_key,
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
    {{ dbt_utils.generate_surrogate_key(["special_offer_id"]) }} as promotion_key,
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
    order_quantity,
    unit_price,
    unit_price_discount,
    gross_sales_amount,
    discount_amount,
    net_sales_amount,
    allocated_tax_amount,
    allocated_freight_amount,
    net_sales_amount
    + allocated_tax_amount
    + allocated_freight_amount as total_due_amount,
    standard_cost_amount,
    net_sales_amount - standard_cost_amount as gross_margin_amount,
    net_sales_amount * local_currency_rate as net_sales_local_amount,
    local_currency_rate,
    fx_rate_status,
    order_currency_rate
from costed
