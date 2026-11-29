with
    source as (
        select * from {{ source("adventure_works", "purchasing_shipmethod") }}
    ),
    renamed as (
        select
            shipmethodid as ship_method_id,
            name as ship_method_name,
            shipbase::number(19, 4) as ship_base_amount,
            shiprate::number(19, 4) as ship_rate_amount,
            rowguid as row_guid,
            modifieddate as modified_date
        from source
    )
select *
from renamed
