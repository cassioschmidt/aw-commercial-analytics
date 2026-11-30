-- The weights of every order must add up to exactly 1, and every order must
-- have at least one row in the bridge.
select orders.sales_order_id
from {{ ref("stg_adventure_works__sales_salesorderheader") }} as orders
left join
    {{ ref("bridge_sales_order_reason") }} as bridge
    on bridge.sales_order_id = orders.sales_order_id
group by orders.sales_order_id
having coalesce(sum(bridge.reason_weight), 0) <> 1
