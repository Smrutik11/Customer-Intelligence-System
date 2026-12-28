"""
Reusable data loading and filtering functions.
Centralizes the valid-purchase/cancellation/adjustment logic used
identically across notebooks 03-09, so it's defined once, not
re-copied into every notebook.
"""
import pandas as pd
from pathlib import Path

PROCESSED_DIR = Path(__file__).parent.parent / "data" / "processed"


def load_cleaned_data():
    """Load the full cleaned dataset (line-item grain, all rows, flagged)."""
    return pd.read_csv(PROCESSED_DIR / "online_retail_cleaned.csv", parse_dates=["invoice_date"])


def load_valid_purchases():
    """Load only rows meeting the valid-purchase definition."""
    df = load_cleaned_data()
    return df[df["is_valid_purchase"]].copy()


def load_customer_table():
    """Load the customer-level analytical table (funnel stage, RFM inputs, etc.)."""
    return pd.read_csv(
        PROCESSED_DIR / "customer_table.csv",
        parse_dates=["first_purchase_date", "last_purchase_date"],
    )
