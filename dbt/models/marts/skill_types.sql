with unnested_types as (

    -- job_type_skills is a JSONB dict like {"programming": ["python", "sql"], ...};
    -- jsonb_each() unpacks each key (skill type) into its own row per posting.
    select distinct
        kv.key as type_name
    from {{ ref('stg_jobs') }}, jsonb_each(job_type_skills) as kv(key, value)
    where job_type_skills is not null and job_type_skills != '{}'::jsonb

)

select
    row_number() over (order by type_name) as skill_type_id,
    type_name
from unnested_types
