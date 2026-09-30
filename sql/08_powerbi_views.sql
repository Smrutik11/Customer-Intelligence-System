-- ============================================================
-- 08_powerbi_views.sql
-- Views powering the Power BI dashboard's live PostgreSQL
-- connection. Run this after 00_schema.sql and after loading
-- all four CSVs — these views query order_items/orders/products
-- directly, so the base tables must exist and be populated first.
-- ============================================================

CREATE VIEW retention_metrics AS
WITH first_purchase AS (
    SELECT o.customer_id, MIN(o.invoice_date) AS cohort_date
    FROM order_items oi JOIN orders o ON oi.invoice = o.invoice
    WHERE oi.is_valid_purchase = TRUE GROUP BY o.customer_id
),
max_date AS (
    SELECT MAX(o.invoice_date) AS max_date
    FROM order_items oi JOIN orders o ON oi.invoice = o.invoice
    WHERE oi.is_valid_purchase = TRUE
),
windows AS (SELECT * FROM (VALUES (1),(3),(6),(12)) AS w(months_offset)),
eligible AS (
    SELECT w.months_offset, fp.customer_id, fp.cohort_date
    FROM windows w CROSS JOIN first_purchase fp CROSS JOIN max_date md
    WHERE fp.cohort_date + (w.months_offset || ' months')::interval <= md.max_date
),
retained AS (
    SELECT e.months_offset, e.customer_id
    FROM eligible e
    WHERE EXISTS (
        SELECT 1 FROM order_items oi JOIN orders o ON oi.invoice = o.invoice
        WHERE oi.is_valid_purchase = TRUE AND o.customer_id = e.customer_id
          AND o.invoice_date >= e.cohort_date + (e.months_offset || ' months')::interval
          AND o.invoice_date < e.cohort_date + ((e.months_offset+1) || ' months')::interval
    )
),
base AS (
    SELECT e.months_offset AS months,
        ROUND(COUNT(DISTINCT r.customer_id)::NUMERIC / COUNT(DISTINCT e.customer_id) * 100, 2) AS pct
    FROM eligible e LEFT JOIN retained r ON e.months_offset = r.months_offset AND e.customer_id = r.customer_id
    GROUP BY e.months_offset
)
SELECT
    MAX(CASE WHEN months = 1 THEN pct || '%' END) AS retention_1_month,
    MAX(CASE WHEN months = 3 THEN pct || '%' END) AS retention_3_month,
    MAX(CASE WHEN months = 6 THEN pct || '%' END) AS retention_6_month,
    MAX(CASE WHEN months = 12 THEN pct || '%' END) AS retention_12_month
FROM base;


CREATE VIEW cohort_retention_matrix AS
WITH valid_items AS (
    SELECT oi.line_revenue, o.customer_id, o.invoice_date
    FROM order_items oi JOIN orders o ON oi.invoice = o.invoice
    WHERE oi.is_valid_purchase = TRUE
),
first_purchase AS (
    SELECT customer_id, DATE_TRUNC('month', MIN(invoice_date)) AS cohort_month
    FROM valid_items GROUP BY customer_id
),
activity AS (
    SELECT fp.customer_id, fp.cohort_month,
        (EXTRACT(YEAR FROM vi.invoice_date) - EXTRACT(YEAR FROM fp.cohort_month)) * 12
        + (EXTRACT(MONTH FROM vi.invoice_date) - EXTRACT(MONTH FROM fp.cohort_month)) AS month_index
    FROM valid_items vi JOIN first_purchase fp ON vi.customer_id = fp.customer_id
),
cohort_sizes AS (
    SELECT cohort_month, COUNT(*) AS cohort_size FROM first_purchase GROUP BY cohort_month
),
period_activity AS (
    SELECT cohort_month, month_index, COUNT(DISTINCT customer_id) AS active_customers
    FROM activity GROUP BY cohort_month, month_index
)
SELECT pa.cohort_month, pa.month_index, pa.active_customers, cs.cohort_size,
    ROUND(pa.active_customers::NUMERIC / cs.cohort_size * 100, 2) AS retention_pct
