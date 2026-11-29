with
    matches as (
        select count(*) as matching_rows
        from {{ ref("dim_sales_reason") }}
        where sales_reason_name = 'On Promotion' and sales_reason_type = 'Promotion'
    )
select matching_rows
from matches
where matching_rows <> 1
