with
    source as (
        select * from {{ source("adventure_works", "purchasing_purchaseorderdetail") }}
    ),
    renamed as (
        select
            purchaseorderid as purchase_order_id,
            purchaseorderdetailid as purchase_order_detail_id,
            duedate as due_date,
            productid as product_id,
            orderqty as order_quantity,
            unitprice::number(19, 4) as unit_price,
            receivedqty::number(18, 2) as received_quantity,
            rejectedqty::number(18, 2) as rejected_quantity,
            modifieddate as modified_date
        from source
    )
select *
from renamed
