-- Each salesperson must have at most one quota per fiscal quarter, whatever the
-- version, and no quota may sit on an unknown salesperson or an unknown quarter.
select salespeople.sales_person_id, quotas.fiscal_quarter_key, count(*) as quota_count
from {{ ref("fct_sales_quota") }} as quotas
left join
    {{ ref("dim_salesperson") }} as salespeople
    on salespeople.salesperson_key = quotas.salesperson_key
group by salespeople.sales_person_id, quotas.fiscal_quarter_key
having
    count(*) > 1
    or salespeople.sales_person_id is null
    or quotas.fiscal_quarter_key = -1
