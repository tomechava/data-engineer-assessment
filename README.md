# Data Engineer Technical Assessment

Pipeline that transforms `data_jobs.csv` into a normalized (3NF) relational model in PostgreSQL, using Python for ingestion and dbt for transformation.

## Architecture

```
data_jobs.csv
    -> Python ingestion (src/ingestion) -> raw_jobs (JSONB columns for skills)
    -> dbt staging (stg_jobs)           -> cleaned, typed, single wide table
    -> dbt marts (10 tables)            -> normalized 3NF model
    -> PostgreSQL (Docker Compose)
```

## Design Decisions

- **Python handles ingestion, dbt handles transformation.** The skills columns don't come in as clean JSON, so they need actual Python parsing before anything else can happen. But once that data is sitting in Postgres, the rest of the job is joins, deduplication, and building keys, and dbt is just a better tool for that than writing more Python. It also gives us tests and lineage tracking for free.

- **Ingestion always does a full reload, never an incremental one.** The CSV is a fixed snapshot, not something that gets new rows added to it over time, so there's nothing to be incremental about. Every run truncates the raw table first and reloads everything from scratch. That keeps the pipeline simple and means it can always be run again from zero without needing any cleanup first.

- **The 3NF model landed on 10 tables.** Companies, locations, platforms, salary rates, schedule types, skill types, skills, and jobs, plus two bridge tables to handle the many-to-many relationships around skills and schedule types. A few of those calls took some real thought:

  - Schedule type often shows up as a combined value, something like "Full-time and Part-time" in one field. Instead of treating every combination as its own category, it gets split apart and resolved through a bridge table, same approach as skills. That way you can actually query for one schedule type at a time instead of matching against long combined strings.

  - Some skills get tagged under more than one category depending on the posting, so the same skill isn't always consistent. Rather than deal with that, each skill just gets assigned whichever category shows up most often for it across the whole dataset, and that's the one it keeps.

  - Locations are too messy to reliably break into city and state. Trying to parse that would mean guessing, and guessing wrong on location data isn't worth the risk. So it just keeps the location text as it came in, alongside the country, which the source already worked out.

  - There were two separate columns describing a job's skills, and it turned out one was always just a reshaped version of the other. Rather than build logic to keep both in sync, only one of them actually gets used downstream.

- **Postgres runs through Docker Compose**, which is what the assessment asks for, and everything needed to connect to it comes from environment variables, so there's nothing sensitive sitting in the code itself. It was actually validated against Neon (managed Postgres) instead, since this machine can't run WSL2/Docker Desktop. That's also the reason the orchestration bonus was skipped in favor of `scripts/run_pipeline.py`.

Dependencies are managed with uv: fast installs, a deterministic lockfile, and a `requirements.txt` export so the project still works for anyone not using uv.

## Repo Structure

```
schema.sql                  # 3NF DDL (raw_jobs + normalized model)
docker-compose.yml          # local PostgreSQL
docs/erd.dbml, erd.png       # entity-relationship diagram
src/
  config.py                  # env vars + logging
  ingestion/
    parsing.py                # pure functions: skill/type parsing
    load_raw.py                # CSV -> raw_jobs
dbt/
  dbt_project.yml
  profiles.yml                # env_var()-based connection, no literal credentials
  models/
    staging/stg_jobs.sql       # cleaned, typed staging model
    marts/                     # the 10 normalized tables
  tests/                       # custom data test
tests/
  test_parsing.py              # pytest unit tests
scripts/
  run_pipeline.py               # orchestrates ingestion -> dbt run -> dbt test
```

## Setup & Execution

1. Copy `.env.example` to `.env` (defaults already match `docker-compose.yml`).
2. Start Postgres:
   ```
   docker compose up -d
   ```
3. Install dependencies:
   ```
   uv sync
   ```
   (or `pip install -r requirements.txt` without uv)
4. Run the full pipeline:
   ```
   uv run python -m scripts.run_pipeline
   ```
   This loads the CSV into `raw_jobs`, runs all dbt models, and runs all dbt tests.

To run ingestion or dbt steps individually:
```
uv run python -m src.ingestion.load_raw
cd dbt
uv run dbt run --profiles-dir .
uv run dbt test --profiles-dir .
```

## Testing

**Unit tests** (parsing logic, `src/ingestion/parsing.py`):
```
uv run pytest -v
```

**Data quality tests** (46 dbt tests: `not_null`, `unique`, `relationships`, `accepted_values`, plus one custom business rule):
```
cd dbt
uv run dbt test --profiles-dir .
```

## Bonus: Conceptual OLAP Design

This is a conceptual star schema for BI reporting, sitting on top of the 3NF model rather than replacing it.

- **Fact table** would be job postings, one row per posting, same grain as the `jobs` table already has.

- **Dimensions** would be company, location, platform, and schedule type, plus a date dimension built from the posting date, since that's the standard way to support time-based reporting in a star schema.

- **Measures** would be the two salary averages, plus posting counts, which don't need their own column since they just come from counting rows on the fact table.

- **Skills are still many-to-many**, so they'd need the same kind of bridge table used in the 3NF model, connecting postings to a skills dimension. The one thing to be careful about is that joining through that bridge can multiply rows, so posting counts should always come from the fact table directly rather than through the skills join, or the numbers come out inflated.

- **The three boolean flags** (remote, no-degree-required, health insurance) don't need to sit on the fact table as separate columns. Since there are only a handful of possible combinations between them, they'd fit better as a single small dimension covering every combination, which keeps the fact table narrower without losing anything.
