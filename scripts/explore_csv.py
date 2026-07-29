"""One-off exploration of data_jobs.csv, run before designing the 3NF schema.

Findings that shaped src/ingestion/parsing.py and the model design (see PLAN.md):
- job_skills / job_type_skills are Python-literal strings (single quotes), not JSON.
- job_schedule_type packs multiple values into one string (e.g. "Full-time and Part-time").
- ~2% of skills map to more than one skill_type depending on the posting.
- job_location format is inconsistent, so only raw_location + job_country are modeled.
"""

import ast

import pandas as pd

df = pd.read_csv("data/data_jobs.csv", nrows=5000)

print("=== SHAPE ===")
print(df.shape)

print("\n=== DTYPES ===")
print(df.dtypes)

print("\n=== NULLS (top) ===")
print(df.isna().sum().sort_values(ascending=False).head(20))

print("\n=== job_skills sample (raw) ===")
print(df["job_skills"].dropna().head(5).tolist())

print("\n=== job_type_skills sample (raw) ===")
print(df["job_type_skills"].dropna().head(5).tolist())

print("\n=== job_location sample ===")
print(df["job_location"].dropna().head(10).tolist())

print("\n=== job_country sample ===")
print(df["job_country"].dropna().unique()[:15])

print("\n=== job_posted_date sample ===")
print(df["job_posted_date"].dropna().head(5).tolist())

print("\n=== job_via cardinality ===")
print(df["job_via"].nunique(), "unique values")
print(df["job_via"].value_counts().head(10))

print("\n=== job_schedule_type cardinality ===")
print(df["job_schedule_type"].nunique(), "unique values")
print(df["job_schedule_type"].value_counts())

print("\n=== salary_rate cardinality ===")
print(df["salary_rate"].value_counts(dropna=False))

# skill -> type consistency check
print("\n=== skill -> type consistency check ===")
skill_to_types: dict[str, set[str]] = {}
for raw in df["job_type_skills"].dropna():
    try:
        d = ast.literal_eval(raw)
    except (ValueError, SyntaxError):
        continue
    for stype, skills in d.items():
        for s in skills:
            skill_to_types.setdefault(s, set()).add(stype)

inconsistent = {s: t for s, t in skill_to_types.items() if len(t) > 1}
print(f"Total unique skills seen: {len(skill_to_types)}")
print(f"Skills mapped to MORE than one type: {len(inconsistent)}")
if inconsistent:
    print(dict(list(inconsistent.items())[:10]))
