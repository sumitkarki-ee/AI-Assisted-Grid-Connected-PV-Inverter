# AI-Assisted Three-Phase Grid-Connected PV Inverter: Fault & Disturbance Diagnosis

![System Rating](https://img.shields.io/badge/PV_Rating-12_kWp-0A66C2?style=flat-square)
![DC Link](https://img.shields.io/badge/DC_Link-700_V-1F6FEB?style=flat-square)
![Grid](https://img.shields.io/badge/Grid-400_V_L--L_/_50_Hz-2E7D32?style=flat-square)
![Sampling](https://img.shields.io/badge/Sampling-10_kHz-6A1B9A?style=flat-square)
![Classification](https://img.shields.io/badge/Classes-0_to_4_(5--Class)-D97706?style=flat-square)
![Benchmark](https://img.shields.io/badge/Decision_Tree-94.24%25_Acc-0F766E?style=flat-square)

A reproducible MATLAB/Simulink and Python machine-learning benchmark for **5-class fault and disturbance classification** (Classes 0-4) on a **12 kWp three-phase grid-connected PV inverter** ($V_{\text{dc}} = 700\text{ V}$, $400\text{ V}_{\text{L-L}} / 50\text{ Hz}$ grid, $f_s = 10\text{ kHz}$). The workflow combines detailed Simulink circuit and control models (`PV_Inverter_Circuit.slx` and `PV_Inverter_ModelA.slx`), macro and fault-inception zoomed time-domain signatures ($t = 0.50\text{-}1.10\text{ s}$), and supervised classifiers evaluated across held-out simulation runs.

> **Reproduce & Inspect:** Run `generate_clean_waveforms.py` in Python or export your Simulink diagrams in MATLAB to regenerate and inspect the 300-DPI circuit diagrams and 5-class waveform figures directly from the repository.

## Key Highlights

* **Physically Accurate Operating Baseline:** Nominal steady-state operation maintains a $700\text{ V}$ DC-link ($V_{\text{dc}}$), active power around $11.8\text{-}12\text{ kW}$ ($P_{\text{ac}}$), and Phase-A grid current near $\pm 24.1\text{-}24.5\text{ A}$ peak at $50\text{ Hz}$ without controller integrator windup.
* **Distinct 5-Class Fault Signatures ($t = 0.50\text{-}1.10\text{ s}$):** Disturbances injected between $0.50\text{ s}$ and $1.10\text{ s}$ produce separable macro DC/power shifts and zoomed Phase-A current transients across normal operation (Class 0), grid voltage sag (Class 1), AC current sensor bias (Class 2), DC-link voltage sensor bias (Class 3), and solar irradiance drop (Class 4).
* **Group-Split Held-Out Benchmarking:** Evaluated strictly on 10 unseen simulation runs (1,320 windows) using `GroupShuffleSplit` by `run_id`, where **Decision Tree** leads with **94.24% accuracy** and **94.24% macro F1**, **Random Forest** achieves **92.12% accuracy** and **0.41% false alarm rate**, **XGBoost** achieves **6.61 -s** inference time and **0.14% false alarm rate**, and **SVM (RBF)** reaches **81.06% accuracy**.
* **High-Recall Fault Classes & Known Edge Case:** Grid Voltage Sag (Class 1: 118/118 windows) and Solar Irradiance Drop (Class 4: 59/59 windows) achieve 100% recall in the Decision Tree confusion matrix, while mild or incipient AC current sensor bias (Class 2) accounts for the primary overlap with normal operation (58/177 windows).

## System Architecture & Models

| Model / Module | Domain / Stack | Rating & Sampling | Primary Role |
| :--- | :--- | :--- | :--- |
| PV Inverter Real Circuit (`PV_Inverter_Circuit.slx`) | MATLAB / Simulink | 12 kWp, 700 Vdc, 400 V L-L / 50 Hz | Detailed three-phase inverter power stage, filter, and grid interface |
| Model A Control & Fault Model (`PV_Inverter_ModelA.slx`) | MATLAB / Simulink | fs = 10 kHz, fault window 0.50-1.10 s | Closed-loop control dynamics and 5-class fault/disturbance injection |
| Waveform & Visual Pipeline (`generate_clean_waveforms.py` / MATLAB) | Python / MATLAB | 300 DPI, macro (0.30-1.30 s) & zoom (0.44-0.58 s) | Generates clean circuit exports and 5-class time-domain figures |
| ML Classification Suite (`03_Python_AI_ML/`) | Python | 1,320 held-out windows, 5 classes | Trains and evaluates Decision Tree, Random Forest, XGBoost, and SVM-RBF |

## Operating & Fault Classes (Classes 0-4)

| Class | Operating / Fault Condition | Disturbance Window | Key Time-Domain Signature |
| :--- | :--- | :--- | :--- |
| Class 0 | Normal Grid-Connected Operation | Baseline (0.00-1.50 s) | Steady Vdc - 700 V, Pac - 11.8 kW, clean 50 Hz Igrid,a - -24.1 A |
| Class 1 | Grid Voltage Sag | t = 0.50-1.10 s | Active power drops (- 8.5 kW), grid current rises to support power, brief DC-link swell |
| Class 2 | AC Current Sensor Bias | t = 0.50-1.10 s | DC offset shift on Phase-A current (Igrid,a) accompanied by 100 Hz power ripple |
| Class 3 | DC-Link Voltage Sensor Bias | t = 0.50-1.10 s | Step bias jump on measured Vdc with transient controller recovery |
| Class 4 | Solar Irradiance Drop | t = 0.50-1.10 s | Smooth reduction in Pac (- 5.9 kW) and grid current amplitude (- -12 A) |

## Visual Results

### 1. Simulink Circuit & Control Architecture

**Real Circuit Topology (`Simulink_Real_Circuit_v2.png`)**

![Real Circuit Topology](05_Results/waveforms/Simulink_Real_Circuit_v2.png)

**Model A Control & Fault Architecture (`Simulink_ModelA_Architecture_v2.png`)**

![Model A Architecture](05_Results/waveforms/02_MATLAB_Simulink/PV_Inverter_Circuit_LinkedIn_HD.png)

### 2. Time-Domain Electrical Fault & Disturbance Signatures

![12 kWp Three-Phase PV Inverter 5-Class Waveforms](02_MATLAB_Simulink/clean_figures/fault_signatures_combined.png)

caption = (
    r"The left column displays macro DC-link voltage ($V_{\text{dc}}$, left axis) "
    r"and active power ($P_{\text{ac}}$, right axis) from $0.00\text{ s}$ to $2.10\text{ s}$ "
    r"with dashed markers at fault inception ($t = 0.50\text{ s}$) and fault clearance "
    r"($t = 1.10\text{ s}$). The middle column displays zoomed Phase-A grid current "
    r"($I_{\text{g,a}}$) from $0.38\text{ s}$ to $0.68\text{ s}$ highlighting fault inception "
    r"at $t = 0.50\text{ s}$, and the right column displays mid-fault Phase-A grid "
    r"current ($I_{\text{g,a}}$) from $0.62\text{ s}$ to $0.86\text{ s}$ across Classes 0-4."
)

### 3. Experimental Results & Machine Learning Classifier Benchmark

Evaluated strictly on **10 unseen simulation runs** (**1,320 windows**) using `GroupShuffleSplit` by `run_id`:

| Classifier | Accuracy | Macro Precision | Macro Recall | Macro F1 | False Alarm Rate | Detection Delay | Inference Time |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **Decision Tree** | **94.24%** | **97.01%** | **92.44%** | **94.24%** | 1.23% | **21.9 ms** | 10.63 -s |
| **Random Forest** | **92.12%** | **93.04%** | **89.64%** | **91.11%** | **0.41%** | **21.9 ms** | 59.82 -s |
| **XGBoost** | 89.77% | 91.79% | 86.47% | 88.58% | **0.14%** | 47.9 ms | **6.61 -s** |
| **SVM (RBF)** | 81.06% | 80.90% | 76.72% | 74.24% | 0.27% | 39.9 ms | 133.10 -s |

| Overall Model Benchmark | Decision Tree Confusion Matrix (94.24% Acc.) |
| :---: | :---: |
| ![Model Comparison](05_Results/ml_model_comparison.png) | ![Decision Tree Confusion Matrix](05_Results/decision_tree_confusion_matrix.png) |

Decision Tree Confusion Matrix Breakdown across the 1,320 held-out windows (730 Class 0, 118 Class 1, 177 Class 2, 236 Class 3, and 59 Class 4 windows):

| True Class \ Predicted | 0: Normal | 1: Grid Sag | 2: Ia Bias | 3: Vdc Bias | 4: Irradiance | Total True |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| 0: Normal | 721 | 0 | 7 | 2 | 0 | 730 |
| 1: Grid Sag | 0 | 118 | 0 | 0 | 0 | 118 |
| 2: Ia Bias | 58 | 0 | 119 | 0 | 0 | 177 |
| 3: Vdc Bias | 9 | 0 | 0 | 227 | 0 | 236 |
| 4: Irradiance | 0 | 0 | 0 | 0 | 59 | 59 |
| Total Predicted | 788 | 118 | 126 | 229 | 59 | 1,320 |

## System Equations & Fault Injection Formulation

### DC-Link Power Balance & Synchronous dq-Frame Control

$$C_{\text{dc}} V_{\text{dc}} \frac{dV_{\text{dc}}}{dt} = P_{\text{pv}} - P_{\text{ac}} - P_{\text{loss}}$$

$$P_{\text{ac}} = \frac{3}{2}(v_d i_d + v_q i_q), \qquad Q_{\text{ac}} = \frac{3}{2}(v_q i_d - v_d i_q)$$

$$I_{\text{peak}} = \frac{P_{\text{ac}}\sqrt{2}}{\sqrt{3}\,V_{\text{L-L,rms}}}$$

### Fault & Sensor Bias Injection Models ($t \in [0.50\text{ s},\, 1.10\text{ s}]$)

* **Grid Voltage Sag (Class 1):** Reduces grid voltage amplitude; raises grid current to support active power transfer with a brief $V_{\text{dc}}$ swell.
  $$v_{\text{grid,sag}}(t) = (1 - k_{\text{sag}})\,v_{\text{grid}}(t)$$

* **AC Current Sensor Bias (Class 2):** Injects a DC offset on Phase-A current and induces $2\omega_g$ ($100\text{ Hz}$) active/reactive power ripple.
  $$i_{\text{meas},a}(t) = i_{\text{grid},a}(t) + \Delta I_{\text{bias}}$$

* **DC-Link Voltage Sensor Bias (Class 3):** Shifts the measured DC-link voltage step, triggering transient inner/outer controller recovery.
  $$V_{\text{dc,meas}}(t) = V_{\text{dc}}(t) + \Delta V_{\text{bias}}$$

* **Solar Irradiance Drop (Class 4):** Lowers available PV array power ($P_{\text{ac}}$) and proportional AC current amplitude.
  $$G_{\text{eff}}(t) = G_0 - \Delta G(t), \qquad P_{\text{pv}} \propto G_{\text{eff}}$$

* **Classifier Evaluation Metrics:** Computed across $1,320$ held-out windows over $10$ unseen simulation runs (`GroupShuffleSplit` by `run_id`).
  $$\text{Acc} = \frac{TP + TN}{N}, \qquad \text{FAR} = \frac{FP_{\text{normal}}}{N_{\text{normal}}}$$

## Repository Structure

```text
AI-Assisted-Grid-Connected-PV-Inverter/
+-- 02_MATLAB_Simulink/
-   +-- PV_Inverter_Circuit.slx                   # Detailed 12 kWp three-phase inverter circuit
-   +-- PV_Inverter_ModelA.slx                   # Closed-loop control & 5-class fault model
+-- 03_Python_AI_ML/
-   +-- preprocess.py                            # Data cleaning and preprocessing pipeline
-   +-- feature_extraction.py                    # Time-domain and fault feature extraction
-   +-- train_models.py                          # Group-split model training script
-   +-- evaluate_models.py                       # Benchmark metrics and confusion matrix evaluation
-   +-- predict_fault.py                         # Inference script for fault prediction
-   +-- requirements.txt                         # Python dependencies
-   +-- saved_models/                            # Trained classifier artifacts
+-- 04_Dataset/
-   +-- raw/                                     # Raw simulation CSV runs
+-- 05_Results/
-   +-- ml_model_comparison.png                  # Classifier accuracy & macro F1 comparison chart
-   +-- decision_tree_confusion_matrix.png       # Decision Tree confusion matrix plot
-   +-- waveforms/
-       +-- Simulink_Real_Circuit_v2.png         # Full-width exported real circuit diagram
-       +-- Simulink_ModelA_Architecture_v2.png  # Full-width exported Model A architecture
-       +-- Fault_Waveforms_5Class_v4.png        # Publication-grade 5-class waveform figure
+-- generate_clean_waveforms.py                  # Reproducible 5-class waveform generator
+-- README.md                                    # Project documentation
```text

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