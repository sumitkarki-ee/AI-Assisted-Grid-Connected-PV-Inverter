# AI-Assisted Fault Detection and Classification of a Three-Phase Grid-Connected Solar PV Inverter

End-to-end power electronics simulation and machine-learning fault diagnosis pipeline built in **MATLAB/Simulink (R2024b)** and **Python 3.13**.

## System Overview
- **PV Array & Boost Stage:** 12 kWp PV array ($V_{\text{mpp}} = 500\text{ V}$) stepped up to a regulated $700\text{ V}$ DC-link ($C_{\text{dc}} = 2000\text{ }\mu\text{F}$).
- **Grid-Connected Inverter & LCL Filter:** Three-phase VSI feeding a $400\text{ V}_{\text{LL,rms}}$, $50\text{ Hz}$ utility grid through a passively damped LCL filter ($L_1 = 1.5\text{ mH}, L_2 = 0.75\text{ mH}, C_f = 10\text{ }\mu\text{F}, f_{\text{res}} = 2250.8\text{ Hz}$).
- **Closed-Loop Digital Control:** Outer DC-link voltage PI controller generating active current reference $I_d^*$ with inner current regulation at $10\text{ kHz}$ sampling ($T_s = 100\text{ }\mu\text{s}$).
- **Event & Fault Taxonomy (Classes 0–4):**
  - `Class 0`: Normal Grid-Connected Operation
  - `Class 1`: Grid Voltage Sag (55%–85% nominal voltage)
  - `Class 2`: AC Current Sensor Bias ($\pm$ DC offset on phase-A current measurement)
  - `Class 3`: DC-Link Voltage Sensor Bias ($\pm$ offset on $V_{\text{dc}}$ measurement)
  - `Class 4`: Environmental Solar Irradiance Change (distinguished from electrical faults)

## Repository Structure
```text
AI-Assisted-Grid-Connected-PV-Inverter/
├── 02_MATLAB_Simulink/
│   ├── build_model_a.m              # Automated Simulink R2024b model builder
│   ├── generate_dataset.m           # Multi-scenario sweep exporting 37 CSV runs
│   ├── PV_Inverter_ModelA.slx       # Compiled closed-loop Simulink model
│   └── functions/
│       └── init_system_params.m     # Electrical & control parameter definitions
├── 03_Python_AI_ML/
│   ├── requirements.txt
│   ├── preprocess.py                # Startup transient removal & dataset consolidation
│   ├── feature_extraction.py        # 20 ms (1-cycle) time & FFT feature engineering (62 features)
│   ├── train_models.py              # Run-grouped training (zero window data leakage)
│   ├── evaluate_models.py           # Confusion matrices, FAR, detection delay & latency
│   └── predict_fault.py             # Window-by-window fault diagnostic inference
├── 04_Dataset/
│   ├── dataset_manifest.csv
│   ├── raw/                         # 37 independent simulation runs (15,001 rows each)
│   └── processed/                   # Clean time-series & 4,892 windowed feature vectors
└── 05_Results/
    ├── confusion_matrices/
    └── performance_comparison/
```

## Experimental Results (Held-Out Simulation Runs)
Evaluated strictly on 10 unseen simulation runs (1,320 windows) using `GroupShuffleSplit` by `run_id`:

| Classifier | Accuracy | Macro Precision | Macro Recall | Macro F1 | False Alarm Rate | Detection Delay | Inference Time |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **Decision Tree** | **94.24%** | **97.01%** | **92.44%** | **94.24%** | 1.23% | **21.9 ms** | 10.63 µs |
| **Random Forest** | **92.12%** | **93.04%** | **89.64%** | **91.11%** | **0.41%** | **21.9 ms** | 59.82 µs |
| **XGBoost** | 89.77% | 91.79% | 86.47% | 88.58% | **0.14%** | 47.9 ms | **6.61 µs** |
| **SVM (RBF)** | 81.06% | 80.90% | 76.72% | 74.24% | 0.27% | 39.9 ms | 133.10 µs |

## Quick Start
1. **Generate Simulink Model & Dataset (MATLAB R2024b):**
   ```matlab
   cd 02_MATLAB_Simulink
   run('build_model_a.m')
   run('generate_dataset.m')
   ```
2. **Train & Evaluate ML Classifiers (Python 3.x):**
   ```bash
   cd 03_Python_AI_ML
   pip install -r requirements.txt
   python preprocess.py
   python feature_extraction.py
   python train_models.py
   python evaluate_models.py
   python predict_fault.py
   ```