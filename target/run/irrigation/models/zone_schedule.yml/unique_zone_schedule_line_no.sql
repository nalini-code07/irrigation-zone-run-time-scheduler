
    
    select
      count(*) as failures,
      count(*) != 0 as should_warn,
      count(*) != 0 as should_error
    from (
      
    
  
    
    

select
    line_no as unique_field,
    count(*) as n_records

from "irrigation"."main"."zone_schedule"
where line_no is not null
group by line_no
having count(*) > 1



  
  
      
    ) dbt_internal_test