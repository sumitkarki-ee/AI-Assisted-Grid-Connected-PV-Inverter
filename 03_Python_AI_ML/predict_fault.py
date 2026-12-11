"""
predict_fault.py
Inference script for diagnosing an unseen simulation CSV file window-by-window
using the best saved classifier (Random Forest by default).
"""

import sys
from pathlib import Path
import joblib
import numpy as np
import pandas as pd
from feature_extraction import SIGNAL_COLS, _window_stats

CLASS_DESCRIPTIONS = {
    0: "Class 0: Normal Grid-Connected Operation",
    1: "Class 1: Electrical Fault — Grid Voltage Sag",
    2: "Class 2: Sensor Fault — AC Current Sensor Bias",
    3: "Class 3: Sensor Fault — DC-Link Voltage Sensor Bias",
    4: "Class 4: Environmental Disturbance — Solar Irradiance Change",
}


def predict_csv(csv_path: Path, model_path: Path, meta_path: Path):
    model = joblib.load(model_path)
    meta = joblib.load(meta_path)
    feature_cols = meta["feature_cols"]

    df = pd.read_csv(csv_path)
    df = df[df["time_s"] >= 0.15].reset_index(drop=True)

    window_size = 200
    step_size = 100
    rows = []
    timestamps = []

    for start in range(0, len(df) - window_size + 1, step_size):
        win = df.iloc[start : start + window_size]
        row = {}
        for col in SIGNAL_COLS:
            row.update(_window_stats(win[col].values, col))

        v_dc = win["V_dc_V"].values
        i_ga = win["I_grid_a_A"].values
        v_ga = win["V_grid_a_V"].values
        p_pv = win["P_pv_W"].values

        row["vdc_dev_700"] = float(np.mean(v_dc) - 700.0)
        row["vdc_abs_dev_700"] = float(np.mean(np.abs(v_dc - 700.0)))
        i_rms = max(float(np.sqrt(np.mean(i_ga ** 2))), 1e-6)
        row["iga_dc_offset_ratio"] = float(np.mean(i_ga)) / i_rms
        row["iga_crest_factor"] = float(np.max(np.abs(i_ga))) / i_rms
        fft_i = np.abs(np.fft.rfft(i_ga - np.mean(i_ga)))
        fft_v = np.abs(np.fft.rfft(v_ga - np.mean(v_ga)))
        row["iga_fund_50hz"] = float(fft_i[1]) / window_size
        row["vga_fund_50hz"] = float(fft_v[1]) / window_size
        row["iga_thd_proxy"] = float(np.sqrt(np.sum(fft_i[2:] ** 2))) / max(float(fft_i[1]), 1e-6)
        row["power_balance_diff"] = float(np.mean(p_pv) - np.mean(win["P_ac_W"].values))

        rows.append([row[c] for c in feature_cols])
        timestamps.append((float(win["time_s"].iloc[0]), float(win["time_s"].iloc[-1])))

    X = np.array(rows)
    preds = model.predict(X)
    probs = model.predict_proba(X)

    print(f"Diagnostic Report for: {csv_path.name}")
    print("-" * 72)
    for (t0, t1), cls_id, prob_vec in zip(timestamps, preds, probs):
        if cls_id != 0:
            conf = float(np.max(prob_vec)) * 100.0
            print(f"  [{t0:5.2f}s - {t1:5.2f}s] DETECTED -> {CLASS_DESCRIPTIONS[int(cls_id)]} (Conf: {conf:.1f}%)")


if __name__ == "__main__":
    base_dir = Path(__file__).resolve().parent.parent
    sample_file = (
        Path(sys.argv[1])
        if len(sys.argv) > 1
        else base_dir / "04_Dataset" / "raw" / "run_08_class1_GridSag.csv"
    )
    predict_csv(
        csv_path=sample_file,
        model_path=base_dir / "03_Python_AI_ML" / "saved_models" / "Random_Forest.joblib",
        meta_path=base_dir / "03_Python_AI_ML" / "saved_models" / "split_metadata.joblib",
    )