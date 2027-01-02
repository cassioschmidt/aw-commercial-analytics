{{ config(materialized="table") }}

with
    work_orders as (
        select * from {{ ref("stg_adventure_works__production_workorder") }}
    ),

    -- Some products were made before the first cost version of their history. The first
    -- version is opened back to 1900, so these work orders still find their product.
    products as (
        select
            product_key,
            product_id,
            case
                when valid_from = min(valid_from) over (partition by product_id)
                then cast('1900-01-01' as date)
                else valid_from
            end as valid_from,
            valid_to
        from {{ ref("dim_product") }}
        where product_id is not null
    ),

    dates as (select * from {{ ref("dim_date") }}),

    work_order_context as (
        select
            work_order_id,
            product_id,
            scrap_reason_id,
            cast(start_date as date) as start_date,
            cast(due_date as date) as due_date,
            cast(end_date as date) as end_date,
            order_quantity,
            scrapped_quantity
        from work_orders
    ),

    joined as (
        select
            work_order_context.*,
            products.product_key,
            start_dates.date_key as start_date_key,
            due_dates.date_key as due_date_key,
            end_dates.date_key as end_date_key
        from work_order_context
        left join
            products
            on products.product_id = work_order_context.product_id
            and work_order_context.start_date
            between products.valid_from and products.valid_to
        left join
            dates as start_dates
            on start_dates.full_date = work_order_context.start_date
        left join
            dates as due_dates on due_dates.full_date = work_order_context.due_date
        left join
            dates as end_dates on end_dates.full_date = work_order_context.end_date
    )

select
    work_order_id,
    coalesce(start_date_key, -1) as start_date_key,
    coalesce(due_date_key, -1) as due_date_key,
    coalesce(end_date_key, -1) as end_date_key,
    coalesce(product_key, {{ unknown_member_key() }}) as product_key,
    case
        when scrap_reason_id is not null
        then {{ dbt_utils.generate_surrogate_key(["scrap_reason_id"]) }}
        when scrapped_quantity > 0
        then {{ unknown_member_key() }}
        else {{ not_applicable_key() }}
    end as scrap_reason_key,
    1 as work_order_count,
    order_quantity,
    scrapped_quantity,
    datediff(day, start_date, end_date) as days_to_complete,
    datediff(day, due_date, end_date) as days_past_due,
    case when end_date is null then null else end_date > due_date end as is_late
from joined
