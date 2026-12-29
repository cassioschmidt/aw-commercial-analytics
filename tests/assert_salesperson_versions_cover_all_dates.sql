-- Every salesperson must have versions covering all dates, so that a fact dated
-- before the first recorded territory, such as a quota, still finds the salesperson.
select
    sales_person_id, min(valid_from) as first_valid_from, max(valid_to) as last_valid_to
from {{ ref("dim_salesperson") }}
where sales_person_id is not null
group by sales_person_id
having
    min(valid_from) <> cast('1900-01-01' as date)
    or max(valid_to) <> cast('9999-12-31' as date)
