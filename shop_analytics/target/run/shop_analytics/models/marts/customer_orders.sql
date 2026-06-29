
  
    
    

    create  table
      "shop_analytics"."main"."customer_orders__dbt_tmp"
  
    as (
      with customers as (
    select * from "shop_analytics"."main"."stg_customers"
),

orders as (
    select * from "shop_analytics"."main"."stg_orders"
),

order_summary as (
    select
        customer_id,
        count(*)                                        as total_orders,
        count(*) filter (where is_completed)            as completed_orders,
        sum(amount) filter (where is_completed)         as total_spent,
        min(order_date)                                 as first_order_date,
        max(order_date)                                 as most_recent_order_date
    from orders
    group by customer_id
),

final as (
    select
        c.customer_id,
        c.full_name,
        c.email,
        c.country,
        c.signup_date,
        coalesce(o.total_orders, 0)         as total_orders,
        coalesce(o.completed_orders, 0)     as completed_orders,
        coalesce(o.total_spent, 0)          as total_spent,
        o.first_order_date,
        o.most_recent_order_date,
        case
            when o.total_spent >= 500   then 'vip'
            when o.total_spent >= 200   then 'regular'
            when o.total_spent > 0      then 'new'
            else                             'no_orders'
        end                                 as customer_segment
    from customers c
    left join order_summary o using (customer_id)
)

select * from final
    );
  
  