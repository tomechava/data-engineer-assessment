import subprocess
import sys
from pathlib import Path

from src.config import logger
from src.ingestion.load_raw import load_raw_jobs

DBT_PROJECT_DIR = Path("dbt")


def run_dbt_command(*args: str) -> int:
    result = subprocess.run(
        ["uv", "run", "dbt", *args, "--profiles-dir", "."],
        cwd=DBT_PROJECT_DIR,
        check=False,
    )
    return result.returncode


def main() -> None:
    logger.info("=== Step 1/3: loading raw_jobs from data_jobs.csv ===")
    rows_loaded = load_raw_jobs()

    logger.info("=== Step 2/3: running dbt models ===")
    run_returncode = run_dbt_command("run")
    if run_returncode != 0:
        logger.error("dbt run failed (exit code %d) - skipping dbt test", run_returncode)
        sys.exit(run_returncode)

    logger.info("=== Step 3/3: running dbt tests ===")
    test_returncode = run_dbt_command("test")

    logger.info(
        "Pipeline summary: %d rows loaded into raw_jobs, dbt run OK, dbt test %s",
        rows_loaded,
        "OK" if test_returncode == 0 else "FAILED",
    )
    sys.exit(test_returncode)


if __name__ == "__main__":
    main()
