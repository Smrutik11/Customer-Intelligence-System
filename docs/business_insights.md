# Business Insights

All figures below are pulled directly from the validated Python, SQL, and Power BI work in this project. All revenue figures refer specifically to customer-attributed revenue from valid purchases (excludes cancellations, stock adjustments, and transactions with no attached customer ID) — see `docs/metric_dictionary.md` for the exact definition. This project does not compute or report a separate total-company/business-level revenue figure.

## Revenue concentration

- Customers with 10+ orders make up 16.6% of the customer base (974 of 5,878) but account for 67.4% of revenue
- RFM "Champions" (1,293 customers, 22% of the base) generate £12.1M — 68% of revenue
- The top 10% of customers by revenue alone account for 63.9% of revenue
- Two independent scoring methods (order count, and full RFM) land on almost the same concentration number — this isn't a quirk of one metric, it's a real feature of the customer base

## Customer retention

- 27.6% of customers (1,623 of 5,878) bought once and never came back
- Stage-to-stage conversion: 72.4% of first-time buyers return for a second order, 77.8% of those return for a third, 65.3% make it to a 5th, but only 45.1% of 5-order customers go on to reach 10+
- The biggest single drop-off is the first-to-second purchase — that's the point worth spending retention budget on, not later stages
- Retention doesn't decay to zero over time — it drops from 24.6% (1 month) to 20.0% (12 months) and roughly holds there, meaning customers who come back tend to keep coming back
- Average gap between a customer's first and second purchase: 97.5 days

## Cohorts

- The December 2009 cohort (955 customers) generated £8.72M — about 49% of revenue — almost entirely from a handful of large wholesale accounts (customers 14646, 18102, 13694) acquired in that first month
- That same cohort also has the best 1-month retention of any cohort (35.29%), and cohorts from late 2011 (Oct: 32.1%, Aug: 27.4%) actually retain better short-term than most of 2010's cohorts
- Cohort size and cohort revenue diverge sharply for December 2009 — a small number of large wholesale accounts (customers 14646, 18102, 13694) account for a large share of that cohort's revenue, so a cohort with 955 customers isn't "49% more valuable," it just happens to contain a few outlier accounts

## Products

- Top product by revenue: REGENCY CAKESTAND 3 TIER, £286,486
- Top product by customer reach: WHITE HANGING HEART T-LIGHT HOLDER, bought by 1,490 different customers
- Every one of the top 10 products gets 97–100% of its revenue from repeat customers, not one-time buyers — repeat purchasing isn't just a customer-level pattern, it shows up product by product too

## Data quality issues found and fixed along the way

- Grouping products by (stock_code, description) together silently split revenue for any product with more than one recorded description — 85099B looked like £136,980 in early analysis, but the true total (grouped by stock_code alone) is £170,617. Caught by comparing Python's output against SQL's independently-built query
- Postage, manual entries, bank charges, and test data (£308,964.45 across 2,915 rows) were mixed into "valid purchase" rows and were inflating early product rankings — excluded from product-level analysis, but still included in the overall valid-purchase revenue total
- 13 customers had purchases recorded under two different countries; resolved by assigning each customer to the country of their first purchase for country-level counts
- 174 stock codes exist as case or whitespace variants of each other (e.g. 85099B vs 85099b) — this didn't affect the validated Python/SQL numbers, but it broke Power BI's relationship model until the codes were normalized within Power BI's own data model (Power Query uppercase/trim transforms). The underlying PostgreSQL database and Python-processed CSVs retain the original case-sensitive values — normalization was not applied at the source data level, only inside the Power BI report.

## Country

- United Kingdom customers account for the large majority of both revenue and customer count — this dataset is not internationally balanced, and country-level comparisons should be read with that in mind

## Limitations

- This dataset mixes retail and wholesale customers with no field to separate them — a handful of wholesale accounts distort cohort and customer-value numbers
- No marketing or acquisition-channel data exists, so nothing here explains *why* a cohort performs differently, only *that* it does
- No churn model or predictive LTV is built anywhere in this project — "historical customer value" and "observed retention" are the only value/retention concepts used
- Cohorts from late 2011 haven't had time to be observed as long as earlier cohorts — their retention numbers reflect a shorter window, not confirmed lower performance