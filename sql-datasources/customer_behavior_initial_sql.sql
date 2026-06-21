-- ─────────────────────────────────────────────────────────────────
-- Tableau Custom SQL — Customer Behavior Analysis
-- Connection: AWS Redshift (live, cluster: analytics-prod)
-- Schema: analytics_gold
-- ─────────────────────────────────────────────────────────────────

-- Custom Initial SQL
SET enable_result_cache_for_session TO true;
SET query_group TO 'tableau_customer_analytics';


-- ─────────────────────────────────────────────────────────────────
-- MAIN CUSTOM SQL
-- ─────────────────────────────────────────────────────────────────

WITH customer_orders AS (
    SELECT
        o.order_id,
        o.customer_id,
        o.order_date,
        o.order_status,
        o.channel,
        o.promo_code,
        o.gross_revenue,
        o.discount_amount,
        o.net_revenue,
        o.return_flag,
        o.return_amount,
        -- First order date per customer
        MIN(o.order_date) OVER (PARTITION BY o.customer_id)    AS first_order_date,
        -- Order sequence number
        ROW_NUMBER() OVER (
            PARTITION BY o.customer_id ORDER BY o.order_date
        )                                                       AS order_sequence,
        -- Days since previous order
        LAG(o.order_date) OVER (
            PARTITION BY o.customer_id ORDER BY o.order_date
        )                                                       AS prev_order_date
    FROM analytics_gold.fct_orders o
    WHERE o.order_date >= DATEADD(month, -24, GETDATE())
      AND o.order_status NOT IN ('CANCELLED', 'FRAUD')
),

customer_profile AS (
    SELECT
        c.customer_id,
        c.first_name || ' ' || c.last_name     AS customer_name,
        c.email,
        c.gender,
        c.age_band,
        c.city,
        c.state,
        c.country,
        c.acquisition_channel,
        c.loyalty_tier,
        c.is_email_subscriber,
        c.is_push_subscriber,
        -- Lifetime value
        SUM(co.net_revenue)                     AS lifetime_revenue,
        COUNT(DISTINCT co.order_id)             AS total_orders,
        MIN(co.first_order_date)                AS first_order_date,
        MAX(co.order_date)                      AS last_order_date,
        DATEDIFF(
            day,
            MIN(co.first_order_date),
            MAX(co.order_date)
        )                                       AS customer_tenure_days,
        AVG(co.net_revenue)                     AS avg_order_value,
        SUM(co.return_amount)                   AS total_returns,
        -- Recency (days since last order)
        DATEDIFF(day, MAX(co.order_date), GETDATE()) AS recency_days,
        -- RFM Score (simplified)
        CASE
            WHEN DATEDIFF(day, MAX(co.order_date), GETDATE()) <= 30 THEN 5
            WHEN DATEDIFF(day, MAX(co.order_date), GETDATE()) <= 60 THEN 4
            WHEN DATEDIFF(day, MAX(co.order_date), GETDATE()) <= 90 THEN 3
            WHEN DATEDIFF(day, MAX(co.order_date), GETDATE()) <= 180 THEN 2
            ELSE 1
        END                                     AS recency_score
    FROM analytics_gold.dim_customers c
    JOIN customer_orders co ON c.customer_id = co.customer_id
    GROUP BY 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12
),

session_events AS (
    SELECT
        se.session_id,
        se.customer_id,
        se.session_date,
        se.channel,
        se.device_type,
        se.traffic_source,
        se.landing_page,
        COUNT(se.event_id)                      AS events_in_session,
        SUM(CASE WHEN se.event_type = 'product_view' THEN 1 ELSE 0 END) AS product_views,
        SUM(CASE WHEN se.event_type = 'add_to_cart'  THEN 1 ELSE 0 END) AS add_to_carts,
        SUM(CASE WHEN se.event_type = 'checkout_start' THEN 1 ELSE 0 END) AS checkout_starts,
        SUM(CASE WHEN se.event_type = 'purchase'     THEN 1 ELSE 0 END) AS purchases,
        MAX(se.session_duration_seconds)        AS session_duration_seconds,
        MAX(se.bounce_flag)                     AS bounced
    FROM analytics_gold.fct_session_events se
    WHERE se.session_date >= DATEADD(month, -3, GETDATE())
    GROUP BY 1, 2, 3, 4, 5, 6, 7
)

SELECT
    cp.*,
    co.order_id,
    co.order_date,
    co.channel                   AS order_channel,
    co.promo_code,
    co.gross_revenue,
    co.discount_amount,
    co.net_revenue,
    co.return_flag,
    co.order_sequence,
    DATEDIFF(day, co.prev_order_date, co.order_date) AS days_between_orders,
    DATETRUNC('month', cp.first_order_date)          AS acquisition_cohort,
    DATEDIFF(
        'month',
        DATETRUNC('month', cp.first_order_date),
        DATETRUNC('month', co.order_date)
    )                                                 AS months_since_acquisition,
    -- Session data (most recent session before order)
    se.session_id,
    se.device_type,
    se.traffic_source,
    se.product_views,
    se.add_to_carts,
    se.session_duration_seconds,
    se.bounced
FROM customer_profile     cp
JOIN customer_orders      co ON cp.customer_id = co.customer_id
LEFT JOIN session_events  se ON cp.customer_id = se.customer_id
    AND se.session_date = co.order_date
WHERE co.order_date >= DATEADD(month, -13, GETDATE())
