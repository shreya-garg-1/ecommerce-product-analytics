
-- Project: E-commerce Product Analytics
-- Analysis: Sequential Conversion Funnel
-- Dataset: Google Analytics 4 Public E-commerce Sample
-- Purpose: Measure session progression through the purchase journey.

WITH raw_events AS (
    SELECT
        user_pseudo_id,
        (
            SELECT value.int_value
            FROM UNNEST(event_params)
            WHERE key = 'ga_session_id'
        ) AS ga_session_id,
        event_name,
        event_timestamp
    FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
    WHERE event_name IN (
        'view_item',
        'add_to_cart',
        'begin_checkout',
        'add_shipping_info',
        'add_payment_info',
        'purchase'
    )
),

session_events AS (
    SELECT
        user_pseudo_id,
        ga_session_id,
        ARRAY_AGG(
            STRUCT(event_name, event_timestamp)
            ORDER BY event_timestamp
        ) AS events
    FROM raw_events
    WHERE user_pseudo_id IS NOT NULL
      AND ga_session_id IS NOT NULL
    GROUP BY user_pseudo_id, ga_session_id
),

stage1 AS (
    SELECT
        *,
        (
            SELECT MIN(e.event_timestamp)
            FROM UNNEST(events) AS e
            WHERE e.event_name = 'view_item'
        ) AS view_item_ts
    FROM session_events
),

stage2 AS (
    SELECT
        *,
        (
            SELECT MIN(e.event_timestamp)
            FROM UNNEST(events) AS e
            WHERE e.event_name = 'add_to_cart'
              AND e.event_timestamp > view_item_ts
        ) AS add_to_cart_ts
    FROM stage1
),

stage3 AS (
    SELECT
        *,
        (
            SELECT MIN(e.event_timestamp)
            FROM UNNEST(events) AS e
            WHERE e.event_name = 'begin_checkout'
              AND e.event_timestamp > add_to_cart_ts
        ) AS checkout_ts
    FROM stage2
),

stage4 AS (
    SELECT
        *,
        (
            SELECT MIN(e.event_timestamp)
            FROM UNNEST(events) AS e
            WHERE e.event_name = 'add_shipping_info'
              AND e.event_timestamp > checkout_ts
        ) AS shipping_ts
    FROM stage3
),

stage5 AS (
    SELECT
        *,
        (
            SELECT MIN(e.event_timestamp)
            FROM UNNEST(events) AS e
            WHERE e.event_name = 'add_payment_info'
              AND e.event_timestamp > shipping_ts
        ) AS payment_ts
    FROM stage4
),

final_funnel AS (
    SELECT
        *,
        (
            SELECT MIN(e.event_timestamp)
            FROM UNNEST(events) AS e
            WHERE e.event_name = 'purchase'
              AND e.event_timestamp > payment_ts
        ) AS purchase_ts
    FROM stage5
)

SELECT
    COUNTIF(view_item_ts IS NOT NULL) AS product_view_sessions,
    COUNTIF(add_to_cart_ts IS NOT NULL) AS add_to_cart_sessions,
    COUNTIF(checkout_ts IS NOT NULL) AS checkout_sessions,
    COUNTIF(shipping_ts IS NOT NULL) AS shipping_sessions,
    COUNTIF(payment_ts IS NOT NULL) AS payment_sessions,
    COUNTIF(purchase_ts IS NOT NULL) AS purchase_sessions,

    ROUND(
        SAFE_DIVIDE(
            COUNTIF(add_to_cart_ts IS NOT NULL),
            COUNTIF(view_item_ts IS NOT NULL)
        ) * 100, 2
    ) AS view_to_cart_conversion_pct,

    ROUND(
        SAFE_DIVIDE(
            COUNTIF(checkout_ts IS NOT NULL),
            COUNTIF(add_to_cart_ts IS NOT NULL)
        ) * 100, 2
    ) AS cart_to_checkout_conversion_pct,

    ROUND(
        SAFE_DIVIDE(
            COUNTIF(purchase_ts IS NOT NULL),
            COUNTIF(view_item_ts IS NOT NULL)
        ) * 100, 2
    ) AS view_to_purchase_conversion_pct

FROM final_funnel;
