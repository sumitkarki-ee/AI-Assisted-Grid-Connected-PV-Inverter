# AI-Assisted Three-Phase Grid-Connected PV Inverter: Fault & Disturbance Diagnosis

![System Rating](https://img.shields.io/badge/PV_Rating-12_kWp-0A66C2?style=flat-square)
![DC Link](https://img.shields.io/badge/DC_Link-700_V-1F6FEB?style=flat-square)
![Grid](https://img.shields.io/badge/Grid-400_V_L--L_/_50_Hz-2E7D32?style=flat-square)
![Sampling](https://img.shields.io/badge/Sampling-10_kHz-6A1B9A?style=flat-square)
![Classification](https://img.shields.io/badge/Classes-0_to_4_(5--Class)-D97706?style=flat-square)
![Benchmark](https://img.shields.io/badge/Decision_Tree-94.24%25_Acc-0F766E?style=flat-square)

A reproducible MATLAB/Simulink and Python machine-learning benchmark for **5-class fault and disturbance classification** (Classes 0–4) on a **12 kWp three-phase grid-connected PV inverter** (Vdc = 700 V, 400 V L-L / 50 Hz grid, fs = 10 kHz). The workflow combines detailed Simulink circuit and control models (`PV_Inverter_Circuit.slx` and `PV_Inverter_ModelA.slx`), macro and fault-inception zoomed time-domain signatures (t = 0.50–1.10 s), and supervised classifiers evaluated across held-out simulation runs.

> **Reproduce & Inspect:** Run `generate_clean_waveforms.py` in Python or the combined Simulink export script in MATLAB to regenerate and inspect the 300-DPI circuit diagrams and 5-class waveform figures directly from the repository.

## Key Highlights

* **Physically Accurate Operating Baseline:** Nominal steady-state operation maintains a 700 V DC-link (Vdc), active power around 11.8–12 kW (Pac), and Phase-A grid current near ±24.1–24.5 A peak at 50 Hz without controller integrator windup.
* **Distinct 5-Class Fault Signatures (t = 0.50–1.10 s):** Disturbances injected between 0.50 s and 1.10 s produce separable macro DC/power shifts and zoomed Phase-A current transients across normal operation (Class 0), grid voltage sag (Class 1), AC current sensor bias (Class 2), DC-link voltage sensor bias (Class 3), and solar irradiance drop (Class 4).
* **Multi-Domain Feature & Model Benchmarking:** Combines time-domain statistical, transient, and electrical disturbance features across 1,320 held-out windows (10 unseen runs), where tree-based classifiers lead the benchmark with **Decision Tree** achieving **94.24% accuracy** and a **1.23% false alarm rate** (9 false positives out of 730 normal windows).
* **High-Recall Fault Classes & Known Edge Case:** Grid Voltage Sag (Class 1: 118/118 windows) and Solar Irradiance Drop (Class 4: 59/59 windows) achieve 100% recall in the Decision Tree confusion matrix, while mild or incipient AC current sensor bias (Class 2) accounts for the primary overlap with normal operation (58/177 windows).

## System Architecture & Models

| Model / Module | Domain / Stack | Rating & Sampling | Primary Role |
| :--- | :--- | :--- | :--- |
| PV Inverter Real Circuit (`PV_Inverter_Circuit.slx`) | MATLAB / Simulink | 12 kWp, 700 Vdc, 400 V L-L / 50 Hz | Detailed three-phase inverter power stage, filter, and grid interface |
| Model A Control & Fault Model (`PV_Inverter_ModelA.slx`) | MATLAB / Simulink | fs = 10 kHz, fault window 0.50–1.10 s | Closed-loop control dynamics and 5-class fault/disturbance injection |
| Waveform & Visual Pipeline (`generate_clean_waveforms.py` / MATLAB) | Python / MATLAB | 300 DPI, macro (0.30–1.30 s) & zoom (0.44–0.58 s) | Generates clean circuit exports and 5-class time-domain figures |
| ML Classification Suite (`03_Python_AI_ML/`) | Python | 1,320 held-out windows, 5 classes | Trains and evaluates Decision Tree, Random Forest, XGBoost, and SVM-RBF |

## Operating & Fault Classes (Classes 0–4)

| Class | Operating / Fault Condition | Disturbance Window | Key Time-Domain Signature |
| :--- | :--- | :--- | :--- |
| Class 0 | Normal Grid-Connected Operation | Baseline (0.00–1.50 s) | Steady Vdc ≈ 700 V, Pac ≈ 11.8 kW, clean 50 Hz Igrid,a ≈ ±24.1 A |
| Class 1 | Grid Voltage Sag | t = 0.50–1.10 s | Active power drops (≈ 8.5 kW), grid current rises to support power, brief DC-link swell |
| Class 2 | AC Current Sensor Bias | t = 0.50–1.10 s | DC offset shift on Phase-A current (Igrid,a) accompanied by 100 Hz power ripple |
| Class 3 | DC-Link Voltage Sensor Bias | t = 0.50–1.10 s | Step bias jump on measured Vdc with transient controller recovery |
| Class 4 | Solar Irradiance Drop | t = 0.50–1.10 s | Smooth reduction in Pac (≈ 5.9 kW) and grid current amplitude (≈ ±12 A) |

## Visual Results

### 1. Simulink Circuit & Control Architecture

**Real Circuit Topology (`Simulink_Real_Circuit_v2.png`)**

![Real Circuit Topology](05_Results/waveforms/Simulink_Real_Circuit_v2.png)

**Model A Control & Fault Architecture (`Simulink_ModelA_Architecture_v2.png`)**

![Model A Architecture](05_Results/waveforms/Simulink_ModelA_Architecture_v2.png)

### 2. Time-Domain Electrical Fault & Disturbance Signatures

![12 kWp Three-Phase PV Inverter 5-Class Waveforms](05_Results/waveforms/Fault_Waveforms_5Class_v4.png)

The left column displays macro DC-link voltage (Vdc, left axis) and active power (Pac, right axis) from 0.30 s to 1.30 s with dashed markers at fault inception (t = 0.50 s) and fault clearance (t = 1.10 s). The right column displays zoomed Phase-A grid current (Igrid,a) from 0.44 s to 0.58 s highlighting fault inception at t = 0.50 s across Classes 0–4.

### 3. Machine Learning Classifier Benchmark & Confusion Matrix

Evaluated on **1,320 held-out windows** across 10 unseen simulation runs (730 Class 0, 118 Class 1, 177 Class 2, 236 Class 3, and 59 Class 4 windows), **Decision Tree** reaches **94.24% overall accuracy** with a **1.23% false alarm rate** (9 / 730 normal windows predicted as non-normal), 100% recall on Class 1 (118/118) and Class 4 (59/59), and 58 / 177 Class 2 windows misclassified as Class 0.

| True Class \ Predicted | 0: Normal | 1: Grid Sag | 2: Ia Bias | 3: Vdc Bias | 4: Irradiance | Total True |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| 0: Normal | 721 | 0 | 7 | 2 | 0 | 730 |
| 1: Grid Sag | 0 | 118 | 0 | 0 | 0 | 118 |
| 2: Ia Bias | 58 | 0 | 119 | 0 | 0 | 177 |
| 3: Vdc Bias | 9 | 0 | 0 | 227 | 0 | 236 |
| 4: Irradiance | 0 | 0 | 0 | 0 | 59 | 59 |
| Total Predicted | 788 | 118 | 126 | 229 | 59 | 1,320 |

## Repository Structure

```text
AI-Assisted-Grid-Connected-PV-Inverter/
├── 02_MATLAB_Simulink/
│   ├── PV_Inverter_Circuit.slx                   # Detailed 12 kWp three-phase inverter circuit
│   └── PV_Inverter_ModelA.slx                   # Closed-loop control & 5-class fault model
├── 03_Python_AI_ML/                             # Feature extraction, training & benchmark scripts
├── 04_Dataset/
│   └── raw/                                     # Raw simulation CSV runs
├── 05_Results/
│   └── waveforms/
│       ├── Simulink_Real_Circuit_v2.png         # Full-width exported real circuit diagram
       ├── Simulink_ModelA_Architecture_v2.png  # Full-width exported Model A architecture
       └── Fault_Waveforms_5Class_v4.png        # Publication-grade 5-class waveform figure
├── generate_clean_waveforms.py                  # Reproducible 5-class waveform generator
└── README.md                                    # Project documentation