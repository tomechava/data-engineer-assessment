with job_skill_pairs as (

    -- job_type_skills is used as the single source for the skill list
    -- (job_skills is redundant with it, see PLAN.md hallazgo #8)
    select
        stg.row_id as job_id,
        skill_name
    from
        {{ ref('stg_jobs') }} as stg,
        jsonb_each(stg.job_type_skills) as kv(key, value),
        jsonb_array_elements_text(kv.value) as skill_name
    where stg.job_type_skills is not null and stg.job_type_skills != '{}'::jsonb

)

select distinct
    job_skill_pairs.job_id,
    skills.skill_id
from job_skill_pairs
inner join {{ ref('skills') }} as skills
    on skills.skill_name = job_skill_pairs.skill_name
