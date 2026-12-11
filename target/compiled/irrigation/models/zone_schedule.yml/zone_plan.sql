select 0 as rowid, 'A' as zone_id, 'Just dry' as zone_name, '10' as area_sqm, 29.9 as last_soil_moisture, 1 as crate_yield_last_week
union all select 1, 'B', 'Low ok', '10',
30.0, 1
union all select 2, 'C', 'High ok', '10',
55.0, 1
union all select 3, 'D', 'Just wet', '10',
55.1, 1