FROM period_activity pa JOIN cohort_sizes cs ON pa.cohort_month = cs.cohort_month;


CREATE VIEW cohort_revenue AS
WITH valid_items AS (
    SELECT oi.line_revenue, o.customer_id, o.invoice_date
    FROM order_items oi JOIN orders o ON oi.invoice = o.invoice
    WHERE oi.is_valid_purchase = TRUE
),
first_purchase AS (
    SELECT customer_id, DATE_TRUNC('month', MIN(invoice_date)) AS cohort_month
    FROM valid_items GROUP BY customer_id
)
SELECT fp.cohort_month, SUM(vi.line_revenue) AS total_revenue,
    COUNT(DISTINCT fp.customer_id) AS cohort_size,
    ROUND(SUM(vi.line_revenue) / COUNT(DISTINCT fp.customer_id), 2) AS revenue_per_customer
FROM valid_items vi JOIN first_purchase fp ON vi.customer_id = fp.customer_id
GROUP BY fp.cohort_month;


CREATE VIEW rfm_analysis AS
WITH valid_items AS (
    SELECT oi.line_revenue, oi.invoice, o.customer_id, o.invoice_date
    FROM order_items oi JOIN orders o ON oi.invoice = o.invoice
    WHERE oi.is_valid_purchase = TRUE
),
ref_date AS (SELECT MAX(invoice_date) + INTERVAL '1 day' AS reference_date FROM valid_items),
rfm_raw AS (
    SELECT customer_id, MAX(invoice_date) AS last_purchase_date,
        COUNT(DISTINCT invoice) AS frequency, SUM(line_revenue) AS monetary
    FROM valid_items GROUP BY customer_id
),
rfm_calc AS (
    SELECT r.customer_id,
        EXTRACT(DAY FROM (SELECT reference_date FROM ref_date) - r.last_purchase_date) AS recency_days,
        r.frequency, r.monetary
    FROM rfm_raw r
),
scored AS (
    SELECT *,
        NTILE(5) OVER (ORDER BY recency_days DESC, customer_id ASC) AS r_score,
        NTILE(5) OVER (ORDER BY frequency ASC, customer_id ASC) AS f_score,
        NTILE(5) OVER (ORDER BY monetary ASC, customer_id ASC) AS m_score
    FROM rfm_calc
)
SELECT *,
    CASE
        WHEN r_score >= 4 AND f_score >= 4 AND m_score >= 4 THEN 'Champions'
        WHEN r_score >= 3 AND f_score >= 3 AND m_score >= 3 THEN 'Loyal Customers'
        WHEN r_score >= 4 AND f_score <= 2 THEN 'New Customers'
        WHEN r_score >= 3 AND f_score <= 2 AND m_score <= 2 THEN 'Potential Loyalists'
        WHEN r_score <= 2 AND f_score >= 3 AND m_score >= 3 THEN 'At Risk'
        ELSE 'Low Value / Lost'
    END AS segment
FROM scored;


CREATE VIEW product_country_analysis AS
WITH valid_items AS (
    SELECT oi.stock_code, oi.quantity, oi.line_revenue, o.customer_id, o.country, o.invoice
    FROM order_items oi JOIN orders o ON oi.invoice = o.invoice
    WHERE oi.is_valid_purchase = TRUE
      AND oi.stock_code NOT IN ('POST','M','m','C2','DOT','BANK CHARGES','PADS',
                                 'TEST001','TEST002','ADJUST','ADJUST2','D','CRUK','S','AMAZONFEE')
)
SELECT vi.stock_code, p.description, vi.quantity, vi.line_revenue,
    vi.customer_id, vi.country, vi.invoice
FROM valid_items vi JOIN products p ON UPPER(TRIM(vi.stock_code)) = p.stock_code;