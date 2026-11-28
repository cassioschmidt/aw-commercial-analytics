with
    products as (select * from {{ ref("stg_adventure_works__production_product") }}),

    cost_history as (
        select * from {{ ref("stg_adventure_works__production_productcosthistory") }}
    ),

    versions_from_history as (
        select
            product_id,
            cast(start_date as date) as valid_from,
            cast(end_date as date) as source_end_date,
            standard_cost,
            row_number() over (partition by product_id order by start_date desc)
            = 1 as is_latest_version
        from cost_history
    ),

    versions_without_history as (
        select
            products.product_id,
            cast('1900-01-01' as date) as valid_from,
            cast(null as date) as source_end_date,
            products.standard_cost,
            true as is_latest_version
        from products
        where
            not exists (
                select 1
                from cost_history
                where cost_history.product_id = products.product_id
            )
    ),

    all_versions as (
        select *
        from versions_from_history
        union all
        select *
        from versions_without_history
    )

select
    product_id,
    valid_from,
    source_end_date,
    case
        when is_latest_version
        then cast('9999-12-31' as date)
        else coalesce(source_end_date, cast('9999-12-31' as date))
    end as valid_to,
    standard_cost,
    is_latest_version
from all_versions
