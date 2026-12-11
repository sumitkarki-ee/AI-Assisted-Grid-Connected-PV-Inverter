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

![Physical Power Circuit](05_Results/waveforms/Simulink_Real_Circuit_v2.png)

### 2. Average-Value Dynamic & Fault-Injection Model (Dataset Generation)
* **File:** `02_MATLAB_Simulink/PV_Inverter_ModelA.slx`
* **Purpose:** High-speed closed-loop $dq$-control model used to generate 37 multi-scenario fault runs (Classes 0â€“4) for machine learning training.

![Average-Value Simulink Architecture](05_Results/waveforms/Simulink_ModelA_Architecture_v2.png)

### 2. Time-Domain Electrical Fault & Disturbance Signatures
![Waveform Comparison](05_Results/waveforms/Fault_Waveforms_5Class_v4.png)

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
