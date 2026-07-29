with job_type_pairs as (

    -- same split + translation logic as schedule_types.sql, but keeping the
    -- job_id so each individual type can be linked back to its posting
    select
        stg.row_id as job_id,
        case trim(x.type_name)
            when 'Kontraktor' then 'Contractor'
            when 'Pekerjaan tetap' then 'Full-time'
            else trim(x.type_name)
        end as type_name
    from
        {{ ref('stg_jobs') }} as stg,
        regexp_split_to_table(
            replace(replace(stg.job_schedule_type, ', and ', ', '), ' and ', ', '),
            ','
        ) as x(type_name)
    where stg.job_schedule_type is not null

)

select distinct
    job_type_pairs.job_id,
    schedule_types.schedule_type_id
from job_type_pairs
inner join {{ ref('schedule_types') }} as schedule_types
    on schedule_types.type_name = job_type_pairs.type_name
