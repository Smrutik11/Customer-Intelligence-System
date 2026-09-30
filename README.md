# Customer Purchase Funnel, Cohort, Retention & Customer Intelligence System

A customer analytics project analyzing purchasing behavior across the UCI Online Retail II dataset, using Python, PostgreSQL, advanced SQL, and Power BI — with every metric independently validated across all three tools.

## Business Problem

A retail business has years of raw transaction data but no structured view of who its customers are, how often they return, which cohorts perform best, and who is worth prioritizing. This project turns that raw log into decision-ready customer intelligence: a purchase funnel, cohort retention analysis, RFM segmentation, and historical customer value — validated end to end.

## Dataset

**UCI Online Retail II** — real-world UK-based online retail transactions, December 2009 to December 2011. 1,067,371 line items across two years.

## Data Grain

One row = one product line on one invoice. One invoice can contain many rows. Customers are counted with `COUNT(DISTINCT customer_id)`, orders with `COUNT(DISTINCT invoice)` — never raw row counts. See `docs/metric_dictionary.md` for full metric definitions.

## Key Findings

(All revenue figures below refer to customer-attributed revenue from valid purchases — see `docs/metric_dictionary.md` for the exact definition. This project does not compute or report a separate total-company/business-level revenue figure.)

- 16.6% of customers (10+ orders) generate 67.4% of revenue
- 27.6% of customers never return after their first purchase
- The December 2009 cohort alone accounts for 49% of revenue, driven by a small number of wholesale accounts
- A description-grouping bug was found and fixed via Python-vs-SQL cross-validation, correcting product revenue figures by up to 25%

Full findings: `docs/business_insights.md`

## Project Structure

customer-intelligence-system/
├── data/
│ ├── raw/ # original dataset, never modified
│ └── processed/ # cleaned CSVs and analytical tables
├── notebooks/ # 01-09, sequential Python analysis
├── src/ # reusable Python functions (cleaning, metrics)
├── sql/ # 00-07: schema + advanced SQL scripts
├── tests/ # pytest suite
├── docs/ # metric dictionary, business insights
├── powerbi/ # .pbix dashboard file
├── README.md
├── requirements.txt
└── .gitignore


## Setup

1. Clone this repository
2. Create a virtual environment: `python -m venv .venv`
3. Activate it: `.\.venv\Scripts\Activate.ps1`
4. Install dependencies: `pip install -r requirements.txt`
5. Download the raw dataset from the UCI Machine Learning Repository: [Online Retail II](https://archive.ics.uci.edu/dataset/502/online+retail+ii), and place it at `data/raw/online_retail_II.xlsx`ce it at `data/raw/online_retail_II.xlsx`
6. Run notebooks `01` through `09` in order — this produces the cleaned CSVs in `data/processed/`
7. Create the PostgreSQL database:
```powershell
   psql -U postgres -c "CREATE DATABASE customer_intelligence_system;"
```
8. Create the schema:
```powershell
   psql -U postgres -d customer_intelligence_system -f sql/00_schema.sql
```
9. Load the cleaned data, **in this order** (customers/products first — no dependencies; orders next — depends on customers; order_items last — depends on orders and products):
```powershell
   psql -U postgres -d customer_intelligence_system -c "\copy customers(customer_id) FROM 'data/processed/customers.csv' WITH (FORMAT csv, HEADER true)"
   psql -U postgres -d customer_intelligence_system -c "\copy products(stock_code, description) FROM 'data/processed/products.csv' WITH (FORMAT csv, HEADER true)"
   psql -U postgres -d customer_intelligence_system -c "\copy orders(invoice, customer_id, invoice_date, country, is_cancellation) FROM 'data/processed/orders.csv' WITH (FORMAT csv, HEADER true)"
   psql -U postgres -d customer_intelligence_system -c "\copy order_items(invoice, stock_code, quantity, price, line_revenue, is_valid_purchase, is_adjustment) FROM 'data/processed/order_items.csv' WITH (FORMAT csv, HEADER true)"
```
10. Run the SQL scripts in `sql/01_*.sql` through `sql/07_*.sql` in order to reproduce the analysis
11. Open `powerbi/customer-intelligence-dashboard.pbix` in Power BI Desktop, update the PostgreSQL connection credentials if needed

## Running Tests

```powershell
pytest tests/ -v
```

## Technology Stack

Python (pandas, numpy), PostgreSQL, advanced SQL (CTEs, window functions), Power BI, DAX, Git.

## Validation Approach

Every major metric is computed independently in Python and SQL, then cross-checked. Discrepancies are treated as bugs to investigate, not averaged over — this process caught two real data quality issues during the project (see `docs/business_insights.md`).

## Limitations

See `docs/business_insights.md` for full limitations, including the retail/wholesale customer mix and the absence of marketing/acquisition-channel data.