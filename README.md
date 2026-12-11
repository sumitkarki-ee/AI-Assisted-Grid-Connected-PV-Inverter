# AI-Assisted Fault Detection and Classification of a Three-Phase Grid-Connected Solar PV Inverter

End-to-end power electronics simulation and machine-learning fault diagnosis pipeline built in **MATLAB/Simulink (R2024b)**, **Simscape Electrical**, and **Python 3.13**.

## System Overview
- **PV Array & Boost Stage:** 12 kWp PV array ($V_{\text{mpp}} = 500\text{ V}$) stepped up to a regulated $700\text{ V}$ DC-link ($C_{\text{dc}} = 2000\ \mu\text{F}$, $L_{\text{boost}} = 3\text{ mH}$, $f_{\text{sw}} = 10\text{ kHz}$).
- **Grid-Connected Inverter & LCL Filter:** Three-phase IGBT VSI feeding a 400 V L-L RMS, 50 Hz utility grid through a passively damped LCL filter ($L_1 = 1.5\text{ mH}$, $L_2 = 0.75\text{ mH}$, $C_f = 10\ \mu\text{F}$, $f_{\text{res}} = 2250.8\text{ Hz}$).
- **Dual Simulation Models:**
  - **Physical Switching Topology (`PV_Inverter_Circuit.slx`):** Simscape Electrical hardware-level model featuring the 12 kWp PV Array, MOSFET/Diode Boost Converter, DC-Link Capacitor, 3-Phase IGBT Universal Bridge, LCL Filter, and 3-Phase Programmable Grid Source (`powergui` Discrete solver at $T_s = 10\ \mu\text{s}$).
  - **Average-Value Dynamic Model (`PV_Inverter_ModelA.slx`):** High-speed closed-loop $dq$-control model with outer DC-link voltage PI regulation and inner current control ($f_s = 10\text{ kHz}$) used to generate multi-scenario fault datasets.
- **Event & Fault Taxonomy (Classes 0–4):**
  - `Class 0`: Normal Grid-Connected Operation
  - `Class 1`: Grid Voltage Sag (55%–85% nominal voltage)
  - `Class 2`: AC Current Sensor Bias (± DC offset on phase-A current measurement)
  - `Class 3`: DC-Link Voltage Sensor Bias (± offset on $V_{\text{dc}}$ measurement)
  - `Class 4`: Environmental Solar Irradiance Change (distinguished from electrical faults)

## Repository Structure
```text
AI-Assisted-Grid-Connected-PV-Inverter/
├── 02_MATLAB_Simulink/
│   ├── build_real_circuit.m         # Simscape Electrical physical circuit builder
│   ├── build_model_a.m              # Automated average-value Simulink model builder
│   ├── generate_dataset.m           # Multi-scenario sweep exporting 37 CSV runs
│   ├── PV_Inverter_Circuit.slx      # Switching-level Simscape Electrical circuit model
│   ├── PV_Inverter_ModelA.slx       # Closed-loop dynamic fault-injection model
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
    ├── performance_comparison/
    └── waveforms/