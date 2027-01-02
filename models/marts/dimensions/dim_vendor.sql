{{ config(materialized="table") }}

with
    vendors as (select * from {{ ref("stg_adventure_works__purchasing_vendor") }}),
    vendor as (
        select
            {{ dbt_utils.generate_surrogate_key(["vendor_id"]) }} as vendor_key,
            vendor_id,
            account_number,
            vendor_name,
            credit_rating,
            case when credit_rating = 5 then 'Weak' else 'Not weak' end as credit_group,
            case
                when is_preferred_vendor then 'Preferred' else 'Not preferred'
            end as preferred_status,
            case when is_active then 'Active' else 'Inactive' end as vendor_status
        from vendors
    ),
    unknown_member as (
        select
            {{ unknown_member_key() }} as vendor_key,
            cast(null as integer) as vendor_id,
            'Unknown' as account_number,
            'Unknown' as vendor_name,
            cast(null as integer) as credit_rating,
            'Unknown' as credit_group,
            'Unknown' as preferred_status,
            'Unknown' as vendor_status
    )

select *
from vendor
union all
select *
from unknown_member
