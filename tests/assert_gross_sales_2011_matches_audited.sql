-- The test returns a row only when the model does not reproduce that value.
select round(sum(facts.gross_sales_amount), 2) as gross_sales_2011
from {{ ref("fct_sales_order_line") }} as facts
inner join {{ ref("dim_date") }} as dates on dates.date_key = facts.order_date_key
where dates.calendar_year = 2011
having round(sum(facts.gross_sales_amount), 2) <> 12646112.16
