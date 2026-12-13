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

- **Physically Accurate Operating Baseline:** Nominal steady-state operation maintains a $700\text{ V}$ DC-link ($V_{\text{dc}}$), active power around $11.8\text{-}12\text{ kW}$ ($P_{\text{ac}}$), and Phase-A grid current near $\pm 24.1\text{-}24.5\text{ A}$ peak at $50\text{ Hz}$ without controller integrator windup.
- **Distinct 5-Class Fault Signatures ($t = 0.50\text{-}1.10\text{ s}$):** Disturbances injected between $0.50\text{ s}$ and $1.10\text{ s}$ produce separable macro DC/power shifts and zoomed Phase-A current transients across normal operation (Class 0), grid voltage sag (Class 1), AC current sensor bias (Class 2), DC-link voltage sensor bias (Class 3), and solar irradiance drop (Class 4).
- **Group-Split Held-Out Benchmarking:** Evaluated strictly on 10 unseen simulation runs (1,320 windows) using `GroupShuffleSplit` by `run_id`, where **Decision Tree** leads with **94.24% accuracy** and **94.24% macro F1**, **Random Forest** achieves **92.12% accuracy** and **0.41% false alarm rate**, **XGBoost** achieves **6.61 -s** inference time and **0.14% false alarm rate**, and **SVM (RBF)** reaches **81.06% accuracy**.
- **High-Recall Fault Classes & Known Edge Case:** Grid Voltage Sag (Class 1: 118/118 windows) and Solar Irradiance Drop (Class 4: 59/59 windows) achieve 100% recall in the Decision Tree confusion matrix, while mild or incipient AC current sensor bias (Class 2) accounts for the primary overlap with normal operation (58/177 windows).

## System Architecture & Models

| Model / Module | Domain / Stack | Rating & Sampling | Primary Role |
| :--- | :--- | :--- | :--- |
| PV Inverter Real Circuit (`PV_Inverter_Circuit.slx`) | MATLAB / Simulink | 12 kWp, 700 Vdc, 400 V L-L / 50 Hz | Detailed three-phase inverter power stage, filter, and grid interface |
| Model A Control & Fault Model (`PV_Inverter_ModelA.slx`) | MATLAB / Simulink | fs = 10 kHz, fault window 0.50-1.10 s | Closed-loop control dynamics and 5-class fault/disturbance injection |
| Waveform & Visual Pipeline (`generate_clean_waveforms.py` / MATLAB) | Python / MATLAB | 300 DPI, macro (0.00-2.10 s) & zooms (0.38-0.68 s, 0.62-0.86 s) | Generates clean circuit exports and 5-class time-domain figures |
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

![Model A Architecture](05_Results/waveforms/Simulink_ModelA_Architecture_v2.png)

### 2. Time-Domain Electrical Fault & Disturbance Signatures

![12 kWp Three-Phase PV Inverter 5-Class Waveforms](02_MATLAB_Simulink/clean_figures/fault_signatures_combined.png)

The left column displays macro DC-link voltage ($V_{\text{dc}}$, left axis) and active power ($P_{\text{ac}}$, right axis) from $0.00\text{ s}$ to $2.10\text{ s}$ with dashed markers at fault inception ($t = 0.50\text{ s}$) and fault clearance ($t = 1.10\text{ s}$). The middle column displays zoomed Phase-A grid current ($I_{\text{g,a}}$) from $0.38\text{ s}$ to $0.68\text{ s}$ highlighting fault inception at $t = 0.50\text{ s}$, and the right column displays mid-fault Phase-A grid current ($I_{\text{g,a}}$) from $0.62\text{ s}$ to $0.86\text{ s}$ across Classes 0-4.