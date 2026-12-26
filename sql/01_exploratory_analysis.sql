
-- Project: E-commerce Product Analytics
-- Analysis: Exploratory Event Analysis
-- Dataset: Google Analytics 4 Public E-commerce Sample
-- Purpose: Understand event volume and user activity.

SELECT
    event_name,
    COUNT(*) AS total_events,
    COUNT(DISTINCT user_pseudo_id) AS unique_users
FROM
    `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
GROUP BY
    event_name
ORDER BY
    total_events DESC;
