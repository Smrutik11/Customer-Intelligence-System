-- ============================================================
-- 05_customer_value.sql
-- Observed customer value only — no predictive LTV, no forecasting.
-- ============================================================

-- Q1: Observed lifetime + revenue per active month
-- Expected: exactly 1623 customers with observed_lifetime_days = 0
-- (matches the one-time purchaser count from the funnel)
WITH customer_value AS (
    SELECT o.customer_id,
        COUNT(DISTINCT oi.invoice) AS order_count,
        SUM(oi.line_revenue) AS total_revenue,
        COUNT(DISTINCT DATE_TRUNC('month', o.invoice_date)) AS active_months
    FROM order_items oi
    JOIN orders o ON oi.invoice = o.invoice
    WHERE oi.is_valid_purchase = TRUE
    GROUP BY o.customer_id
)
SELECT
    COUNT(*) FILTER (WHERE order_count = 1) AS one_time_purchasers,
    ROUND(AVG(total_revenue / active_months), 2) AS avg_revenue_per_active_month
FROM customer_value;


-- Q2: Revenue concentration — top 10% of customers by revenue
-- Expected: ~63.93%
WITH customer_revenue AS (
    SELECT o.customer_id, SUM(oi.line_revenue) AS total_revenue
    FROM order_items oi
    JOIN orders o ON oi.invoice = o.invoice
    WHERE oi.is_valid_purchase = TRUE
    GROUP BY o.customer_id
),
ranked AS (
    SELECT *, NTILE(10) OVER (ORDER BY total_revenue DESC) AS decile
    FROM customer_revenue
)
SELECT
    ROUND(SUM(total_revenue) FILTER (WHERE decile = 1) / SUM(total_revenue) * 100, 2) AS top10_pct_revenue_share
FROM ranked;


-- Q3: Observed lifetime by funnel stage (new finding)
-- No prior Python number — read as a genuine result
WITH customer_value AS (
    SELECT o.customer_id,
        COUNT(DISTINCT oi.invoice) AS order_count,
        (MAX(o.invoice_date)::DATE - MIN(o.invoice_date)::DATE) AS observed_lifetime_days
    FROM order_items oi
    JOIN orders o ON oi.invoice = o.invoice
    WHERE oi.is_valid_purchase = TRUE
    GROUP BY o.customer_id
)
SELECT
    CASE
        WHEN order_count = 1 THEN '1 - One-time'
        WHEN order_count = 2 THEN '2 - Second-time'
        WHEN order_count BETWEEN 3 AND 4 THEN '3 - Repeat (3-4)'
        WHEN order_count BETWEEN 5 AND 9 THEN '4 - Frequent (5-9)'
        ELSE '5 - Loyal (10+)'
    END AS funnel_stage,
    ROUND(AVG(observed_lifetime_days), 1) AS avg_observed_lifetime_days
FROM customer_value
GROUP BY funnel_stage
ORDER BY funnel_stage;