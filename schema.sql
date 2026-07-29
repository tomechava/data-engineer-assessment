-- Data model for data_jobs.csv
-- Phase 1: raw_jobs (staging, mirrors the CSV) + Phase 2: normalized 3NF model

-- Phase 1: destination of the Python ingestion script (src/ingestion/load_raw.py)
CREATE TABLE IF NOT EXISTS raw_jobs (
    row_id SERIAL PRIMARY KEY,
    job_title_short TEXT,
    job_title TEXT,
    job_location TEXT,
    job_via TEXT,
    job_schedule_type TEXT,
    job_work_from_home BOOLEAN,
    search_location TEXT,
    job_posted_date TIMESTAMP,
    job_no_degree_mention BOOLEAN,
    job_health_insurance BOOLEAN,
    job_country TEXT,
    salary_rate TEXT,
    salary_year_avg NUMERIC,
    salary_hour_avg NUMERIC,
    company_name TEXT,
    job_skills JSONB,
    job_type_skills JSONB
);

-- Phase 2: normalized 3NF model (populated by dbt from raw_jobs)

CREATE TABLE IF NOT EXISTS companies (
    company_id SERIAL PRIMARY KEY,
    company_name TEXT NOT NULL UNIQUE
);

CREATE TABLE IF NOT EXISTS locations (
    location_id SERIAL PRIMARY KEY,
    raw_location TEXT NOT NULL,
    country TEXT,
    UNIQUE (raw_location, country)
);

CREATE TABLE IF NOT EXISTS platforms (
    platform_id SERIAL PRIMARY KEY,
    platform_name TEXT NOT NULL UNIQUE
);

CREATE TABLE IF NOT EXISTS schedule_types (
    schedule_type_id SERIAL PRIMARY KEY,
    type_name TEXT NOT NULL UNIQUE
);

CREATE TABLE IF NOT EXISTS salary_rates (
    salary_rate_id SERIAL PRIMARY KEY,
    rate_name TEXT NOT NULL UNIQUE
);

CREATE TABLE IF NOT EXISTS skill_types (
    skill_type_id SERIAL PRIMARY KEY,
    type_name TEXT NOT NULL UNIQUE
);

CREATE TABLE IF NOT EXISTS skills (
    skill_id SERIAL PRIMARY KEY,
    skill_name TEXT NOT NULL UNIQUE,
    skill_type_id INTEGER NOT NULL REFERENCES skill_types (skill_type_id)
);

CREATE TABLE IF NOT EXISTS jobs (
    job_id SERIAL PRIMARY KEY,
    job_title TEXT,
    job_title_short TEXT,
    company_id INTEGER REFERENCES companies (company_id),
    location_id INTEGER REFERENCES locations (location_id),
    platform_id INTEGER REFERENCES platforms (platform_id),
    salary_rate_id INTEGER REFERENCES salary_rates (salary_rate_id),
    job_work_from_home BOOLEAN,
    job_posted_date TIMESTAMP NOT NULL,
    job_no_degree_mention BOOLEAN,
    job_health_insurance BOOLEAN,
    salary_year_avg NUMERIC,
    salary_hour_avg NUMERIC,
    search_location TEXT
);

CREATE TABLE IF NOT EXISTS job_skills (
    job_id INTEGER NOT NULL REFERENCES jobs (job_id) ON DELETE CASCADE,
    skill_id INTEGER NOT NULL REFERENCES skills (skill_id) ON DELETE CASCADE,
    PRIMARY KEY (job_id, skill_id)
);

CREATE TABLE IF NOT EXISTS job_schedule_types (
    job_id INTEGER NOT NULL REFERENCES jobs (job_id) ON DELETE CASCADE,
    schedule_type_id INTEGER NOT NULL REFERENCES schedule_types (schedule_type_id) ON DELETE CASCADE,
    PRIMARY KEY (job_id, schedule_type_id)
);

-- Indexes on FKs (Postgres doesn't create these automatically, unlike PKs)

CREATE INDEX IF NOT EXISTS idx_jobs_company_id ON jobs (company_id);
CREATE INDEX IF NOT EXISTS idx_jobs_location_id ON jobs (location_id);
CREATE INDEX IF NOT EXISTS idx_jobs_platform_id ON jobs (platform_id);
CREATE INDEX IF NOT EXISTS idx_jobs_salary_rate_id ON jobs (salary_rate_id);
CREATE INDEX IF NOT EXISTS idx_skills_skill_type_id ON skills (skill_type_id);
CREATE INDEX IF NOT EXISTS idx_job_skills_skill_id ON job_skills (skill_id);
CREATE INDEX IF NOT EXISTS idx_job_schedule_types_schedule_type_id ON job_schedule_types (schedule_type_id);
