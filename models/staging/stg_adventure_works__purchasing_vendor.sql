with
    source as (select * from {{ source("adventure_works", "purchasing_vendor") }}),
    renamed as (
        select
            businessentityid as vendor_id,
            accountnumber as account_number,
            name as vendor_name,
            creditrating as credit_rating,
            preferredvendorstatus as is_preferred_vendor,
            activeflag as is_active,
            modifieddate as modified_date
        from source
    )
select *
from renamed
