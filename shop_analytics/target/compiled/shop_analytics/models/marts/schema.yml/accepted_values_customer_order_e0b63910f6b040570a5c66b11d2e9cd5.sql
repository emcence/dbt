
    
    

with all_values as (

    select
        customer_segment as value_field,
        count(*) as n_records

    from "shop_analytics"."main"."customer_orders"
    group by customer_segment

)

select *
from all_values
where value_field not in (
    'vip','regular','new','no_orders'
)


