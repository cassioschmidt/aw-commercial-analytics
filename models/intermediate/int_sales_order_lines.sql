with
    lines as (select * from {{ ref("stg_adventure_works__sales_salesorderdetail") }}),

    orders as (select * from {{ ref("stg_adventure_works__sales_salesorderheader") }}),

    line_gross as (
        select
            sales_order_id,
            sales_order_detail_id,
            product_id,
            special_offer_id,
            order_quantity,
            unit_price,
            unit_price_discount,
            order_quantity * unit_price as gross_sales_amount
        from lines
    ),

    line_net as (
        select
            *,
            gross_sales_amount * unit_price_discount as discount_amount,
            gross_sales_amount * (1 - unit_price_discount) as net_sales_amount
        from line_gross
    ),

    order_totals as (
        select sales_order_id, sum(net_sales_amount) as order_net_amount
        from line_net
        group by sales_order_id
    ),

    shares as (
        select
            line_net.*,
            orders.tax_amount as order_tax_amount,
            orders.freight_amount as order_freight_amount,
            line_net.net_sales_amount
            / nullif(order_totals.order_net_amount, 0) as net_share,
            row_number() over (
                partition by line_net.sales_order_id
                order by line_net.sales_order_detail_id
            )
            = 1 as is_first_line
        from line_net
        inner join orders on orders.sales_order_id = line_net.sales_order_id
        inner join order_totals on order_totals.sales_order_id = line_net.sales_order_id
    ),

    rounded as (
        select
            *,
            round(order_tax_amount * net_share, 4) as tax_rounded,
            round(order_freight_amount * net_share, 4) as freight_rounded
        from shares
    ),

    residuals as (
        select
            *,
            order_tax_amount
            - sum(tax_rounded) over (partition by sales_order_id) as tax_residual,
            order_freight_amount - sum(freight_rounded) over (
                partition by sales_order_id
            ) as freight_residual
        from rounded
    )

select
    sales_order_id,
    sales_order_detail_id,
    product_id,
    special_offer_id,
    order_quantity,
    unit_price,
    unit_price_discount,
    gross_sales_amount,
    discount_amount,
    net_sales_amount,
    tax_rounded
    + case when is_first_line then tax_residual else 0 end as allocated_tax_amount,
    freight_rounded + case
        when is_first_line then freight_residual else 0
    end as allocated_freight_amount
from residuals
