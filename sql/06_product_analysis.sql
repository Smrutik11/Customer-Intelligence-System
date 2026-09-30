-- ============================================================
-- 06_product_analysis.sql
-- Excludes administrative stock codes (postage, manual entries,
-- bank charges, test data) from product rankings — same list
-- decided during the Python product analysis.
-- ============================================================

-- Q1: Top products by revenue (excluding non-product codes)
-- Expected top row: stock_code 22423, REGENCY CAKESTAND 3 TIER, 286486.30
WITH non_product_codes AS (
    SELECT UNNEST(ARRAY['POST','M','m','C2','DOT','BANK CHARGES','PADS',
                         'TEST001','TEST002','ADJUST','ADJUST2','D','CRUK','S','AMAZONFEE']) AS code
)
SELECT p.stock_code, p.description, SUM(oi.line_revenue) AS revenue
FROM order_items oi
JOIN products p ON oi.stock_code = p.stock_code
WHERE oi.is_valid_purchase = TRUE
  AND p.stock_code NOT IN (SELECT code FROM non_product_codes)
GROUP BY p.stock_code, p.description
ORDER BY revenue DESC
LIMIT 10;


-- Q2: Top products by distinct customer count
-- Expected top row: stock_code 85123A, WHITE HANGING HEART T-LIGHT HOLDER, 1490
WITH non_product_codes AS (
    SELECT UNNEST(ARRAY['POST','M','m','C2','DOT','BANK CHARGES','PADS',
                         'TEST001','TEST002','ADJUST','ADJUST2','D','CRUK','S','AMAZONFEE']) AS code
)
SELECT p.stock_code, p.description, COUNT(DISTINCT o.customer_id) AS distinct_customers
FROM order_items oi
JOIN orders o ON oi.invoice = o.invoice
JOIN products p ON oi.stock_code = p.stock_code
WHERE oi.is_valid_purchase = TRUE
  AND p.stock_code NOT IN (SELECT code FROM non_product_codes)
GROUP BY p.stock_code, p.description
ORDER BY distinct_customers DESC
LIMIT 10;


-- Q3: Products favored by repeat customers vs one-time customers (new finding)
-- Compares each product's revenue share coming from repeat (2+ order) customers
WITH non_product_codes AS (
    SELECT UNNEST(ARRAY['POST','M','m','C2','DOT','BANK CHARGES','PADS',
                         'TEST001','TEST002','ADJUST','ADJUST2','D','CRUK','S','AMAZONFEE']) AS code
),
customer_orders AS (
    SELECT o.customer_id, COUNT(DISTINCT oi.invoice) AS order_count
    FROM order_items oi
    JOIN orders o ON oi.invoice = o.invoice
    WHERE oi.is_valid_purchase = TRUE
    GROUP BY o.customer_id
),
product_revenue AS (
    SELECT p.stock_code, p.description,
        SUM(oi.line_revenue) FILTER (WHERE co.order_count > 1) AS repeat_customer_revenue,
        SUM(oi.line_revenue) AS total_revenue
    FROM order_items oi
    JOIN orders o ON oi.invoice = o.invoice
    JOIN products p ON oi.stock_code = p.stock_code
    JOIN customer_orders co ON o.customer_id = co.customer_id
    WHERE oi.is_valid_purchase = TRUE
      AND p.stock_code NOT IN (SELECT code FROM non_product_codes)
    GROUP BY p.stock_code, p.description
)
SELECT stock_code, description, total_revenue,
    ROUND(repeat_customer_revenue / total_revenue * 100, 2) AS pct_revenue_from_repeat_customers
FROM product_revenue
ORDER BY total_revenue DESC
LIMIT 10;