{{ config(materialized="table") }}

with

    order_lines as (select * from {{ ref("fct_sales_order_line") }}),

    quota_facts as (select * from {{ ref("fct_sales_quota") }}),

    salespeople as (select * from {{ ref("dim_salesperson") }}),

    dates as (select * from {{ ref("dim_date") }}),

    fiscal_quarters as (select * from {{ ref("dim_fiscal_quarter") }}),

    sales as (
        select
            salespeople.sales_person_id,
            dates.fiscal_quarter_key,
            sum(order_lines.net_sales_amount) as net_sales_amount
        from order_lines
        inner join
            salespeople on salespeople.salesperson_key = order_lines.salesperson_key
        inner join dates on dates.date_key = order_lines.order_date_key
        where salespeople.sales_person_id is not null
        group by salespeople.sales_person_id, dates.fiscal_quarter_key
    ),

    quotas as (
        select
            salespeople.sales_person_id,
            quota_facts.fiscal_quarter_key,
            sum(quota_facts.sales_quota_amount) as sales_quota_amount
        from quota_facts
        inner join
            salespeople on salespeople.salesperson_key = quota_facts.salesperson_key
        where salespeople.sales_person_id is not null
        group by salespeople.sales_person_id, quota_facts.fiscal_quarter_key
    ),

    combined as (
        select
            coalesce(sales.sales_person_id, quotas.sales_person_id) as sales_person_id,
            coalesce(
                sales.fiscal_quarter_key, quotas.fiscal_quarter_key
            ) as fiscal_quarter_key,
            coalesce(sales.net_sales_amount, 0) as net_sales_amount,
            quotas.sales_quota_amount
        from sales
        full outer join
            quotas
            on quotas.sales_person_id = sales.sales_person_id
            and quotas.fiscal_quarter_key = sales.fiscal_quarter_key
    )

select
    combined.fiscal_quarter_key,
    coalesce(
        salespeople.salesperson_key, {{ unknown_member_key() }}
    ) as salesperson_key,
    combined.net_sales_amount,
    case
        when combined.sales_quota_amount is null then 0 else combined.net_sales_amount
    end as net_sales_with_quota_amount,
    combined.sales_quota_amount
from combined
left join
    fiscal_quarters on fiscal_quarters.fiscal_quarter_key = combined.fiscal_quarter_key
left join
    salespeople
    on salespeople.sales_person_id = combined.sales_person_id
    and fiscal_quarters.quarter_end_date
    between salespeople.valid_from and salespeople.valid_to
