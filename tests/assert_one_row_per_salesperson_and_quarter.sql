-- Each salesperson must have one row per fiscal quarter, whatever the version, and no
-- row may sit on an unknown salesperson.
select
    salespeople.sales_person_id, quarter_fact.fiscal_quarter_key, count(*) as row_count
from {{ ref("fct_salesperson_quarter") }} as quarter_fact
left join
    {{ ref("dim_salesperson") }} as salespeople
    on salespeople.salesperson_key = quarter_fact.salesperson_key
group by salespeople.sales_person_id, quarter_fact.fiscal_quarter_key
having count(*) > 1 or salespeople.sales_person_id is null
