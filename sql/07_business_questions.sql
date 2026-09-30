-- ============================================================
-- 07_business_questions.sql
-- Open-ended business questions, each combining multiple SQL
-- techniques. No Python baseline exists for these — genuine
-- new analysis, not reconciliation.
-- ============================================================

-- Q1: What share of revenue comes from repeat vs one-time customers?
WITH customer_orders AS (
    SELECT o.customer_id,
        COUNT(DISTINCT oi.invoice) AS order_count,
        SUM(oi.line_revenue) AS revenue
    FROM order_items oi
    JOIN orders o ON oi.invoice = o.invoice
    WHERE oi.is_valid_purchase = TRUE
    GROUP BY o.customer_id
)
SELECT
    CASE WHEN order_count = 1 THEN 'One-time' ELSE 'Repeat' END AS customer_type,
    COUNT(*) AS customers,
    SUM(revenue) AS revenue,
    ROUND(SUM(revenue) / SUM(SUM(revenue)) OVER () * 100, 2) AS pct_of_total_revenue
FROM customer_orders
GROUP BY customer_type;


-- Q2: Which cohort has the best month-1 retention?
WITH first_purchase AS (
    SELECT o.customer_id, MIN(DATE_TRUNC('month', o.invoice_date)) AS cohort_month
    FROM order_items oi
    JOIN orders o ON oi.invoice = o.invoice
    WHERE oi.is_valid_purchase = TRUE
    GROUP BY o.customer_id
),
activity AS (
    SELECT fp.customer_id, fp.cohort_month,
        (EXTRACT(YEAR FROM o.invoice_date) - EXTRACT(YEAR FROM fp.cohort_month)) * 12
        + (EXTRACT(MONTH FROM o.invoice_date) - EXTRACT(MONTH FROM fp.cohort_month)) AS month_index
    FROM order_items oi
    JOIN orders o ON oi.invoice = o.invoice
    JOIN first_purchase fp ON o.customer_id = fp.customer_id
    WHERE oi.is_valid_purchase = TRUE
),
cohort_sizes AS (
    SELECT cohort_month, COUNT(*) AS cohort_size FROM first_purchase GROUP BY cohort_month
),
month1_retention AS (
    SELECT a.cohort_month, COUNT(DISTINCT a.customer_id) AS active_month1, cs.cohort_size,
        ROUND(COUNT(DISTINCT a.customer_id)::NUMERIC / cs.cohort_size * 100, 2) AS retention_pct
    FROM activity a
    JOIN cohort_sizes cs ON a.cohort_month = cs.cohort_month
    WHERE a.month_index = 1
    GROUP BY a.cohort_month, cs.cohort_size
)
SELECT *, RANK() OVER (ORDER BY retention_pct DESC) AS retention_rank
FROM month1_retention
ORDER BY retention_pct DESC
LIMIT 5;


-- Q3: Average days between a customer's first and second purchase
WITH order_dates AS (
    SELECT o.customer_id, o.invoice, MIN(o.invoice_date) AS order_date
    FROM order_items oi
    JOIN orders o ON oi.invoice = o.invoice
    WHERE oi.is_valid_purchase = TRUE
    GROUP BY o.customer_id, o.invoice
),
ordered AS (
    SELECT *,
        ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY order_date) AS order_seq,
        LAG(order_date) OVER (PARTITION BY customer_id ORDER BY order_date) AS prev_order_date
    FROM order_dates
)
SELECT ROUND(AVG(order_date::DATE - prev_order_date::DATE), 1) AS avg_days_first_to_second_purchase
FROM ordered
WHERE order_seq = 2;