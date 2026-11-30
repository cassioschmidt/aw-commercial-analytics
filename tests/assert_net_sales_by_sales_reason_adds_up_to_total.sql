with
    weighted as (
        select sum(facts.net_sales_amount * bridge.reason_weight) as weighted_net
        from {{ ref("fct_sales_order_line") }} as facts
        inner join
            {{ ref("bridge_sales_order_reason") }} as bridge
            on bridge.sales_order_id = facts.sales_order_id
    ),
    total as (
        select sum(net_sales_amount) as total_net
        from {{ ref("fct_sales_order_line") }}
    )
select weighted.weighted_net, total.total_net
from weighted
cross join total
where abs(weighted.weighted_net - total.total_net) > 0.01
