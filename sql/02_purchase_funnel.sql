-- ============================================================
-- 02_purchase_funnel.sql
-- Reproduces the Python purchase funnel (1 / 2 / 3-4 / 5-9 / 10+
-- orders) independently in SQL for validation.
-- ============================================================

-- Q1: Funnel stage counts
-- Expected: 1623 / 944 / 1150 / 1187 / 974
WITH customer_orders AS (
    SELECT o.customer_id, COUNT(DISTINCT oi.invoice) AS order_count
    FROM order_items oi
    JOIN orders o ON oi.invoice = o.invoice
    WHERE oi.is_valid_purchase = TRUE
    GROUP BY o.customer_id
),
staged AS (
    SELECT customer_id, order_count,
        CASE
            WHEN order_count = 1 THEN '1 - One-time'
            WHEN order_count = 2 THEN '2 - Second-time'
            WHEN order_count BETWEEN 3 AND 4 THEN '3 - Repeat (3-4)'
            WHEN order_count BETWEEN 5 AND 9 THEN '4 - Frequent (5-9)'
            ELSE '5 - Loyal (10+)'
        END AS funnel_stage
    FROM customer_orders
)
SELECT funnel_stage, COUNT(*) AS customers,
    ROUND(COUNT(*)::NUMERIC / SUM(COUNT(*)) OVER () * 100, 2) AS pct_of_base
FROM staged
GROUP BY funnel_stage
ORDER BY funnel_stage;


-- Q2: Stage-to-stage progression (correct denominator: full base)
-- Expected: 100 / 72.39 / 56.33 / 36.76 / 16.57
WITH customer_orders AS (
    SELECT o.customer_id, COUNT(DISTINCT oi.invoice) AS order_count
    FROM order_items oi
    JOIN orders o ON oi.invoice = o.invoice
    WHERE oi.is_valid_purchase = TRUE
    GROUP BY o.customer_id
)
SELECT t.min_orders,
    COUNT(*) FILTER (WHERE co.order_count >= t.min_orders) AS customers_reaching,
    ROUND(COUNT(*) FILTER (WHERE co.order_count >= t.min_orders)::NUMERIC
        / (SELECT COUNT(*) FROM customer_orders) * 100, 2) AS pct_of_total_base
FROM customer_orders co
CROSS JOIN (VALUES (1), (2), (3), (5), (10)) AS t(min_orders)
GROUP BY t.min_orders
ORDER BY t.min_orders;


-- Q3: Revenue by funnel stage (new finding, no prior Python number)
WITH customer_orders AS (
    SELECT o.customer_id,
        COUNT(DISTINCT oi.invoice) AS order_count,
        SUM(oi.line_revenue)       AS customer_revenue
    FROM order_items oi
    JOIN orders o ON oi.invoice = o.invoice
    WHERE oi.is_valid_purchase = TRUE
    GROUP BY o.customer_id
),
staged AS (
    SELECT *,
        CASE
            WHEN order_count = 1 THEN '1 - One-time'
            WHEN order_count = 2 THEN '2 - Second-time'
            WHEN order_count BETWEEN 3 AND 4 THEN '3 - Repeat (3-4)'
            WHEN order_count BETWEEN 5 AND 9 THEN '4 - Frequent (5-9)'
            ELSE '5 - Loyal (10+)'
        END AS funnel_stage
    FROM customer_orders
)
SELECT funnel_stage, COUNT(*) AS customers, SUM(customer_revenue) AS stage_revenue,
    ROUND(SUM(customer_revenue) / SUM(SUM(customer_revenue)) OVER () * 100, 2) AS pct_of_total_revenue
FROM staged
GROUP BY funnel_stage
ORDER BY funnel_stage;