import pandas as pd
from pathlib import Path

CLEANED_PATH = Path(__file__).parent.parent / "data" / "processed" / "online_retail_cleaned.csv"

def load_cleaned_data():
    return pd.read_csv(CLEANED_PATH, parse_dates=["invoice_date"])

def test_cancellation_flag_matches_invoice_prefix():
    df = load_cleaned_data()
    expected = df["invoice"].astype(str).str.startswith("C")
    assert (df["is_cancellation"] == expected).all()

def test_valid_purchase_excludes_cancellations():
    df = load_cleaned_data()
    valid_and_cancelled = df[(df["is_valid_purchase"]) & (df["is_cancellation"])]
    assert len(valid_and_cancelled) == 0

def test_valid_purchase_requires_positive_quantity():
    df = load_cleaned_data()
    invalid = df[(df["is_valid_purchase"]) & (df["quantity"] <= 0)]
    assert len(invalid) == 0

def test_revenue_equals_quantity_times_price():
    df = load_cleaned_data()
    sample = df.sample(100, random_state=42)
    computed = sample["quantity"] * sample["price"]
    assert (abs(computed - sample["line_revenue"]) < 0.01).all()

def test_total_row_count_unchanged():
    df = load_cleaned_data()
    assert len(df) == 1067371

def test_valid_purchase_satisfies_all_conditions():
    df = load_cleaned_data()
    valid = df[df["is_valid_purchase"]]
    assert (~valid["is_cancellation"]).all()
    assert (valid["quantity"] > 0).all()
    assert (valid["price"] > 0).all()
    assert valid["customer_id"].notnull().all()
