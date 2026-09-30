# Metric Dictionary

## Core Filters

| Term | Definition |
|---|---|
| Cancellation | Row where `invoice` starts with "C" |
| Adjustment | Row where `quantity < 0` and not a cancellation (manual stock write-offs, no customer attached) |
| Valid Purchase | Not a cancellation, `quantity > 0`, `price > 0`, `customer_id` not null |

## Revenue (Customer-Attributed, Valid Purchases)

**Definition:** `quantity × price`, summed only over Valid Purchase rows (not a cancellation, `quantity > 0`, `price > 0`, `customer_id` not null).
**Grain:** Line item.
**Date window:** Full dataset (Dec 2009 – Dec 2011).
**Reported value:** £17,743,429.18 — this is the only revenue figure used throughout this project (Python, SQL, Power BI, and all documentation).
**Cancellation treatment:** Excluded entirely.
**Missing customer_id treatment:** Rows with a missing `customer_id` are excluded from this figure entirely, even when the row itself has positive quantity and price (an anonymous/guest transaction). This project does not compute or report a separate "total company revenue" figure that would include these rows — every revenue number anywhere in this project is customer-attributed revenue as defined here. The unfiltered total including anonymous transactions (~£20.8M) was calculated once during data quality investigation (`02_data_quality_audit.ipynb`) for exploratory purposes only and is not used as a reported metric anywhere.
**Product-level exclusions:** Administrative/non-product stock codes (postage, manual entries, bank charges, test data) are excluded from product-level rankings (e.g. "top products by revenue") but remain included in this overall revenue figure, since they represent real valid-purchase transactions — they are simply not products.

## Customers

**Definition:** `COUNT(DISTINCT customer_id)` over Valid Purchase rows only.
**Total customer entities:** 5,942 (includes customers with cancellation-only activity).
**Customers with ≥1 valid purchase:** 5,878.

## Orders

**Definition:** `COUNT(DISTINCT invoice)` over Valid Purchase rows.
**Grain:** One invoice = one order (never row count).

## Average Order Value (AOV)

**Formula:** Revenue (as defined above) ÷ Total Orders.
**Value:** £479.95.

## Purchase Funnel

**Definition:** Customers grouped by total distinct valid order count.
**Thresholds:** 1 / 2 / 3–4 / 5–9 / 10+ orders — chosen from the observed distribution, not arbitrary.
**Denominator for stage percentages:** Full customer base (5,878), never the previous stage.

## Cohort

**Definition:** Calendar month of a customer's first Valid Purchase. Assigned once, permanently — later purchases never change it.

## Retention (Exact-Period)

**Formula:** Active customers in month N ÷ original cohort size.
**Distinguished from:** Cumulative retention (active any time up to month N) — cumulative retention is trivially 100% by definition and is not used as a primary metric here.

## Right Censoring

Cohorts acquired near the end of the observation window (e.g., Nov/Dec 2011) have not had time to reach later month-indices. Their lower or missing values are **not** evidence of churn. No churn claim is made for censored cohorts.

## RFM

- **Recency:** Days between (max valid invoice_date + 1 day) and each customer's last valid purchase.
- **Frequency:** `COUNT(DISTINCT invoice)`, valid purchases only.
- **Monetary:** Sum of valid purchase revenue.
- **Scoring:** 1–5 quintiles via rank-based tie-breaking (Python: `rank(method="first")`; SQL: `NTILE()` with `customer_id` as secondary sort key) to handle heavy value clustering.
- **Known Python/SQL discrepancy:** Champions = 1,293 in Python vs. 1,292 in SQL. Root cause: with 5,878 customers not evenly divisible by 5 quintiles, pandas' `qcut()` and PostgreSQL's `NTILE()` distribute the remainder rows across quintile boundaries using different internal rules, even with identical tie-breaking order. Both methods are individually deterministic (same input always produces the same output) — they simply resolve boundary rows differently. Achieving exact parity would require replicating pandas' internal quantile-boundary algorithm in SQL, which is not worth the complexity for a 1-customer (0.02%) difference. Python's 1,293 is the reference figure used in `business_insights.md`.

## Historical / Observed Customer Value

**Definition:** Revenue and activity actually generated to date. Explicitly **not** predictive lifetime value — no forecasting model is used anywhere in this project.