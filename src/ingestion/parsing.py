import ast
import logging

logger = logging.getLogger("data_pipeline")


def parse_skill_list(raw: object) -> list[str]:
    """Parse a job_skills cell (Python-literal string, e.g. "['python', 'sql']") into a list."""
    if not isinstance(raw, str):
        return []

    try:
        parsed = ast.literal_eval(raw)
    except (ValueError, SyntaxError):
        logger.warning("Could not parse job_skills value: %r", raw)
        return []

    if not isinstance(parsed, list):
        logger.warning("Parsed job_skills is not a list: %r", raw)
        return []

    return parsed


def parse_skill_type_dict(raw: object) -> dict[str, list[str]]:
    """Parse a job_type_skills cell (Python-literal string, e.g. "{'programming': ['python']}") into a dict."""
    if not isinstance(raw, str):
        return {}

    try:
        parsed = ast.literal_eval(raw)
    except (ValueError, SyntaxError):
        logger.warning("Could not parse job_type_skills value: %r", raw)
        return {}

    if not isinstance(parsed, dict):
        logger.warning("Parsed job_type_skills is not a dict: %r", raw)
        return {}

    return parsed
