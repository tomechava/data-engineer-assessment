with split_types as (

    -- job_schedule_type packs combinations like "Full-time and Part-time" or
    -- "Full-time, Contractor, and Temp work" — normalize both separator
    -- patterns to a plain comma list, then split into one row per type.
    select
        trim(
            regexp_split_to_table(
                replace(replace(job_schedule_type, ', and ', ', '), ' and ', ', '),
                ','
            )
        ) as type_name
    from {{ ref('stg_jobs') }}
    where job_schedule_type is not null

),

translated as (

    -- Kontraktor / Pekerjaan tetap are the same schedule types in Indonesian.
    -- Unified here so they don't fragment Contractor / Full-time into separate
    -- rows (see PLAN.md section 4.7).
    select distinct
        case type_name
            when 'Kontraktor' then 'Contractor'
            when 'Pekerjaan tetap' then 'Full-time'
            else type_name
        end as type_name
    from split_types

)

select
    row_number() over (order by type_name) as schedule_type_id,
    type_name
from translated
