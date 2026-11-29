with
    currencies as (select * from {{ ref("stg_adventure_works__sales_currency") }}),
    currency as (
        select
            {{ dbt_utils.generate_surrogate_key(["currency_code"]) }} as currency_key,
            currency_code,
            currency_name
        from currencies
    ),
    unknown_member as (
        select
            {{ unknown_member_key() }} as currency_key,
            'Unknown' as currency_code,
            'Unknown' as currency_name
    ),
    not_applicable_member as (
        select
            {{ not_applicable_key() }} as currency_key,
            'Not applicable' as currency_code,
            'Not applicable' as currency_name
    )
select *
from currency
union all
select *
from unknown_member
union all
select *
from not_applicable_member
