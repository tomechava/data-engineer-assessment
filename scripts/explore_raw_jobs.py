"""One-off exploration of raw_jobs (Neon), run while designing the dbt marts models.

Unlike explore_csv.py (a 5000-row sample read straight from the CSV), this queries
the full 785,741-row table already loaded by src/ingestion/load_raw.py, so it can
confirm or correct assumptions made from the smaller sample.

Findings that shaped the marts models (see PLAN.md section 4.7):
- Nullability of jobs' FK candidates: company_name/job_location/job_via/job_country
  are only null in a handful of rows; salary_rate is null in ~96% of rows (the
  normal case, not the exception); job_posted_date is never null.
- salary_rate has 5 distinct values (day, hour, month, week, year), not just
  year/hour/month as the CSV sample suggested.
- job_schedule_type includes two non-English values ("Kontraktor", "Pekerjaan
  tetap") in addition to the English combinations found in the sample.
"""

import os

import psycopg
from dotenv import load_dotenv

load_dotenv()
conn = psycopg.connect(os.environ["DATABASE_URL"])
cur = conn.cursor()

print("=== NULL COUNTS (full table, 785,741 rows) ===")
cur.execute("""
    SELECT
        COUNT(*) AS total,
        COUNT(*) FILTER (WHERE company_name IS NULL) AS null_company,
        COUNT(*) FILTER (WHERE job_location IS NULL) AS null_location,
        COUNT(*) FILTER (WHERE job_via IS NULL) AS null_platform,
        COUNT(*) FILTER (WHERE salary_rate IS NULL) AS null_salary_rate,
        COUNT(*) FILTER (WHERE job_posted_date IS NULL) AS null_posted_date,
        COUNT(*) FILTER (WHERE job_country IS NULL) AS null_country,
        COUNT(*) FILTER (WHERE job_schedule_type IS NULL) AS null_schedule_type
    FROM raw_jobs;
""")
cols = [d.name for d in cur.description]
row = cur.fetchone()
for c, v in zip(cols, row):
    print(f"{c}: {v}")

print("\n=== DISTINCT salary_rate values ===")
cur.execute("SELECT DISTINCT salary_rate FROM raw_jobs ORDER BY salary_rate;")
for (value,) in cur.fetchall():
    print(value)

print("\n=== DISTINCT job_schedule_type values ===")
cur.execute("SELECT DISTINCT job_schedule_type FROM raw_jobs ORDER BY job_schedule_type;")
for (value,) in cur.fetchall():
    print(value)

cur.close()
conn.close()
