-- A posting should never have both an annual and an hourly average salary
-- populated at once — salary_rate indicates exactly one basis per posting.
-- Verified empirically against all 785,741 rows before writing this test
-- (see scripts/explore_raw_jobs.py): salary_year_avg and salary_hour_avg
-- are never both non-null on the same row, regardless of salary_rate value.
-- This test fails (returns rows) if that invariant is ever violated.

select
    job_id,
    salary_year_avg,
    salary_hour_avg
from {{ ref('jobs') }}
where salary_year_avg is not null
  and salary_hour_avg is not null
