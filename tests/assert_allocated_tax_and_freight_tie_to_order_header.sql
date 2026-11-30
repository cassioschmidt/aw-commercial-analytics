select lines.sales_order_id
from {{ ref("int_sales_order_lines") }} as lines
inner join
    {{ ref("stg_adventure_works__sales_salesorderheader") }} as orders
    on orders.sales_order_id = lines.sales_order_id
group by lines.sales_order_id, orders.tax_amount, orders.freight_amount
having
    sum(lines.allocated_tax_amount) <> orders.tax_amount
    or sum(lines.allocated_freight_amount) <> orders.freight_amount
