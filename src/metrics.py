"""
Shared metric calculations, matching the exact definitions in
docs/metric_dictionary.md.
"""
import pandas as pd


def assign_funnel_stage(order_count):
    """Map a customer's distinct order count to their funnel stage label."""
    if order_count == 1:
        return "1 - One-time purchaser"
    elif order_count == 2:
        return "2 - Second-time purchaser"
    elif order_count <= 4:
        return "3 - Repeat purchaser (3-4)"
    elif order_count <= 9:
        return "4 - Frequent purchaser (5-9)"
    else:
        return "5 - Loyal / high-value purchaser (10+)"


def calculate_reference_date(valid_df, date_col="invoice_date"):
    """Reference date for recency = max valid invoice date + 1 day."""
    return valid_df[date_col].max() + pd.Timedelta(days=1)
