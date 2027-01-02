-- Every work order of the source must reach the fact, with the same row count and the
-- same quantities, and no work order may sit on an unknown product.
with
    source_orders as (
        select
            count(*) as work_order_count,
            sum(order_quantity) as order_quantity,
            sum(scrapped_quantity) as scrapped_quantity
        from {{ ref("stg_adventure_works__production_workorder") }}
    ),
    fact_orders as (
        select
            count(*) as work_order_count,
            sum(order_quantity) as order_quantity,
            sum(scrapped_quantity) as scrapped_quantity,
            count_if(product_key = {{ unknown_member_key() }}) as unknown_products
        from {{ ref("fct_work_order") }}
    )
select
    source_orders.work_order_count as source_count,
    fact_orders.work_order_count as fact_count,
    fact_orders.unknown_products
from source_orders
cross join fact_orders
where
    source_orders.work_order_count <> fact_orders.work_order_count
    or source_orders.order_quantity <> fact_orders.order_quantity
    or source_orders.scrapped_quantity <> fact_orders.scrapped_quantity
    or fact_orders.unknown_products > 0
