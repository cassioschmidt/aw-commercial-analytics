with
    versions as (select * from {{ ref("int_product_versions") }}),

    products as (select * from {{ ref("stg_adventure_works__production_product") }}),

    subcategories as (
        select * from {{ ref("stg_adventure_works__production_productsubcategory") }}
    ),

    categories as (
        select * from {{ ref("stg_adventure_works__production_productcategory") }}
    ),

    versioned_products as (
        select
            {{
                dbt_utils.generate_surrogate_key(
                    ["versions.product_id", "versions.valid_from"]
                )
            }} as product_key,
            versions.product_id,
            products.product_number,
            products.product_name,
            coalesce(
                categories.product_category_name, 'Not applicable'
            ) as product_category_name,
            coalesce(
                subcategories.product_subcategory_name, 'Not applicable'
            ) as product_subcategory_name,
            case
                upper(trim(products.product_line))
                when 'R'
                then 'Road'
                when 'M'
                then 'Mountain'
                when 'T'
                then 'Touring'
                when 'S'
                then 'Standard'
                else 'Not applicable'
            end as product_line,
            case
                upper(trim(products.class))
                when 'H'
                then 'High'
                when 'M'
                then 'Medium'
                when 'L'
                then 'Low'
                else 'Not applicable'
            end as product_class,
            case
                upper(trim(products.style))
                when 'W'
                then 'Womens'
                when 'M'
                then 'Mens'
                when 'U'
                then 'Universal'
                else 'Not applicable'
            end as product_style,
            coalesce(products.color, 'Not applicable') as color,
            coalesce(products.size, 'Not applicable') as size,
            products.weight,
            cast(products.is_made_in_house as boolean) as is_made_in_house,
            cast(products.is_finished_good as boolean) as is_finished_good,
            products.safety_stock_level,
            products.reorder_point,
            products.days_to_manufacture,
            products.list_price,
            cast(products.sell_start_date as date) as sell_start_date,
            cast(products.sell_end_date as date) as sell_end_date,
            versions.standard_cost,
            versions.valid_from,
            versions.valid_to,
            versions.source_end_date,
            versions.is_latest_version
        from versions
        inner join products on products.product_id = versions.product_id
        left join
            subcategories
            on subcategories.product_subcategory_id = products.product_subcategory_id
        left join
            categories
            on categories.product_category_id = subcategories.product_category_id
    ),

    unknown_member as (
        select
            {{ unknown_member_key() }} as product_key,
            cast(null as integer) as product_id,
            'Unknown' as product_number,
            'Unknown' as product_name,
            'Unknown' as product_category_name,
            'Unknown' as product_subcategory_name,
            'Unknown' as product_line,
            'Unknown' as product_class,
            'Unknown' as product_style,
            'Unknown' as color,
            'Unknown' as size,
            cast(null as number(18, 4)) as weight,
            cast(null as boolean) as is_made_in_house,
            cast(null as boolean) as is_finished_good,
            cast(null as integer) as safety_stock_level,
            cast(null as integer) as reorder_point,
            cast(null as integer) as days_to_manufacture,
            cast(null as number(19, 4)) as list_price,
            cast(null as date) as sell_start_date,
            cast(null as date) as sell_end_date,
            cast(null as number(19, 4)) as standard_cost,
            cast('1900-01-01' as date) as valid_from,
            cast('9999-12-31' as date) as valid_to,
            cast(null as date) as source_end_date,
            true as is_latest_version
    ),

    not_applicable_member as (
        select
            {{ not_applicable_key() }} as product_key,
            cast(null as integer) as product_id,
            'Not applicable' as product_number,
            'Not applicable' as product_name,
            'Not applicable' as product_category_name,
            'Not applicable' as product_subcategory_name,
            'Not applicable' as product_line,
            'Not applicable' as product_class,
            'Not applicable' as product_style,
            'Not applicable' as color,
            'Not applicable' as size,
            cast(null as number(18, 4)) as weight,
            cast(null as boolean) as is_made_in_house,
            cast(null as boolean) as is_finished_good,
            cast(null as integer) as safety_stock_level,
            cast(null as integer) as reorder_point,
            cast(null as integer) as days_to_manufacture,
            cast(null as number(19, 4)) as list_price,
            cast(null as date) as sell_start_date,
            cast(null as date) as sell_end_date,
            cast(null as number(19, 4)) as standard_cost,
            cast('1900-01-01' as date) as valid_from,
            cast('9999-12-31' as date) as valid_to,
            cast(null as date) as source_end_date,
            true as is_latest_version
    )

select *
from versioned_products
union all
select *
from unknown_member
union all
select *
from not_applicable_member
