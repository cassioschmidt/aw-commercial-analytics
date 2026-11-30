-- Every order line of the source must reach the fact, with no row excluded.
with
    source_lines as (
        select count(*) as lines_count
        from {{ ref("stg_adventure_works__sales_salesorderdetail") }}
    ),
    fact_lines as (
        select count(*) as lines_count from {{ ref("fct_sales_order_line") }}
    )
select
    source_lines.lines_count as source_count, fact_lines.lines_count as fact_count
from source_lines
cross join fact_lines
where source_lines.lines_count <> fact_lines.lines_count
