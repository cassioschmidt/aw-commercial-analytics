{{ config(materialized="table") }}

with
    customers as (select * from {{ ref("stg_adventure_works__sales_customer") }}),

    stores as (select * from {{ ref("stg_adventure_works__sales_store") }}),

    persons as (select * from {{ ref("stg_adventure_works__person_person") }}),

    joined as (
        select
            customers.customer_id,
            customers.store_id,
            customers.person_id,
            stores.store_name,
            persons.first_name,
            persons.last_name
        from customers
        left join stores on customers.store_id = stores.store_id
        left join persons on customers.person_id = persons.person_id
    ),

    typed_customers as (
        select
            {{ dbt_utils.generate_surrogate_key(["customer_id"]) }} as customer_key,
            customer_id,
            case
                when store_id is not null then 'Store' else 'Individual'
            end as customer_type,
            store_id,
            case when store_id is null then person_id end as person_id,
            case
                when store_id is not null
                then coalesce(store_name, 'Unknown')
                else 'Not applicable'
            end as store_name,
            case
                when store_id is null
                then coalesce(first_name, 'Unknown')
                else 'Not applicable'
            end as first_name,
            case
                when store_id is null
                then coalesce(last_name, 'Unknown')
                else 'Not applicable'
            end as last_name
        from joined
    ),

    unknown_member as (
        select
            {{ unknown_member_key() }} as customer_key,
            cast(null as integer) as customer_id,
            'Unknown' as customer_type,
            cast(null as integer) as store_id,
            cast(null as integer) as person_id,
            'Unknown' as store_name,
            'Unknown' as first_name,
            'Unknown' as last_name
    ),

    not_applicable_member as (
        select
            {{ not_applicable_key() }} as customer_key,
            cast(null as integer) as customer_id,
            'Not applicable' as customer_type,
            cast(null as integer) as store_id,
            cast(null as integer) as person_id,
            'Not applicable' as store_name,
            'Not applicable' as first_name,
            'Not applicable' as last_name
    )

select *
from typed_customers
union all
select *
from unknown_member
union all
select *
from not_applicable_member
