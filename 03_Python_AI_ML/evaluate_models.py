"""
evaluate_models.py
Evaluates all trained classifiers on held-out simulation runs and computes:
  - Accuracy, Macro Precision, Macro Recall, Macro F1-Score
  - False Alarm Rate (FAR on Class 0 Normal windows)
  - Mean Fault Detection Delay [ms]
  - Single-Window Inference Latency [us]
  - Confusion Matrix & Model Comparison Plots in ../05_Results/
"""

from pathlib import Path
import time
import joblib
import numpy as np
import pandas as pd
import matplotlib.pyplot as plt
import seaborn as sns
from sklearn.metrics import (
    accuracy_score,
    precision_score,
    recall_score,
    f1_score,
    confusion_matrix,
    classification_report,
)

CLASS_LABELS = [
    "0: Normal",
    "1: Grid Sag",
    "2: Ia Bias",
    "3: Vdc Bias",
    "4: Irradiance",
]


def compute_detection_delay_ms(test_df: pd.DataFrame, y_pred: np.ndarray, fault_onset_s: float = 0.50) -> float:
    """Computes average delay [ms] from fault onset (0.50 s) to first positive fault prediction."""
    df_eval = test_df.copy()
    df_eval["y_pred"] = y_pred
    delays = []
    for run_id, grp in df_eval.groupby("run_id"):
        true_cls = grp["fault_label"].max()
        if true_cls == 0:
            continue
        post_onset = grp[grp["window_end_s"] >= fault_onset_s].sort_values("window_end_s")
        detected = post_onset[post_onset["y_pred"] == true_cls]
        if not detected.empty:
            first_det_time = float(detected["window_end_s"].iloc[0])
            delays.append(max(0.0, (first_det_time - fault_onset_s) * 1000.0))
    return float(np.mean(delays)) if delays else float("nan")


def evaluate_all(feat_csv: Path, artifact_dir: Path, results_dir: Path):
    df = pd.read_csv(feat_csv)
    meta = joblib.load(artifact_dir / "split_metadata.joblib")
    test_idx = meta["test_idx"]
    feature_cols = meta["feature_cols"]

    test_df = df.iloc[test_idx].reset_index(drop=True)
    X_test = test_df[feature_cols].values
    y_test = test_df["fault_label"].values

    cm_dir = results_dir / "confusion_matrices"
    comp_dir = results_dir / "performance_comparison"
    cm_dir.mkdir(parents=True, exist_ok=True)
    comp_dir.mkdir(parents=True, exist_ok=True)

    summary_rows = []
    model_files = sorted(p for p in artifact_dir.glob("*.joblib") if p.name != "split_metadata.joblib")

    for mpath in model_files:
        name = mpath.stem
        model = joblib.load(mpath)

        # Measure inference time per window
        t0 = time.perf_counter()
        y_pred = model.predict(X_test)
        infer_us = ((time.perf_counter() - t0) / len(X_test)) * 1e6

        acc = accuracy_score(y_test, y_pred)
        prec = precision_score(y_test, y_pred, average="macro", zero_division=0)
        rec = recall_score(y_test, y_pred, average="macro", zero_division=0)
        f1 = f1_score(y_test, y_pred, average="macro", zero_division=0)

        # False Alarm Rate: normal windows (y==0) misclassified as fault (y_pred != 0)
        normal_mask = (y_test == 0)
        far = float(np.mean(y_pred[normal_mask] != 0)) * 100.0 if np.any(normal_mask) else 0.0
        delay_ms = compute_detection_delay_ms(test_df, y_pred)

        summary_rows.append({
            "Model": name,
            "Accuracy_%": round(acc * 100, 2),
            "Macro_Precision_%": round(prec * 100, 2),
            "Macro_Recall_%": round(rec * 100, 2),
            "Macro_F1_%": round(f1 * 100, 2),
            "False_Alarm_Rate_%": round(far, 2),
            "Detection_Delay_ms": round(delay_ms, 2),
            "Inference_us_per_win": round(infer_us, 2),
        })

        print(f"\n==================== {name} ====================")
        print(classification_report(y_test, y_pred, target_names=CLASS_LABELS, zero_division=0))

        # Plot Confusion Matrix
        cm = confusion_matrix(y_test, y_pred, labels=[0, 1, 2, 3, 4])
        plt.figure(figsize=(7, 5.5))
        sns.heatmap(
            cm, annot=True, fmt="d", cmap="Blues",
            xticklabels=CLASS_LABELS, yticklabels=CLASS_LABELS
        )
        plt.title(f"Confusion Matrix — {name} (Held-Out Runs)")
        plt.xlabel("Predicted Class")
        plt.ylabel("True Class")
        plt.tight_layout()
        plt.savefig(cm_dir / f"CM_{name}.png", dpi=200)
        plt.close()

    summary_df = pd.DataFrame(summary_rows).sort_values("Macro_F1_%", ascending=False)
    summary_csv = comp_dir / "model_comparison_metrics.csv"
    summary_df.to_csv(summary_csv, index=False)

    print("\n==================== SUMMARY COMPARISON ====================")
    print(summary_df.to_string(index=False))

    # Bar chart comparing Accuracy and Macro F1 across models
    fig, ax = plt.subplots(figsize=(8.5, 5))
    x = np.arange(len(summary_df))
    w = 0.35
    ax.bar(x - w / 2, summary_df["Accuracy_%"], width=w, label="Accuracy (%)")
    ax.bar(x + w / 2, summary_df["Macro_F1_%"], width=w, label="Macro F1-Score (%)")
    ax.set_xticks(x)
    ax.set_xticklabels(summary_df["Model"])
    ax.set_ylim(0, 108)
    ax.set_ylabel("Score (%)")
    ax.set_title("PV Inverter Fault Classification — Model Comparison")
    ax.legend()
    ax.grid(axis="y", linestyle="--", alpha=0.5)
    plt.tight_layout()
    plt.savefig(comp_dir / "Model_Comparison_Chart.png", dpi=200)
    plt.close()
    print(f"\n[Evaluate] Saved all metrics and plots to: {results_dir}")


if __name__ == "__main__":
    base_dir = Path(__file__).resolve().parent.parent
    evaluate_all(
        feat_csv=base_dir / "04_Dataset" / "processed" / "features_dataset.csv",
        artifact_dir=base_dir / "03_Python_AI_ML" / "saved_models",
        results_dir=base_dir / "05_Results",
    )