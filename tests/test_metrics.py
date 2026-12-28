import sys
from pathlib import Path
import pandas as pd

sys.path.insert(0, str(Path(__file__).parent.parent))
from src.metrics import assign_funnel_stage, calculate_reference_date

def test_assign_funnel_stage_boundaries():
    assert assign_funnel_stage(1) == "1 - One-time purchaser"
    assert assign_funnel_stage(2) == "2 - Second-time purchaser"
    assert assign_funnel_stage(3) == "3 - Repeat purchaser (3-4)"
    assert assign_funnel_stage(4) == "3 - Repeat purchaser (3-4)"
    assert assign_funnel_stage(5) == "4 - Frequent purchaser (5-9)"
    assert assign_funnel_stage(9) == "4 - Frequent purchaser (5-9)"
    assert assign_funnel_stage(10) == "5 - Loyal / high-value purchaser (10+)"
    assert assign_funnel_stage(500) == "5 - Loyal / high-value purchaser (10+)"

def test_calculate_reference_date_is_one_day_after_max():
    df = pd.DataFrame({"invoice_date": pd.to_datetime(["2011-01-01", "2011-06-15", "2011-12-09"])})
    ref = calculate_reference_date(df)
    assert ref == pd.Timestamp("2011-12-10")
