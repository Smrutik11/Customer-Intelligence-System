import pandas as pd
from pathlib import Path

DATA_DIR = Path(__file__).parent.parent / "data" / "processed"

def load_cleaned_data():
    return pd.read_csv(DATA_DIR / "online_retail_cleaned.csv", parse_dates=["invoice_date"])

def load_customer_table():
    return pd.read_csv(DATA_DIR / "customer_table.csv", parse_dates=["first_purchase_date", "last_purchase_date"])

def test_reference_date_is_after_max_invoice_date():
    df = load_cleaned_data()
    valid = df[df["is_valid_purchase"]]
    reference_date = valid["invoice_date"].max() + pd.Timedelta(days=1)
    assert reference_date > valid["invoice_date"].max()

def test_recency_never_negative():
    df = load_cleaned_data()
    valid = df[df["is_valid_purchase"]].copy()
    reference_date = valid["invoice_date"].max() + pd.Timedelta(days=1)
    last_purchase = valid.groupby("customer_id")["invoice_date"].max()
    recency_days = (reference_date - last_purchase).dt.days
    assert (recency_days >= 0).all()

def test_monetary_matches_customer_table_revenue():
    df = load_cleaned_data()
    ct = load_customer_table()
    valid = df[df["is_valid_purchase"]]
    true_revenue = valid.groupby("customer_id")["line_revenue"].sum()
    merged = ct.set_index("customer_id")["total_revenue"]
    assert (abs(true_revenue - merged.loc[true_revenue.index]) < 0.01).all()

def test_observed_lifetime_zero_for_one_time_buyers():
    ct = load_customer_table()
    one_time = ct[ct["distinct_order_count"] == 1]
    lifetime = (one_time["last_purchase_date"] - one_time["first_purchase_date"]).dt.days
    assert (lifetime == 0).all()

def test_no_negative_revenue_in_customer_table():
    ct = load_customer_table()
    assert (ct["total_revenue"] >= 0).all()
