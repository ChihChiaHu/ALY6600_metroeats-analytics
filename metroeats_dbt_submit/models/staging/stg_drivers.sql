-- One row per driver, typed and trimmed.
with source as (

    select * from {{ source('raw', 'drivers') }}

)

select
    cast(driver_id as integer) as driver_id,
    trim(driver_name)          as driver_name,
    trim(vehicle_type)         as vehicle_type,
    trim(region)               as region,
    cast(hire_date as date)    as hire_date,
    trim(status)               as driver_status
from source
