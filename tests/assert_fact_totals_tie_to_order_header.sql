select orders.sales_order_id
from {{ ref("stg_adventure_works__sales_salesorderheader") }} as orders
left join
    {{ ref("fct_sales_order_line") }} as facts
    on facts.sales_order_id = orders.sales_order_id
group by orders.sales_order_id, orders.subtotal_amount, orders.total_due_amount
having
    count(facts.sales_order_id) = 0
    or abs(sum(facts.net_sales_amount) - orders.subtotal_amount) > 0.01
    or abs(sum(facts.total_due_amount) - orders.total_due_amount) > 0.01
