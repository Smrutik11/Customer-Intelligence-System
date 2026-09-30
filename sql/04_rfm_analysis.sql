-- ============================================================
-- 04_rfm_analysis.sql
-- Reference date = max valid invoice_date + 1 day (matches Python).
-- NTILE(5) with customer_id as a secondary sort key gives a
-- deterministic tie-break matching Python's rank(method="first").
-- ============================================================

-- Q1: Raw R, F, M per customer
-- Expected shape: 5878 rows
WITH valid_items AS (
    SELECT oi.*, o.customer_id, o.invoice_date
    FROM order_items oi
    JOIN orders o ON oi.invoice = o.invoice
    WHERE oi.is_valid_purchase = TRUE
),
ref_date AS (
    SELECT MAX(invoice_date) + INTERVAL '1 day' AS reference_date FROM valid_items
)
SELECT
    customer_id,
    MAX(invoice_date) AS last_purchase_date,
    COUNT(DISTINCT invoice) AS frequency,
    SUM(line_revenue) AS monetary,
    EXTRACT(DAY FROM (SELECT reference_date FROM ref_date) - MAX(invoice_date)) AS recency_days
FROM valid_items
GROUP BY customer_id
LIMIT 10;


-- Q2: RFM scoring with NTILE and segments in one query
-- customer_id added as secondary sort key so ties break the same
-- way as Python's rank(method="first")
-- Expected segment counts close to Champions=1293, Low Value/Lost=2108,
-- Loyal=1140, At Risk=616, New=440, Potential Loyalists=281
WITH valid_items AS (
    SELECT oi.*, o.customer_id, o.invoice_date
    FROM order_items oi
    JOIN orders o ON oi.invoice = o.invoice
    WHERE oi.is_valid_purchase = TRUE
),
ref_date AS (
    SELECT MAX(invoice_date) + INTERVAL '1 day' AS reference_date FROM valid_items
),
rfm AS (
    SELECT
        customer_id,
        EXTRACT(DAY FROM (SELECT reference_date FROM ref_date) - MAX(invoice_date)) AS recency_days,
        COUNT(DISTINCT invoice) AS frequency,
        SUM(line_revenue) AS monetary
    FROM valid_items
    GROUP BY customer_id
),
scored AS (
    SELECT *,
        NTILE(5) OVER (ORDER BY recency_days DESC, customer_id ASC) AS r_score,
        NTILE(5) OVER (ORDER BY frequency ASC, customer_id ASC) AS f_score,
        NTILE(5) OVER (ORDER BY monetary ASC, customer_id ASC) AS m_score
    FROM rfm
),
segmented AS (
    SELECT *,
        CASE
            WHEN r_score >= 4 AND f_score >= 4 AND m_score >= 4 THEN 'Champions'
            WHEN r_score >= 3 AND f_score >= 3 AND m_score >= 3 THEN 'Loyal Customers'
            WHEN r_score >= 4 AND f_score <= 2 THEN 'New Customers'
            WHEN r_score >= 3 AND f_score <= 2 AND m_score <= 2 THEN 'Potential Loyalists'
            WHEN r_score <= 2 AND f_score >= 3 AND m_score >= 3 THEN 'At Risk'
            ELSE 'Low Value / Lost'
        END AS segment
    FROM scored
)
SELECT segment, COUNT(*) AS customers,
    ROUND(AVG(recency_days), 2) AS avg_recency,
    ROUND(AVG(frequency), 2) AS avg_frequency,
    ROUND(SUM(monetary), 2) AS total_revenue
FROM segmented
GROUP BY segment
ORDER BY customers DESC;