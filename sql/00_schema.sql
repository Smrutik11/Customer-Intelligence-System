-- ============================================================
-- 00_schema.sql
-- Creates the four base tables for customer_intelligence_system.
-- Run this FIRST, before loading any CSV data or running 01-07.
-- ============================================================
DROP TABLE IF EXISTS order_items CASCADE;
DROP TABLE IF EXISTS orders CASCADE;
DROP TABLE IF EXISTS products CASCADE;
DROP TABLE IF EXISTS customers CASCADE;

-- customers: one row per real customer entity (5,942 rows).
-- Includes customers whose only activity was a cancellation.
CREATE TABLE customers (
    customer_id     NUMERIC PRIMARY KEY
);

-- products: one row per stock_code, canonical description only.
CREATE TABLE products (
    stock_code      VARCHAR(20) PRIMARY KEY,
    description     VARCHAR(255)
);

-- orders: one row per invoice (53,628 rows), including cancellations.
-- customer_id is nullable (8,752 invoices have no attached customer).
CREATE TABLE orders (
    invoice         VARCHAR(20) PRIMARY KEY,
    customer_id     NUMERIC REFERENCES customers(customer_id),
    invoice_date    TIMESTAMP,
    country         VARCHAR(100),
    is_cancellation BOOLEAN NOT NULL
);

-- order_items: line-item grain (1,067,371 rows). Surrogate key is
-- required because exact duplicate rows are intentionally retained
-- (see docs/business_insights.md) — (invoice, stock_code) is not unique.
CREATE TABLE order_items (
    order_item_id     SERIAL PRIMARY KEY,
    invoice           VARCHAR(20) NOT NULL REFERENCES orders(invoice),
    stock_code        VARCHAR(20) NOT NULL REFERENCES products(stock_code),
    quantity          INTEGER NOT NULL,
    price             NUMERIC(10, 3) NOT NULL,
    line_revenue      NUMERIC(12, 3) NOT NULL,
    is_valid_purchase BOOLEAN NOT NULL,
    is_adjustment     BOOLEAN NOT NULL
);

-- Indexes supporting the analytical queries in sql/01-07 — every
-- script filters on is_valid_purchase and joins repeatedly on
-- invoice/customer_id/stock_code.
CREATE INDEX idx_order_items_invoice ON order_items(invoice);
CREATE INDEX idx_order_items_stock_code ON order_items(stock_code);
CREATE INDEX idx_order_items_is_valid_purchase ON order_items(is_valid_purchase);
CREATE INDEX idx_orders_customer_id ON orders(customer_id);
CREATE INDEX idx_orders_invoice_date ON orders(invoice_date);