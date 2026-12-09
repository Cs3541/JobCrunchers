#!/usr/bin/env python3
import csv
import re
import sqlite3
import sys

HOURS_PER_YEAR = 2080  # 40 h/week * 52 weeks, used to annualize hourly pay


# ---------- helpers ----------

def read_csv(path):
    """Yield (line_number, row_dict) with keys stripped; detects comma vs tab."""
    with open(path, newline="", encoding="utf-8-sig") as f:
        first = f.readline()
        f.seek(0)
        delimiter = "\t" if first.count("\t") > first.count(",") else ","
        reader = csv.DictReader(f, delimiter=delimiter)
        reader.fieldnames = [h.strip() for h in reader.fieldnames]
        for line_no, row in enumerate(reader, start=2):
            yield line_no, {k: (v.strip() if isinstance(v, str) else v) for k, v in row.items()}


def blank_to_none(value):
    return None if value is None or value == "" else value


def to_int(value):
    value = blank_to_none(value)
    return None if value is None else int(float(value.replace(",", "")))


def to_float(value):
    value = blank_to_none(value)
    return None if value is None else float(value.replace(",", ""))


_MONEY = re.compile(r"\$?\s*([\d,]+(?:\.\d+)?)\s*([KkMm])?")


def parse_salary(raw):
    """
    '$68K - $94K (Glassdoor est.)'         -> (68000, 94000, 1)
    '$85K (Employer est.)'                 -> (85000, 85000, 0)
    '$25.00 - $30.00 Per Hour (Employer est.)' -> (52000, 62400, 0)
    Returns (min, max, is_glassdoor_estimate).
    """
    raw = blank_to_none(raw)
    if raw is None:
        return None, None, 0
    lower = raw.lower()
    is_estimate = 1 if "glassdoor" in lower else 0

    amounts = []
    for number, suffix in _MONEY.findall(raw):
        amount = float(number.replace(",", ""))
        if suffix and suffix.lower() == "k":
            amount *= 1_000
        elif suffix and suffix.lower() == "m":
            amount *= 1_000_000
        amounts.append(amount)
    if not amounts:
        return None, None, is_estimate

    if "hour" in lower:
        amounts = [a * HOURS_PER_YEAR for a in amounts]

    lo, hi = min(amounts), max(amounts)
    return round(lo), round(hi), is_estimate


def parse_location(raw):
    """'Manassas, VA' -> ('Manassas', 'VA'); 'Remote' -> (None, None)."""
    raw = blank_to_none(raw)
    if raw is None or "," not in raw:
        return None, None
    city, state = (part.strip() for part in raw.rsplit(",", 1))
    return city or None, state or None


# ---------- row builders ----------

def future_jobs_row(r):
    return (
        r["job_title"], r["country"], r["experience_level"], r["education_level"],
        to_int(r["year"]), to_float(r["salary"]), to_float(r["ai_risk_score"]),
        r["primary_skill"], to_int(r["skill_demand_score"]), to_int(r["job_openings"]),
        to_int(r["job_survival_class"]), r["salary_bucket"], r["ai_risk_category"],
    )


FUTURE_JOBS_INSERT = """
INSERT INTO future_jobs (job_title, country, experience_level, education_level, year, salary,
                         ai_risk_score, primary_skill, skill_demand_score, job_openings,
                         job_survival_class, salary_bucket, ai_risk_category)
VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
"""


def salaries_row(r):
    city, state = parse_location(r.get("Location"))
    sal_min, sal_max, is_est = parse_salary(r.get("Salary"))
    return (
        r["Company"], to_float(r.get("Company Score")), r["Job Title"],
        blank_to_none(r.get("Location")), city, state,
        blank_to_none(r.get("Date")), blank_to_none(r.get("Salary")),
        sal_min, sal_max, is_est,
    )


SALARIES_INSERT = """
INSERT INTO salaries (company, company_score, job_title, location, city, state,
                      date_raw, salary_raw, salary_min, salary_max, salary_is_estimate)
VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
"""


# ---------- loader ----------

def load(conn, table, path, build_row, insert_sql):
    exists = conn.execute(
        "SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = ?", (table,)
    ).fetchone()
    if not exists:
        sys.exit(f"error: table '{table}' does not exist in the database; create it first")

    inserted, errors = 0, []
    for line_no, raw in read_csv(path):
        try:
            conn.execute(insert_sql, build_row(raw))
            inserted += 1
        except (KeyError, ValueError, sqlite3.IntegrityError) as exc:
            errors.append((line_no, f"{type(exc).__name__}: {exc}"))
    conn.commit()

    print(f"{table}: inserted {inserted} rows, skipped {len(errors)}")
    for line_no, msg in errors[:20]:
        print(f"  line {line_no}: {msg}")
    if len(errors) > 20:
        print(f"  ... and {len(errors) - 20} more")
    return inserted, errors


def main():
    p = argparse.ArgumentParser(description="Load job CSVs into SQLite.")
    p.add_argument("--future-jobs", help="path to the future_jobs CSV")
    p.add_argument("--salaries", help="path to the salaries CSV")
    p.add_argument("--db", default="jobs.db", help="SQLite database file (default: jobs.db)")
    args = p.parse_args()

    if not args.future_jobs and not args.salaries:
        p.error("give --future-jobs and/or --salaries")

    conn = sqlite3.connect(args.db)
    try:
        if args.future_jobs:
            load(conn, "future_jobs", args.future_jobs, future_jobs_row, FUTURE_JOBS_INSERT)
        if args.salaries:
            load(conn, "salaries", args.salaries, salaries_row, SALARIES_INSERT)
    finally:
        conn.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
