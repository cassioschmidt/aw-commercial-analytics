-- The lines of every purchase order must add up to the subtotal of its header, and no
-- line may sit on an unknown product or vendor.
select orders.purchase_order_id
from {{ ref("stg_adventure_works__purchasing_purchaseorderheader") }} as orders
left join
    {{ ref("fct_purchase_order_line") }} as facts
    on facts.purchase_order_id = orders.purchase_order_id
group by orders.purchase_order_id, orders.subtotal_amount
having
    count(facts.purchase_order_id) = 0
    or abs(sum(facts.purchase_amount) - orders.subtotal_amount) > 0.01
    or count_if(facts.product_key = {{ unknown_member_key() }}) > 0
    or count_if(facts.vendor_key = {{ unknown_member_key() }}) > 0
