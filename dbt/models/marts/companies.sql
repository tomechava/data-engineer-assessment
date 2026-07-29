with distinct_companies as (

    select distinct
        company_name
    from {{ ref('stg_jobs') }}
    where company_name is not null

)

select
    row_number() over (order by company_name) as company_id,
    company_name
from distinct_companies
