from pathlib import Path

import pandas as pd
from sqlalchemy import create_engine, text
from sqlalchemy.dialects.postgresql import JSONB

from src.config import DATABASE_URL, logger
from src.ingestion.parsing import parse_skill_list, parse_skill_type_dict

CSV_PATH = Path("data/data_jobs.csv")
CSV_READ_CHUNK_SIZE = 20_000
SQL_INSERT_CHUNK_SIZE = 1_000

CREATE_RAW_TABLE_SQL = """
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
"""

COLUMN_ORDER = [
    "job_title_short",
    "job_title",
    "job_location",
    "job_via",
    "job_schedule_type",
    "job_work_from_home",
    "search_location",
    "job_posted_date",
    "job_no_degree_mention",
    "job_health_insurance",
    "job_country",
    "salary_rate",
    "salary_year_avg",
    "salary_hour_avg",
    "company_name",
    "job_skills",
    "job_type_skills",
]


def load_raw_jobs(csv_path: Path = CSV_PATH) -> int:
    engine_url = DATABASE_URL.replace("postgresql://", "postgresql+psycopg://", 1)
    engine = create_engine(engine_url)

    with engine.begin() as conn:
        conn.execute(text(CREATE_RAW_TABLE_SQL))
        # data_jobs.csv is a full static snapshot, not an incremental feed, so
        # each run reloads everything from scratch (full refresh) rather than
        # appending on top of a previous run.
        conn.execute(text("TRUNCATE TABLE raw_jobs RESTART IDENTITY;"))

    total_rows = 0
    for chunk_num, chunk in enumerate(pd.read_csv(csv_path, chunksize=CSV_READ_CHUNK_SIZE), start=1):
        chunk["job_skills"] = chunk["job_skills"].apply(parse_skill_list)
        chunk["job_type_skills"] = chunk["job_type_skills"].apply(parse_skill_type_dict)
        chunk["job_posted_date"] = pd.to_datetime(chunk["job_posted_date"])

        chunk = chunk[COLUMN_ORDER]

        chunk.to_sql(
            "raw_jobs",
            engine,
            if_exists="append",
            index=False,
            method="multi",
            chunksize=SQL_INSERT_CHUNK_SIZE,
            dtype={"job_skills": JSONB, "job_type_skills": JSONB},
        )

        total_rows += len(chunk)
        logger.info("Loaded chunk %d: %d rows (total so far: %d)", chunk_num, len(chunk), total_rows)

    logger.info("Finished loading raw_jobs: %d total rows", total_rows)
    return total_rows


if __name__ == "__main__":
    load_raw_jobs()
