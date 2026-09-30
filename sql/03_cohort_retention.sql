-- ============================================================
-- 03_cohort_retention.sql
-- Cohort = calendar month of each customer's first valid purchase.
-- month_index = months elapsed since cohort_month (year-aware).
-- ============================================================

-- Q1: Cohort sizes
-- Expected: 25 rows, sum = 5878
WITH first_purchase AS (
    SELECT o.customer_id, MIN(DATE_TRUNC('month', o.invoice_date)) AS cohort_month
    FROM order_items oi
    JOIN orders o ON oi.invoice = o.invoice
    WHERE oi.is_valid_purchase = TRUE
    GROUP BY o.customer_id
)
SELECT cohort_month, COUNT(*) AS cohort_size
FROM first_purchase
GROUP BY cohort_month
ORDER BY cohort_month;


-- Q2: Exact-period retention matrix
-- month_index via AGE()/date math — year-aware by construction
-- Expected: month_index 0 = 100.00 for every cohort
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
period_activity AS (
    SELECT cohort_month, month_index, COUNT(DISTINCT customer_id) AS active_customers
    FROM activity
    GROUP BY cohort_month, month_index
)
SELECT pa.cohort_month, pa.month_index, pa.active_customers, cs.cohort_size,
    ROUND(pa.active_customers::NUMERIC / cs.cohort_size * 100, 2) AS exact_retention_pct
FROM period_activity pa
JOIN cohort_sizes cs ON pa.cohort_month = cs.cohort_month
ORDER BY pa.cohort_month, pa.month_index;


-- Q3: Right-censoring evidence — max possible month_index per cohort
-- Expected: earliest cohort (2009-12) = 24, latest (2011-12) = 0
WITH first_purchase AS (
    SELECT o.customer_id, MIN(DATE_TRUNC('month', o.invoice_date)) AS cohort_month
    FROM order_items oi
    JOIN orders o ON oi.invoice = o.invoice
    WHERE oi.is_valid_purchase = TRUE
    GROUP BY o.customer_id
),
last_month AS (
    SELECT MAX(DATE_TRUNC('month', o.invoice_date)) AS last_month
    FROM order_items oi
    JOIN orders o ON oi.invoice = o.invoice
    WHERE oi.is_valid_purchase = TRUE
)
SELECT fp.cohort_month, COUNT(*) AS cohort_size,
    (EXTRACT(YEAR FROM lm.last_month) - EXTRACT(YEAR FROM fp.cohort_month)) * 12
    + (EXTRACT(MONTH FROM lm.last_month) - EXTRACT(MONTH FROM fp.cohort_month)) AS max_possible_month_index
FROM first_purchase fp
CROSS JOIN last_month lm
GROUP BY fp.cohort_month, lm.last_month
ORDER BY fp.cohort_month;