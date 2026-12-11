
    
    

select
    line_no as unique_field,
    count(*) as n_records

from "irrigation"."main"."zone_schedule"
where line_no is not null
group by line_no
having count(*) > 1


