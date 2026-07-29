with distinct_locations as (

    select distinct
        job_location as raw_location,
        job_country as country
    from {{ ref('stg_jobs') }}
    where job_location is not null

)

select
    row_number() over (order by raw_location, country) as location_id,
    raw_location,
    country
from distinct_locations
