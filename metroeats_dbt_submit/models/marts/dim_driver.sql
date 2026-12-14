-- Driver dimension, one row per driver (Type 1, hire_date Type 0).
select
    {{ surrogate_key(['driver_id']) }} as driver_key,
    driver_id,
    driver_name,
    vehicle_type,
    region,
    hire_date,
    year(hire_date)                    as hire_year,
    driver_status
from {{ ref('stg_drivers') }}
