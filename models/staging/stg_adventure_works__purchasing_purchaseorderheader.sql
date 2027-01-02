with
    source as (
        select * from {{ source("adventure_works", "purchasing_purchaseorderheader") }}
    ),
    renamed as (
        select
            purchaseorderid as purchase_order_id,
            revisionnumber as revision_number,
            status,
            employeeid as employee_id,
            vendorid as vendor_id,
            shipmethodid as ship_method_id,
            orderdate as order_date,
            shipdate as ship_date,
            subtotal::number(19, 4) as subtotal_amount,
            taxamt::number(19, 4) as tax_amount,
            freight::number(19, 4) as freight_amount,
            modifieddate as modified_date
        from source
    )
select *
from renamed
