-- Every quarter of dim_fiscal_quarter must hold exactly the days that dim_date
-- assigns to it.
with
    days_per_quarter as (
        select fiscal_quarter_key, count(*) as days_in_dim_date
        from {{ ref("dim_date") }}
        group by fiscal_quarter_key
    )
select
    quarters.fiscal_quarter_label,
    quarters.days_in_quarter,
    days_per_quarter.days_in_dim_date
from {{ ref("dim_fiscal_quarter") }} as quarters
left join
    days_per_quarter
    on days_per_quarter.fiscal_quarter_key = quarters.fiscal_quarter_key
where
    quarters.fiscal_quarter_key <> -1
    and (
        days_per_quarter.days_in_dim_date is null
        or quarters.days_in_quarter <> days_per_quarter.days_in_dim_date
    )
