# AI-Assisted Three-Phase Grid-Connected PV Inverter: Fault & Disturbance Diagnosis

A reproducible MATLAB/Simulink and Python machine-learning benchmark for **5-class fault and disturbance classification** (Classes 0–4) on a **12 kWp three-phase grid-connected PV inverter** ($V_{\text{dc}} = 700\text{ V}$, $400\text{ V}_{\text{L-L}} / 50\text{ Hz}$ grid, $f_s = 10\text{ kHz}$). The repository integrates Simulink circuit and control models (`PV_Inverter_Circuit.slx` and `PV_Inverter_ModelA.slx`), time-domain electrical fault signatures across macro (`0.30–1.30 s`) and fault-inception zoom (`0.44–0.58 s`) windows, and supervised ML classifiers evaluated across held-out simulation runs.

## Key Highlights

* **Physically Accurate Operating Baseline:** Maintains a nominal $700\text{ V}$ DC-link ($V_{\text{dc}}$), active power around $11.8\text{–}12\text{ kW}$ ($P_{\text{ac}}$), and Phase-A grid current near $\pm 24.1\text{–}24.5\text{ A}$ peak at $50\text{ Hz}$ without controller integrator windup.
* **Distinct 5-Class Fault Signatures ($t = 0.50\text{–}1.10\text{ s}$):** Disturbances injected between $0.50\text{ s}$ and $1.10\text{ s}$ create clear macro DC/power shifts and zoomed Phase-A current signatures across normal operation (Class 0), grid voltage sag (Class 1), AC current sensor bias (Class 2), DC-link voltage sensor bias (Class 3), and solar irradiance drop (Class 4).
* **Strong Held-Out ML Performance:** Across **1,320 held-out windows** (10 unseen runs), tree-based models outperform the baseline—with **Decision Tree** achieving **94.24% accuracy** and a **~1.23% false alarm rate** on normal windows (`9` false positives out of `730` normal windows).
* **Class-Level Accuracy & Edge Case:** Both Grid Voltage Sag (Class 1: `118/118` windows) and Solar Irradiance Drop (Class 4: `59/59` windows) achieve 100% recall in the Decision Tree confusion matrix, while mild/incipient AC current sensor bias (Class 2) accounts for the primary misclassification toward normal windows (`58/177` windows).

## System Architecture & Models

| Model / Module | Domain / Stack | Rating & Sampling | Primary Role |
| :--- | :--- | :--- | :--- |
| **PV Inverter Real Circuit** (`PV_Inverter_Circuit.slx`) | MATLAB / Simulink | $12\text{ kWp}$, $700\text{ V}_{\text{dc}}$, $400\text{ V}_{\text{L-L}} / 50\text{ Hz}$ | Detailed three-phase inverter power circuit and grid interface |
| **Model A Control & Fault Model** (`PV_Inverter_ModelA.slx`) | MATLAB / Simulink | $f_s = 10\text{ kHz}$, fault window $0.50\text{–}1.10\text{ s}$ | Closed-loop inverter control and 5-class fault/disturbance injection |
| **Waveform & Visual Pipeline** (`generate_clean_waveforms.py` / MATLAB) | Python / MATLAB | 300 DPI, macro (`0.30–1.30 s`) & zoom (`0.44–0.58 s`) | Exports clean circuit diagrams and 5-class waveform figures |
| **ML Classification Suite** (`03_Python_AI_ML/`) | Python (scikit-learn / XGBoost) | 1,320 held-out windows, 5 classes | Trains and benchmarks Decision Tree, Random Forest, XGBoost, and SVM-RBF |

## Operating & Fault Classes (Classes 0–4)

