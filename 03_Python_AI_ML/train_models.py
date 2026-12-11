"""
train_models.py
Trains Decision Tree, Random Forest, SVM (RBF), and XGBoost classifiers using
strict run-grouped splitting (GroupShuffleSplit on run_id) to prevent any
data leakage across overlapping windows from the same simulation.
"""

from pathlib import Path
import time
import joblib
import numpy as np
import pandas as pd
from sklearn.model_selection import GroupShuffleSplit
from sklearn.preprocessing import StandardScaler
from sklearn.pipeline import Pipeline
from sklearn.tree import DecisionTreeClassifier
from sklearn.ensemble import RandomForestClassifier
from sklearn.svm import SVC

try:
    from xgboost import XGBClassifier
    HAS_XGB = True
except ImportError:
    HAS_XGB = False

META_COLS = ["run_id", "window_start_s", "window_end_s", "fault_label"]


def get_models() -> dict:
    models = {
        "Decision_Tree": Pipeline([
            ("scaler", StandardScaler()),
            ("clf", DecisionTreeClassifier(max_depth=12, random_state=42)),
        ]),
        "Random_Forest": Pipeline([
            ("scaler", StandardScaler()),
            ("clf", RandomForestClassifier(
                n_estimators=200, max_depth=16, n_jobs=-1, random_state=42
            )),
        ]),
        "SVM_RBF": Pipeline([
            ("scaler", StandardScaler()),
            ("clf", SVC(C=10.0, kernel="rbf", gamma="scale", probability=True, random_state=42)),
        ]),
    }
    if HAS_XGB:
        models["XGBoost"] = Pipeline([
            ("scaler", StandardScaler()),
            ("clf", XGBClassifier(
                n_estimators=200,
                max_depth=6,
                learning_rate=0.08,
                subsample=0.85,
                colsample_bytree=0.85,
                eval_metric="mlogloss",
                random_state=42,
            )),
        ])
    return models


def train_all(feat_csv: Path, artifact_dir: Path):
    df = pd.read_csv(feat_csv)
    feature_cols = [c for c in df.columns if c not in META_COLS]

    X = df[feature_cols].values
    y = df["fault_label"].values
    groups = df["run_id"].values

    # Group-based 75% / 25% split by simulation run_id (zero window leakage)
    splitter = GroupShuffleSplit(n_splits=1, test_size=0.25, random_state=42)
    train_idx, test_idx = next(splitter.split(X, y, groups=groups))

    train_runs = np.unique(groups[train_idx])
    test_runs = np.unique(groups[test_idx])
    assert len(set(train_runs).intersection(set(test_runs))) == 0, "Data leakage detected!"

    print(f"[Train] Train runs ({len(train_runs)}): {train_runs.tolist()}")
    print(f"[Train] Test  runs ({len(test_runs)}): {test_runs.tolist()}")
    print(f"[Train] Train windows: {len(train_idx):,} | Test windows: {len(test_idx):,}")

    artifact_dir.mkdir(parents=True, exist_ok=True)
    # Save split indices and feature list for reproducible evaluation
    joblib.dump(
        {"train_idx": train_idx, "test_idx": test_idx, "feature_cols": feature_cols},
        artifact_dir / "split_metadata.joblib",
    )

    models = get_models()
    for name, pipe in models.items():
        t0 = time.perf_counter()
        pipe.fit(X[train_idx], y[train_idx])
        fit_ms = (time.perf_counter() - t0) * 1000.0
        model_path = artifact_dir / f"{name}.joblib"
        joblib.dump(pipe, model_path)
        print(f"[Train] Trained {name:<15} in {fit_ms:7.1f} ms -> saved {model_path.name}")


if __name__ == "__main__":
    base_dir = Path(__file__).resolve().parent.parent
    train_all(
        feat_csv=base_dir / "04_Dataset" / "processed" / "features_dataset.csv",
        artifact_dir=base_dir / "03_Python_AI_ML" / "saved_models",
    )