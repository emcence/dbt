
  
  create view "shop_analytics"."main"."stg_customers__dbt_tmp" as (
    with source as (
    select * from "shop_analytics"."main"."raw_customers"
),

renamed as (
    select
        id                              as customer_id,
        first_name,
        last_name,
        first_name || ' ' || last_name  as full_name,
        lower(email)                    as email,
        country,
        cast(signup_date as date)       as signup_date
    from source
)

select * from renamed
  );
