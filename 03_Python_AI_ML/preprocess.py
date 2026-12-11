"""
preprocess.py
Loads raw MATLAB/Simulink CSV runs from ../04_Dataset/raw/, verifies schema,
handles any missing/NaN values, removes initial startup transient (t < 0.15 s),
and saves a clean consolidated dataset to ../04_Dataset/processed/clean_timeseries.parquet.
"""

from pathlib import Path
import pandas as pd
import numpy as np

EXPECTED_COLS = [
    "run_id",
    "time_s",
    "P_pv_W",
    "V_dc_V",
    "V_grid_a_V",
    "I_grid_a_A",
    "I_d_A",
    "P_ac_W",
    "Irradiance_Wm2",
    "fault_label",
]

CLASS_NAMES = {
    0: "Normal",
    1: "Grid_Voltage_Sag",
    2: "AC_Current_Sensor_Bias",
    3: "DC_Link_Voltage_Sensor_Bias",
    4: "Irradiance_Change",
}


def run_preprocessing(
    raw_dir: Path,
    processed_dir: Path,
    startup_cutoff_s: float = 0.15,
) -> pd.DataFrame:
    csv_files = sorted(raw_dir.glob("run_*.csv"))
    if not csv_files:
        raise FileNotFoundError(f"No run_*.csv files found in {raw_dir}")

    frames = []
    for fpath in csv_files:
        df = pd.read_csv(fpath)
        missing_cols = set(EXPECTED_COLS) - set(df.columns)
        if missing_cols:
            raise ValueError(f"{fpath.name} missing required columns: {missing_cols}")

        # Handle any missing values via linear interpolation + forward/backward fill
        if df.isna().sum().sum() > 0:
            df = df.interpolate(method="linear").bfill().ffill()

        # Trim initial simulation startup transient
        df = df[df["time_s"] >= startup_cutoff_s].copy()
        df["fault_label"] = df["fault_label"].round().astype(int)
        df["run_id"] = df["run_id"].round().astype(int)
        frames.append(df)

    full_df = pd.concat(frames, ignore_index=True)
    processed_dir.mkdir(parents=True, exist_ok=True)

    out_path = processed_dir / "clean_timeseries.csv"
    full_df.to_csv(out_path, index=False)

    print(f"[Preprocess] Loaded {len(csv_files)} runs -> {len(full_df):,} clean samples.")
    print("[Preprocess] Sample distribution by class:")
    for cls_id, count in full_df["fault_label"].value_counts().sort_index().items():
        print(f"  Class {cls_id} ({CLASS_NAMES.get(cls_id, 'Unknown')}): {count:,} rows")
    print(f"[Preprocess] Saved consolidated time-series to: {out_path}")
    return full_df


if __name__ == "__main__":
    base_dir = Path(__file__).resolve().parent.parent
    run_preprocessing(
        raw_dir=base_dir / "04_Dataset" / "raw",
        processed_dir=base_dir / "04_Dataset" / "processed",
    )