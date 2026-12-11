"""
feature_extraction.py
Extracts 1-cycle (20 ms = 200 samples at 10 kHz) sliding-window electrical and
statistical features from each independent simulation run.
Preserves run_id so downstream train/test splitting prevents data leakage.
"""

from pathlib import Path
import numpy as np
import pandas as pd
from scipy.stats import skew, kurtosis

SIGNAL_COLS = ["P_pv_W", "V_dc_V", "V_grid_a_V", "I_grid_a_A", "I_d_A", "P_ac_W"]


def _window_stats(x: np.ndarray, prefix: str) -> dict:
    mean_val = float(np.mean(x))
    std_val = float(np.std(x))
    rms_val = float(np.sqrt(np.mean(x ** 2)))
    min_val = float(np.min(x))
    max_val = float(np.max(x))
    ptp_val = max_val - min_val
    skew_val = float(skew(x)) if std_val > 1e-9 else 0.0
    kurt_val = float(kurtosis(x)) if std_val > 1e-9 else 0.0
    roc_max = float(np.max(np.abs(np.diff(x))))
    return {
        f"{prefix}_mean": mean_val,
        f"{prefix}_std": std_val,
        f"{prefix}_rms": rms_val,
        f"{prefix}_min": min_val,
        f"{prefix}_max": max_val,
        f"{prefix}_ptp": ptp_val,
        f"{prefix}_skew": skew_val,
        f"{prefix}_kurt": kurt_val,
        f"{prefix}_roc_max": roc_max,
    }


def extract_features(
    clean_csv: Path,
    out_csv: Path,
    window_size: int = 200,   # 20 ms = 1 fundamental 50 Hz cycle at 10 kHz
    step_size: int = 100,     # 10 ms stride (50% overlap)
    v_dc_nom: float = 700.0,
) -> pd.DataFrame:
    df = pd.read_csv(clean_csv)
    feature_rows = []

    for run_id, run_df in df.groupby("run_id", sort=True):
        run_df = run_df.sort_values("time_s").reset_index(drop=True)
        n = len(run_df)

        for start in range(0, n - window_size + 1, step_size):
            end = start + window_size
            win = run_df.iloc[start:end]

            # Assign window label by majority vote; skip ambiguous boundary transitions (<80% pure)
            labels = win["fault_label"].values
            vals, counts = np.unique(labels, return_counts=True)
            maj_idx = int(np.argmax(counts))
            if counts[maj_idx] / window_size < 0.80:
                continue

            row = {
                "run_id": int(run_id),
                "window_start_s": float(win["time_s"].iloc[0]),
                "window_end_s": float(win["time_s"].iloc[-1]),
                "fault_label": int(vals[maj_idx]),
            }

            # Standard time-domain statistics per channel
            for col in SIGNAL_COLS:
                row.update(_window_stats(win[col].values, col))

            # Domain-specific Power Electronics features
            v_dc = win["V_dc_V"].values
            i_ga = win["I_grid_a_A"].values
            v_ga = win["V_grid_a_V"].values
            p_pv = win["P_pv_W"].values

            # 1. DC-link voltage deviation from 700 V reference
            row["vdc_dev_700"] = float(np.mean(v_dc) - v_dc_nom)
            row["vdc_abs_dev_700"] = float(np.mean(np.abs(v_dc - v_dc_nom)))

            # 2. AC current DC offset & crest/ripple ratio
            i_rms = max(float(np.sqrt(np.mean(i_ga ** 2))), 1e-6)
            row["iga_dc_offset_ratio"] = float(np.mean(i_ga)) / i_rms
            row["iga_crest_factor"] = float(np.max(np.abs(i_ga))) / i_rms

            # 3. Fundamental 50 Hz FFT energy ratio for grid voltage & current
            fft_i = np.abs(np.fft.rfft(i_ga - np.mean(i_ga)))
            fft_v = np.abs(np.fft.rfft(v_ga - np.mean(v_ga)))
            # Bin 1 corresponds to 1 / 0.02 s = 50 Hz
            row["iga_fund_50hz"] = float(fft_i[1]) / window_size
            row["vga_fund_50hz"] = float(fft_v[1]) / window_size
            row["iga_thd_proxy"] = float(np.sqrt(np.sum(fft_i[2:] ** 2))) / max(float(fft_i[1]), 1e-6)

            # 4. PV-to-AC active power conversion balance
            row["power_balance_diff"] = float(np.mean(p_pv) - np.mean(win["P_ac_W"].values))

            feature_rows.append(row)

    feat_df = pd.DataFrame(feature_rows)
    out_csv.parent.mkdir(parents=True, exist_ok=True)
    feat_df.to_csv(out_csv, index=False)

    print(f"[Features] Extracted {len(feat_df):,} windows x {feat_df.shape[1] - 4} features.")
    print(f"[Features] Saved feature matrix to: {out_csv}")
    return feat_df


if __name__ == "__main__":
    base_dir = Path(__file__).resolve().parent.parent
    extract_features(
        clean_csv=base_dir / "04_Dataset" / "processed" / "clean_timeseries.csv",
        out_csv=base_dir / "04_Dataset" / "processed" / "features_dataset.csv",
    )