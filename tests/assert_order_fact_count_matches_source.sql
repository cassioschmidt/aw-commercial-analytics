-- Every order of the source must reach the order fact, with no row excluded.
with
    source_orders as (
        select count(*) as orders_count
        from {{ ref("stg_adventure_works__sales_salesorderheader") }}
    ),
    fact_orders as (select count(*) as orders_count from {{ ref("fct_sales_order") }})
select
    source_orders.orders_count as source_count, fact_orders.orders_count as fact_count
from source_orders
cross join fact_orders
where source_orders.orders_count <> fact_orders.orders_count
