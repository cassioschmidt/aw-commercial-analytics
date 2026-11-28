with
    versions as (select * from {{ ref("int_product_versions") }}),

    products as (select * from {{ ref("stg_adventure_works__production_product") }}),

    subcategories as (
        select * from {{ ref("stg_adventure_works__production_productsubcategory") }}
    ),

    categories as (
        select * from {{ ref("stg_adventure_works__production_productcategory") }}
    ),
