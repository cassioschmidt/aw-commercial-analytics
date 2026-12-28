-- Every order of the order fact must match the sum of its lines in the line fact.
with
    line_totals as (
        select
            sales_order_id,
            count(*) as line_count,
            sum(net_sales_amount) as net_sales_amount,
            sum(total_due_amount) as total_due_amount
        from {{ ref("fct_sales_order_line") }}
        group by sales_order_id
    )
select orders.sales_order_id
from {{ ref("fct_sales_order") }} as orders
left join line_totals on line_totals.sales_order_id = orders.sales_order_id
where
    line_totals.sales_order_id is null
    or orders.line_count <> line_totals.line_count
    or abs(orders.subtotal_amount - line_totals.net_sales_amount) > 0.01
    or abs(orders.total_due_amount - line_totals.total_due_amount) > 0.01
