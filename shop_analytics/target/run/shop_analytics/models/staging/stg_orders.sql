
  
  create view "shop_analytics"."main"."stg_orders__dbt_tmp" as (
    with source as (
    select * from "shop_analytics"."main"."raw_orders"
),

renamed as (
    select
        id                          as order_id,
        customer_id,
        cast(order_date as date)    as order_date,
        status,
        cast(amount as decimal)     as amount,
        status = 'completed'        as is_completed
    from source
)

select * from renamed
  );
