-- ============================================================
-- 01_customer_analysis.sql
-- is_valid_purchase (from Python) is the single filter used
-- throughout — no cancellation/adjustment logic re-derived here.
-- ============================================================

-- Q1: Customer base health check
-- Expected: 5878 customers, 36969 orders, 17743429.178 revenue,
-- 4255 repeat customers, 72.39% repeat rate, ~6.29 avg orders/customer
WITH customer_orders AS (
    SELECT o.customer_id,
           COUNT(DISTINCT oi.invoice) AS order_count,
           SUM(oi.line_revenue)       AS customer_revenue
    FROM order_items oi
    JOIN orders o ON oi.invoice = o.invoice
    WHERE oi.is_valid_purchase = TRUE
    GROUP BY o.customer_id
)
SELECT
    COUNT(*)                                AS distinct_customers,
    SUM(order_count)                        AS distinct_orders,
    SUM(customer_revenue)                   AS total_revenue,
    COUNT(*) FILTER (WHERE order_count > 1) AS repeat_customers,
    ROUND(COUNT(*) FILTER (WHERE order_count > 1)::NUMERIC / COUNT(*) * 100, 2) AS repeat_rate_pct,
    ROUND(AVG(order_count), 2)              AS avg_orders_per_customer
FROM customer_orders;


-- Q2: Top customers by revenue, ranked
-- Expected top row: customer_id 18102, revenue_rank 1
WITH customer_summary AS (
    SELECT o.customer_id,
           COUNT(DISTINCT oi.invoice) AS distinct_order_count,
           SUM(oi.line_revenue)       AS total_revenue
    FROM order_items oi
    JOIN orders o ON oi.invoice = o.invoice
    WHERE oi.is_valid_purchase = TRUE
    GROUP BY o.customer_id
)
SELECT *,
    RANK() OVER (ORDER BY total_revenue DESC) AS revenue_rank,
    ROUND(total_revenue / SUM(total_revenue) OVER () * 100, 2) AS pct_of_total_revenue
FROM customer_summary
ORDER BY total_revenue DESC
LIMIT 10;


-- Q3: Monthly revenue trend
-- Final row's cumulative_revenue must equal 17743429.178 exactly
WITH monthly AS (
    SELECT DATE_TRUNC('month', o.invoice_date) AS month,
           SUM(oi.line_revenue) AS monthly_revenue
    FROM order_items oi
    JOIN orders o ON oi.invoice = o.invoice
    WHERE oi.is_valid_purchase = TRUE
    GROUP BY DATE_TRUNC('month', o.invoice_date)
)
SELECT month, monthly_revenue,
    SUM(monthly_revenue) OVER (ORDER BY month) AS cumulative_revenue,
    ROUND(monthly_revenue - LAG(monthly_revenue) OVER (ORDER BY month), 2) AS change_vs_prev_month
FROM monthly
ORDER BY month;


-- Q4: Top 3 customers per country
WITH country_revenue AS (
    SELECT o.country, o.customer_id, SUM(oi.line_revenue) AS customer_revenue
    FROM order_items oi
    JOIN orders o ON oi.invoice = o.invoice
    WHERE oi.is_valid_purchase = TRUE
    GROUP BY o.country, o.customer_id
),
ranked AS (
    SELECT *, RANK() OVER (PARTITION BY country ORDER BY customer_revenue DESC) AS rank_in_country
    FROM country_revenue
)
SELECT * FROM ranked WHERE rank_in_country <= 3
ORDER BY country, rank_in_country;