with source as (

    select * from {{ source('raw', 'raw_jobs') }}

),

cleaned as (

    select
        row_id,

        nullif(trim(job_title_short), '') as job_title_short,
        nullif(trim(job_title), '') as job_title,

        nullif(trim(job_location), '') as job_location,
        nullif(trim(job_country), '') as job_country,
        nullif(trim(search_location), '') as search_location,

        -- job_via always carries a "via " prefix (e.g. "via LinkedIn")
        nullif(trim(regexp_replace(job_via, '^via\s+', '')), '') as platform_name,

        nullif(trim(job_schedule_type), '') as job_schedule_type,
        nullif(trim(salary_rate), '') as salary_rate,

        nullif(trim(company_name), '') as company_name,

        job_work_from_home,
        job_no_degree_mention,
        job_health_insurance,

        job_posted_date::timestamp as job_posted_date,
        salary_year_avg::numeric as salary_year_avg,
        salary_hour_avg::numeric as salary_hour_avg,

        job_skills,
        job_type_skills

    from source

)

select * from cleaned
