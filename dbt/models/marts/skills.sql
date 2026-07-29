with skill_type_pairs as (

    -- one row per (skill, type) occurrence, across every posting
    select
        skill_name,
        kv.key as type_name
    from
        {{ ref('stg_jobs') }},
        jsonb_each(job_type_skills) as kv(key, value),
        jsonb_array_elements_text(kv.value) as skill_name
    where job_type_skills is not null and job_type_skills != '{}'::jsonb

),

type_counts as (

    select
        skill_name,
        type_name,
        count(*) as occurrences
    from skill_type_pairs
    group by skill_name, type_name

),

mode_type as (

    -- ~2% of skills (mongodb, ruby, sas, firebase, per PLAN.md) appear under
    -- more than one type across postings — keep only the most frequent one.
    -- Ties broken alphabetically by type_name so the result is deterministic.
    select distinct on (skill_name)
        skill_name,
        type_name
    from type_counts
    order by skill_name, occurrences desc, type_name

)

select
    row_number() over (order by mode_type.skill_name) as skill_id,
    mode_type.skill_name,
    skill_types.skill_type_id
from mode_type
inner join {{ ref('skill_types') }} as skill_types
    on skill_types.type_name = mode_type.type_name
