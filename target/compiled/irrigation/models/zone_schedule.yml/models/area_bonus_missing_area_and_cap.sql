-- One output line per zone, in the order the steward wrote them,
-- followed by a signle total line.
-- rowid is DuckDB's built-in row position: dbt seed inserts the CSV rows
-- top to bottom, so sorting by rowid gives the file order. After a re-read
-- rowid may not start at 0 again, so the lines are renumbered from 1.

with  __dbt__cte__zone_plan as (
select 0 as rowid, 'N' as zone_id, 'No area' as zone_name, cast(null as varchar) as area_sqm, 40.0 as last_soil_moisture, 3 as crate_yield_last_week
union all select 1, 'O', 'Zero area', '0',
40.0, 3
union all select 2, 'P', 'Just under',
'49', 40.0, 3
union all select 3, 'Q', 'One step', '50',
40.0, 3
union all select 4, 'R', 'Almost two',
'99', 40.0, 3
union all select 5, 'S', 'Exactly cap',
'750', 10.0, 3
union all select 6, 'T', 'Over cap',
'2000', 10.0, 3
union all select 7, 'U', 'Part block',
'149.6', 40.0, 3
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