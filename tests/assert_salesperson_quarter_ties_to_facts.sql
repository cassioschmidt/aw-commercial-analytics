-- For each fiscal quarter, the net sales of orders with a salesperson and the quotas
-- must be the same here and in the facts they come from.
with
    line_sales as (
        select
            dates.fiscal_quarter_key,
            sum(order_lines.net_sales_amount) as net_sales_amount
        from {{ ref("fct_sales_order_line") }} as order_lines
        inner join
            {{ ref("dim_date") }} as dates
            on dates.date_key = order_lines.order_date_key
        where order_lines.salesperson_key <> {{ not_applicable_key() }}
        group by dates.fiscal_quarter_key
    ),
    quotas as (
        select fiscal_quarter_key, sum(sales_quota_amount) as sales_quota_amount
        from {{ ref("fct_sales_quota") }}
        group by fiscal_quarter_key
    ),
    quarter_fact as (
        select
            fiscal_quarter_key,
            sum(net_sales_amount) as net_sales_amount,
            sum(sales_quota_amount) as sales_quota_amount
        from {{ ref("fct_salesperson_quarter") }}
        group by fiscal_quarter_key
    )
select
    quarters.fiscal_quarter_key,
    line_sales.net_sales_amount as line_net_sales,
    quarter_fact.net_sales_amount as quarter_net_sales,
    quotas.sales_quota_amount as source_quota,
    quarter_fact.sales_quota_amount as quarter_quota
from {{ ref("dim_fiscal_quarter") }} as quarters
left join line_sales on line_sales.fiscal_quarter_key = quarters.fiscal_quarter_key
left join quotas on quotas.fiscal_quarter_key = quarters.fiscal_quarter_key
left join quarter_fact on quarter_fact.fiscal_quarter_key = quarters.fiscal_quarter_key
where
    abs(
        coalesce(line_sales.net_sales_amount, 0)
        - coalesce(quarter_fact.net_sales_amount, 0)
    )
    > 0.01
    or coalesce(quotas.sales_quota_amount, 0)
    <> coalesce(quarter_fact.sales_quota_amount, 0)
