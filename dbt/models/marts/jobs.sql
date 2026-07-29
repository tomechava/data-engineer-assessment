-- Materialized as a view (not the marts default of table) to stay within
-- the Neon free tier's 512 MB storage limit, which doesn't have room for
-- both this table and the job_skills/job_schedule_types bridge tables.
-- The joins here are cheap FK lookups, so the query-time cost is negligible.
{{ config(materialized='view') }}

select
    stg.row_id as job_id,
    stg.job_title,
    stg.job_title_short,
    companies.company_id,
    locations.location_id,
    platforms.platform_id,
    salary_rates.salary_rate_id,
    stg.job_work_from_home,
    stg.job_posted_date,
    stg.job_no_degree_mention,
    stg.job_health_insurance,
    stg.salary_year_avg,
    stg.salary_hour_avg,
    stg.search_location
from {{ ref('stg_jobs') }} as stg
left join {{ ref('companies') }} as companies
    on companies.company_name = stg.company_name
left join {{ ref('locations') }} as locations
    on locations.raw_location = stg.job_location
    and locations.country is not distinct from stg.job_country
left join {{ ref('platforms') }} as platforms
    on platforms.platform_name = stg.platform_name
left join {{ ref('salary_rates') }} as salary_rates
    on salary_rates.rate_name = stg.salary_rate
