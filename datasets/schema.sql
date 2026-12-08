CREATE TABLE future_jobs (
    id                  INTEGER PRIMARY KEY AUTOINCREMENT,
    job_title           TEXT    NOT NULL,
    country             TEXT    NOT NULL,
    experience_level    TEXT    NOT NULL
        CHECK (experience_level IN ('Entry', 'Mid', 'Senior', 'Lead', 'Executive')),
    education_level     TEXT    NOT NULL
        CHECK (education_level IN ('High School', 'Diploma', 'Bachelor', 'Master', 'PhD')),
    year                INTEGER NOT NULL CHECK (year BETWEEN 2000 AND 2100),
    salary              REAL    NOT NULL CHECK (salary >= 0),
    ai_risk_score       REAL    NOT NULL CHECK (ai_risk_score BETWEEN 0 AND 1),
    primary_skill       TEXT    NOT NULL,
    skill_demand_score  INTEGER NOT NULL CHECK (skill_demand_score BETWEEN 0 AND 100),
    job_openings        INTEGER NOT NULL CHECK (job_openings >= 0),
    job_survival_class  INTEGER NOT NULL,
    salary_bucket       TEXT    NOT NULL CHECK (salary_bucket IN ('Low', 'Medium', 'High')),
    ai_risk_category    TEXT    NOT NULL
        CHECK (ai_risk_category IN ('Low Risk', 'Medium Risk', 'High Risk'))
) STRICT;

CREATE INDEX idx_future_jobs_title_year ON future_jobs (job_title, year);
CREATE INDEX idx_future_jobs_country    ON future_jobs (country);
CREATE INDEX idx_future_jobs_risk_cat   ON future_jobs (ai_risk_category);

CREATE TABLE salaries (
    id                 INTEGER PRIMARY KEY AUTOINCREMENT,
    company            TEXT    NOT NULL,
    company_score      REAL    CHECK (company_score BETWEEN 0 AND 5),
    job_title          TEXT    NOT NULL,
    location           TEXT,                 -- raw: 'Manassas, VA'
    city               TEXT,                 -- 'Manassas'
    state              TEXT,                 -- 'VA'
    date_raw           TEXT,                 -- raw: '8d'
    salary_raw         TEXT,                 -- raw: '$68K - $94K (Glassdoor est.)'
    salary_min         INTEGER CHECK (salary_min >= 0),             -- 68000
    salary_max         INTEGER CHECK (salary_max >= salary_min),    -- 94000
    salary_is_estimate INTEGER NOT NULL DEFAULT 0 CHECK (salary_is_estimate IN (0, 1))
) STRICT;

CREATE INDEX idx_salaries_title   ON salaries (job_title);
CREATE INDEX idx_salaries_company ON salaries (company);
CREATE INDEX idx_salaries_state   ON salaries (state);
