{{ config(materialized="table") }}

with
    order_lines as (
        select * from {{ ref("stg_adventure_works__purchasing_purchaseorderdetail") }}
    ),

    orders as (
        select * from {{ ref("stg_adventure_works__purchasing_purchaseorderheader") }}
    ),

    -- The first version of each product is opened back to 1900, so a purchase made
    -- before
    -- the first recorded cost still finds its product.
    products as (
        select
            product_key,
            product_id,
            case
                when valid_from = min(valid_from) over (partition by product_id)
                then cast('1900-01-01' as date)
                else valid_from
            end as valid_from,
            valid_to
        from {{ ref("dim_product") }}
        where product_id is not null
    ),

    vendors as (select * from {{ ref("dim_vendor") }}),

    dates as (select * from {{ ref("dim_date") }}),

    line_context as (
        select
            order_lines.purchase_order_id,
            order_lines.purchase_order_detail_id,
            order_lines.product_id,
            order_lines.order_quantity,
            order_lines.received_quantity,
            order_lines.rejected_quantity,
            order_lines.unit_price,
            cast(order_lines.due_date as date) as due_date,
            orders.vendor_id,
            orders.status as order_status_code,
            cast(orders.order_date as date) as order_date,
            cast(orders.ship_date as date) as ship_date
        from order_lines
        left join orders on orders.purchase_order_id = order_lines.purchase_order_id
    ),

    joined as (
        select
            line_context.*,
            products.product_key,
            vendors.vendor_key,
            order_dates.date_key as order_date_key,
            due_dates.date_key as due_date_key,
            ship_dates.date_key as ship_date_key
        from line_context
        left join
            products
            on products.product_id = line_context.product_id
            and line_context.order_date
            between products.valid_from and products.valid_to
        left join vendors on vendors.vendor_id = line_context.vendor_id
        left join
            dates as order_dates on order_dates.full_date = line_context.order_date
        left join dates as due_dates on due_dates.full_date = line_context.due_date
        left join dates as ship_dates on ship_dates.full_date = line_context.ship_date
    )

select
    purchase_order_id,
    purchase_order_detail_id,
    order_status_code,
    coalesce(order_date_key, -1) as order_date_key,
    coalesce(due_date_key, -1) as due_date_key,
    coalesce(ship_date_key, -1) as ship_date_key,
    coalesce(vendor_key, {{ unknown_member_key() }}) as vendor_key,
    coalesce(product_key, {{ unknown_member_key() }}) as product_key,
    order_quantity,
    received_quantity,
    rejected_quantity,
    unit_price,
    order_quantity * unit_price as purchase_amount
from joined
