
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  
    
    



select email
from "shop_analytics"."main"."stg_customers"
where email is null



  
  
      
    ) dbt_internal_test