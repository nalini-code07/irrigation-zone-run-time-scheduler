
    -- Build actual result given inputs
with dbt_internal_unit_test_actual as (
  select
    "line_no","line", 'actual' as "actual_or_expected"
  from (
    -- One output line per zone, in the order the steward wrote them,
-- followed by a signle total line.
-- rowid is DuckDB's built-in row position: dbt seed inserts the CSV rows
-- top to bottom, so sorting by rowid gives the file order. After a re-read
-- rowid may not start at 0 again, so the lines are renumbered from 1.

with  __dbt__cte__zone_plan as (
select 0 as rowid, 'A' as zone_id, 'Just dry' as zone_name, '10' as area_sqm, 29.9 as last_soil_moisture, 1 as crate_yield_last_week
union all select 1, 'B', 'Low ok', '10',
30.0, 1
union all select 2, 'C', 'High ok', '10',
55.0, 1
union all select 3, 'D', 'Just wet', '10',
55.1, 1
), plan as (

    select
        row_number() over (order by rowid) as
line_no,
        zone_id,
        area_sqm,
        last_soil_moisture,
        crate_yield_last_week
    from __dbt__cte__zone_plan
    -- safety net: the loader already skips blank CSV lines, but an all-empty row
    -- would otherwise score 40 minutes, because least() ignores a NULL
        where zone_id is not null

),

schedule as (

    select
        line_no,
        zone_id,
        -- area stays text so it prints exactly as typed; the number is only for the bonus
        coalesce(area_sqm, '0') as area_text,
        coalesce(cast(area_sqm as double), 0) as area_used,
        crate_yield_last_week,
        case
            when last_soil_moisture < 30 then 'dry'
            when last_soil_moisture <= 55 then 'ok'
            when last_soil_moisture > 55 then 'wet'
        end as tier
    from plan

),

timed as (

    select
        *,
        least(
            case tier
                when 'dry' then 25
                when 'ok'then 15
                when 'wet' then 5
            end
            + cast(floor(area_used / 50) as integer),
            40
        ) as minutes
    from schedule

),

zone_lines as (

    select
        line_no,
        minutes,
        zone_id
            || '|' || tier
            || '|' ||cast(minutes as varchar) ||
' min'
            || '|' || area_text || ' sqm'
            || case when crate_yield_last_week is 
null then ' (new zone)' else '' end
            as line
    from timed

)

select line_no, line
from zone_lines

union all

select
    (select count(*) from zone_lines) + 1 as
line_no,
    'Total: ' || cast(coalesce(sum(minutes), 0) as
varchar) || 'minutes' as line
from zone_lines

order by line_no
  ) _dbt_internal_unit_test_actual
),
-- Build expected result
dbt_internal_unit_test_expected as (
  select
    "line_no", "line", 'expected' as "actual_or_expected"
  from (
    select 
    
    cast('1' as BIGINT)
 as "line_no", 
    
    cast('A|dry|25 min|10 sqm' as character varying)
 as "line"
union all
select 
    
    cast('2' as BIGINT)
 as "line_no", 
    
    cast('B|ok|15 min|10 sqm' as character varying)
 as "line"
union all
select 
    
    cast('3' as BIGINT)
 as "line_no", 
    
    cast('C|ok|15 min|10 sqm' as character varying)
 as "line"
union all
select 
    
    cast('4' as BIGINT)
 as "line_no", 
    
    cast('D|wet|5 min|10 sqm' as character varying)
 as "line"
union all
select 
    
    cast('5' as BIGINT)
 as "line_no", 
    
    cast('Total: 60minutes' as character varying)
 as "line"
  ) _dbt_internal_unit_test_expected
)
-- Union actual and expected results
select * from dbt_internal_unit_test_actual
union all
select * from dbt_internal_unit_test_expected