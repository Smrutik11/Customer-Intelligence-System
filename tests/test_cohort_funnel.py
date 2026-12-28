import pandas as pd
from pathlib import Path

DATA_DIR = Path(__file__).parent.parent / "data" / "processed"

def load_cleaned_data():
    return pd.read_csv(DATA_DIR / "online_retail_cleaned.csv", parse_dates=["invoice_date"])

def load_customer_table():
    return pd.read_csv(DATA_DIR / "customer_table.csv", parse_dates=["first_purchase_date", "last_purchase_date"])

def test_cohort_month_never_after_any_purchase():
    df = load_cleaned_data()
    valid = df[df["is_valid_purchase"]].copy()
    valid["invoice_month"] = valid["invoice_date"].dt.to_period("M")
    cohort = valid.groupby("customer_id")["invoice_month"].min()
    merged = valid.merge(cohort.rename("cohort_month"), on="customer_id")
    assert (merged["invoice_month"] >= merged["cohort_month"]).all()

def test_funnel_stage_counts_sum_to_total_customers():
    ct = load_customer_table()
    assert ct["funnel_stage"].value_counts().sum() == len(ct)

def test_one_time_purchasers_have_single_order():
    ct = load_customer_table()
    one_time = ct[ct["funnel_stage"] == "1 - One-time purchaser"]
    assert (one_time["distinct_order_count"] == 1).all()

def test_loyal_purchasers_have_ten_plus_orders():
    ct = load_customer_table()
    loyal = ct[ct["funnel_stage"].str.contains("10\\+")]
    assert (loyal["distinct_order_count"] >= 10).all()

def test_distinct_order_count_matches_valid_invoices():
    df = load_cleaned_data()
    ct = load_customer_table()
    valid = df[df["is_valid_purchase"]]
    true_counts = valid.groupby("customer_id")["invoice"].nunique()
    merged = ct.set_index("customer_id")["distinct_order_count"]
    assert (true_counts == merged.loc[true_counts.index]).all()
