-- Project: E-commerce Product Analytics
-- Analysis: Customer Cohort and Retention Analysis
-- Dataset: Google Analytics 4 Public E-commerce Sample
-- Purpose: Measure monthly user retention by first observed activity month.
WITH user_first_seen AS (
    SELECT
        user_pseudo_id,
        MIN(
            PARSE_DATE('%Y%m%d', event_date)
        ) AS first_seen_date
    FROM
        `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
    WHERE
        _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
        AND user_pseudo_id IS NOT NULL
    GROUP BY
        user_pseudo_id
),

user_monthly_activity AS (
    SELECT DISTINCT
        user_pseudo_id,
        DATE_TRUNC(
            PARSE_DATE('%Y%m%d', event_date),
            MONTH
        ) AS activity_month
    FROM
        `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
    WHERE
        _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
        AND user_pseudo_id IS NOT NULL
),

cohort_activity AS (
    SELECT
        f.user_pseudo_id,
        DATE_TRUNC(f.first_seen_date, MONTH) AS cohort_month,
        a.activity_month,
        DATE_DIFF(
            a.activity_month,
            DATE_TRUNC(f.first_seen_date, MONTH),
            MONTH
        ) AS month_number
    FROM user_first_seen f
    JOIN user_monthly_activity a
        ON f.user_pseudo_id = a.user_pseudo_id
    WHERE a.activity_month >= DATE_TRUNC(f.first_seen_date, MONTH)
),

cohort_sizes AS (
    SELECT
        cohort_month,
        COUNT(DISTINCT user_pseudo_id) AS cohort_size
    FROM cohort_activity
    WHERE month_number = 0
    GROUP BY cohort_month
)

SELECT
    FORMAT_DATE('%Y-%m', c.cohort_month) AS cohort_month,
    c.month_number,
    COUNT(DISTINCT c.user_pseudo_id) AS active_users,
    s.cohort_size,
    ROUND(
        SAFE_DIVIDE(
            COUNT(DISTINCT c.user_pseudo_id),
            s.cohort_size
        ) * 100,
        2
    ) AS retention_rate_pct

FROM cohort_activity c
JOIN cohort_sizes s
    ON c.cohort_month = s.cohort_month

GROUP BY
    c.cohort_month,
    c.month_number,
    s.cohort_size

ORDER BY
    c.cohort_month,
    c.month_number;