| Class | Operating / Fault Condition | Disturbance Window | Key Time-Domain Signature |
| :--- | :--- | :--- | :--- |
| **Class 0** | Normal Grid-Connected Operation | Baseline ($0.00\text{–}1.50\text{ s}$) | Steady $V_{\text{dc}} \approx 700\text{ V}$, $P_{\text{ac}} \approx 11.8\text{ kW}$, sinusoidal $50\text{ Hz}$ $I_{\text{grid,a}} \approx \pm 24.1\text{ A}$ |
| **Class 1** | Grid Voltage Sag | $t = 0.50\text{–}1.10\text{ s}$ | Active power drops ($\approx 8.5\text{ kW}$), grid current rises for power transfer, brief DC-link swell |
| **Class 2** | AC Current Sensor Bias | $t = 0.50\text{–}1.10\text{ s}$ | DC offset shift on Phase-A current ($I_{\text{grid,a}}$) with $100\text{ Hz}$ power oscillation |
| **Class 3** | DC-Link Voltage Sensor Bias | $t = 0.50\text{–}1.10\text{ s}$ | Step bias jump on measured $V_{\text{dc}}$ with transient controller recovery |
| **Class 4** | Solar Irradiance Drop | $t = 0.50\text{–}1.10\text{ s}$ | Smooth reduction in $P_{\text{ac}}$ ($\approx 5.9\text{ kW}$) and grid current amplitude ($\approx \pm 12\text{ A}$) |

## Visual Results

### 1. Simulink Circuit & Control Architecture

| Real Circuit Topology (`Simulink_Real_Circuit_v2.png`) | Model A Architecture (`Simulink_ModelA_Architecture_v2.png`) |
| :---: | :---: |
| ![Real Circuit Topology](05_Results/waveforms/Simulink_Real_Circuit_v2.png) | ![Model A Architecture](05_Results/waveforms/Simulink_ModelA_Architecture_v2.png) |

### 2. Time-Domain Electrical Fault & Disturbance Signatures

![12 kWp Three-Phase PV Inverter 5-Class Waveforms](05_Results/waveforms/Fault_Waveforms_5Class_v4.png)

Left column shows macro DC-link voltage ($V_{\text{dc}}$, left axis) and active power ($P_{\text{ac}}$, right axis) from $0.30\text{ s}$ to $1.30\text{ s}$ with fault window markers at $t = 0.50\text{ s}$ and $t = 1.10\text{ s}$. Right column shows zoomed Phase-A grid current ($I_{\text{grid,a}}$) from $0.44\text{ s}$ to $0.58\text{ s}$ highlighting fault inception at $t = 0.50\text{ s}$.

### 3. Machine Learning Classifier Benchmark & Confusion Matrices

* **Held-Out Evaluation Set:** **1,320 windows** across 10 unseen simulation runs (`730` Class 0, `118` Class 1, `177` Class 2, `236` Class 3, and `59` Class 4 windows).
* **Decision Tree Summary:** **94.24% overall accuracy**, **~1.23% false alarm rate** (`9 / 730` normal windows predicted as non-normal), 100% recall on Class 1 (`118/118`) and Class 4 (`59/59`), and `58 / 177` Class 2 windows classified as Class 0.

| True Class \ Predicted | 0: Normal | 1: Grid Sag | 2: Ia Bias | 3: Vdc Bias | 4: Irradiance | Total True |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **0: Normal** | 721 | 0 | 7 | 2 | 0 | 730 |
| **1: Grid Sag** | 0 | 118 | 0 | 0 | 0 | 118 |
| **2: Ia Bias** | 58 | 0 | 119 | 0 | 0 | 177 |
| **3: Vdc Bias** | 9 | 0 | 0 | 227 | 0 | 236 |
| **4: Irradiance** | 0 | 0 | 0 | 0 | 59 | 59 |
| **Total Predicted** | 788 | 118 | 126 | 229 | 59 | **1,320** |

*(If you also have a saved benchmark/confusion-matrix figure in `05_Results/`, embed it here with `![ML Benchmark](05_Results/<your_ml_plot_filename>.png)`.)*

## Repository Structure

```text
AI-Assisted-Grid-Connected-PV-Inverter/
├── 02_MATLAB_Simulink/
│   ├── PV_Inverter_Circuit.slx                  # Detailed 12 kWp three-phase inverter circuit
│   └── PV_Inverter_ModelA.slx                  # Control & 5-class fault simulation model
├── 03_Python_AI_ML/                            # Feature extraction, training & evaluation scripts
├── 04_Dataset/
│   └── raw/                                    # Raw simulation CSV runs
├── 05_Results/
│   └── waveforms/
│       ├── Simulink_Real_Circuit_v2.png        # Exported real circuit diagram
│       ├── Simulink_ModelA_Architecture_v2.png # Exported Model A architecture diagram
│       └── Fault_Waveforms_5Class_v4.png       # Publication-grade 5-class waveform figure
├── generate_clean_waveforms.py                 # Reproducible 5-class waveform generator
└── README.md                                   # Project documentation
