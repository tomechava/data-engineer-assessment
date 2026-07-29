with distinct_rates as (

    select distinct
        salary_rate as rate_name
    from {{ ref('stg_jobs') }}
    where salary_rate is not null

)

select
    row_number() over (order by rate_name) as salary_rate_id,
    rate_name
from distinct_rates
