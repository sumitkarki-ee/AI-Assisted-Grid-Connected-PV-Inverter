# AI-Assisted Fault Detection and Classification of a Three-Phase Grid-Connected Solar PV Inverter

End-to-end power electronics simulation and machine-learning fault diagnosis pipeline built in **MATLAB/Simulink (R2024b)** and **Python 3.13**.

## System Overview
- **PV Array & Boost Stage:** 12 kWp PV array ($V_{\text{mpp}} = 500\text{ V}$) stepped up to a regulated $700\text{ V}$ DC-link ($C_{\text{dc}} = 2000\ \mu\text{F}$).
- **Grid-Connected Inverter & LCL Filter:** Three-phase VSI feeding a 400 V L-L RMS, 50 Hz utility grid through a passively damped LCL filter ($L_1 = 1.5\text{ mH}$, $L_2 = 0.75\text{ mH}$, $C_f = 10\ \mu\text{F}$, $f_{\text{res}} = 2250.8\text{ Hz}$).
- **Closed-Loop Digital Control:** Outer DC-link voltage PI controller generating active current reference ($I_d^*$) with inner current regulation at 10 kHz sampling ($T_s = 100\ \mu\text{s}$).
- **Event & Fault Taxonomy (Classes 0â€“4):**
  - `Class 0`: Normal Grid-Connected Operation
  - `Class 1`: Grid Voltage Sag (55%â€“85% nominal voltage)
  - `Class 2`: AC Current Sensor Bias (Â± DC offset on phase-A current measurement)
  - `Class 3`: DC-Link Voltage Sensor Bias (Â± offset on $V_{\text{dc}}$ measurement)
  - `Class 4`: Environmental Solar Irradiance Change (distinguished from electrical faults)

## Repository Structure
```text
AI-Assisted-Grid-Connected-PV-Inverter/
â”œâ”€â”€ 02_MATLAB_Simulink/
â”‚   â”œâ”€â”€ build_model_a.m              # Automated Simulink R2024b model builder
â”‚   â”œâ”€â”€ generate_dataset.m           # Multi-scenario sweep exporting 37 CSV runs
â”‚   â”œâ”€â”€ PV_Inverter_ModelA.slx       # Compiled closed-loop Simulink model
â”‚   â””â”€â”€ functions/
â”‚       â””â”€â”€ init_system_params.m     # Electrical & control parameter definitions
â”œâ”€â”€ 03_Python_AI_ML/
â”‚   â”œâ”€â”€ requirements.txt
â”‚   â”œâ”€â”€ preprocess.py                # Startup transient removal & dataset consolidation
â”‚   â”œâ”€â”€ feature_extraction.py        # 20 ms (1-cycle) time & FFT feature engineering (62 features)
â”‚   â”œâ”€â”€ train_models.py              # Run-grouped training (zero window data leakage)
â”‚   â”œâ”€â”€ evaluate_models.py           # Confusion matrices, FAR, detection delay & latency
â”‚   â””â”€â”€ predict_fault.py             # Window-by-window fault diagnostic inference
â”œâ”€â”€ 04_Dataset/
â”‚   â”œâ”€â”€ dataset_manifest.csv
â”‚   â”œâ”€â”€ raw/                         # 37 independent simulation runs (15,001 rows each)
â”‚   â””â”€â”€ processed/                   # Clean time-series & 4,892 windowed feature vectors
â””â”€â”€ 05_Results/
    â”œâ”€â”€ confusion_matrices/
    â””â”€â”€ performance_comparison/
```

## Experimental Results (Held-Out Simulation Runs)
Evaluated strictly on 10 unseen simulation runs (1,320 windows) using `GroupShuffleSplit` by `run_id`:

| Classifier | Accuracy | Macro Precision | Macro Recall | Macro F1 | False Alarm Rate | Detection Delay | Inference Time |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **Decision Tree** | **94.24%** | **97.01%** | **92.44%** | **94.24%** | 1.23% | **21.9 ms** | 10.63 Âµs |
| **Random Forest** | **92.12%** | **93.04%** | **89.64%** | **91.11%** | **0.41%** | **21.9 ms** | 59.82 Âµs |
| **XGBoost** | 89.77% | 91.79% | 86.47% | 88.58% | **0.14%** | 47.9 ms | **6.61 Âµs** |
| **SVM (RBF)** | 81.06% | 80.90% | 76.72% | 74.24% | 0.27% | 39.9 ms | 133.10 Âµs |

## System Architecture & Visual Results

### 1. Physical Power Electronics Topology (Simscape Electrical)
* **File:** `02_MATLAB_Simulink/PV_Inverter_Circuit.slx`
* **Components:** 12 kWp Solar PV Array, DC-DC Boost Converter ($L_{\text{boost}} = 3\text{ mH}$, $10\text{ kHz}$ MOSFET), $2000\ \mu\text{F}$ DC-Link ($700\text{ V}$), 3-Phase IGBT VSI, LCL Filter, and $400\text{ V} / 50\text{ Hz}$ Utility Grid.

![Physical Power Circuit](05_Results/waveforms/Simulink_Real_Circuit.png?v=3)

### 2. Average-Value Dynamic & Fault-Injection Model (Dataset Generation)
* **File:** `02_MATLAB_Simulink/PV_Inverter_ModelA.slx`
* **Purpose:** High-speed closed-loop $dq$-control model used to generate 37 multi-scenario fault runs (Classes 0â€“4) for machine learning training.

![Average-Value Simulink Architecture](05_Results/waveforms/Simulink_ModelA_Architecture.png?v=3)

### 2. Time-Domain Electrical Fault & Disturbance Signatures
![Waveform Comparison](05_Results/waveforms/Fault_Waveforms_5Class.png?v=3)

### 3. Machine Learning Classifier Benchmark & Confusion Matrices
| Overall Model Benchmark | Decision Tree Confusion Matrix (94.24% Acc.) |
| :---: | :---: |
| ![Model Comparison](05_Results/performance_comparison/Model_Comparison_Chart.png?v=3) | ![Decision Tree CM](05_Results/confusion_matrices/CM_Decision_Tree.png?v=3) |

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
