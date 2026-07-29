with distinct_platforms as (

    select distinct
        platform_name
    from {{ ref('stg_jobs') }}
    where platform_name is not null

)

select
    row_number() over (order by platform_name) as platform_id,
    platform_name
from distinct_platforms
