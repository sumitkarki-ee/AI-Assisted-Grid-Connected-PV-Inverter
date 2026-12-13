# PROJECT AUDIT: Multi-Domain Transient and Grid-Forming Control Benchlight on the WSCC 9-Bus System

## 1. Project File Structure

```
BE---Final-year-project/
├── .github/workflows/ci.yml                    # Automated MATLAB unit tests
├── +wscc9/                                     # Namespaced MATLAB package
│   ├── loadBenchmarkData.m                     # Validated CSV dataset loader
│   └── plotAll10KPIs.m                         # 300-DPI 2x5 KPI comparison generator
├── dashboard/                                  # Interactive web explorer
│   └── index.html
├── models/                                     # Simulink (.slx) models & parameter (.mat) files
│   ├── WSCC01.slx                              # Phasor-base benchmark model
│   ├── finalmodel1.slx                         # Model 1: GFL PV inverter (EMT)
│   ├── finalmodel2.slx                         # Model 2: RoCoF-VSG (EMT)
│   ├── finalmodel3.slx                         # Model 3: Synchronverter (EMT)
│   ├── finalmodel2.mat                         # Model 2 workspace variables
│   └── finalmodel3.mat                         # Model 3 workspace variables
├── results/                                    # Simulation results and figures
│   ├── reviewer_fixed_all_scenarios.csv        # Complete S1–S4 KPIs (16 rows)
│   ├── decoupled_H_D_sensitivity.csv           # 32-point (H, D) sweep data
│   ├── multi_scenario_benchmark.png            # Cross-scenario comparative figure
│   ├── s3_weak_grid_collapse.png               # Weak-grid collapse & timestep verification
│   ├── decoupled_H_D_sensitivity.png           # Parametric (H, D) sensitivity map
│   └── all_10_kpis_comparison.png              # All 10 KPIs grouped comparison
├── scripts/                                    # Simulation driver and KPI extraction scripts
│   ├── fix_all_reviewer_issues.m               # Model fixes and calibration
│   ├── run_vsg_kpi.m                           # VSG KPI extraction pipeline
│   ├── run_synchronverter_kpi.m                # Synchronverter KPI extraction
│   ├── repair_and_verify.py                    # Audit/verification Python script
│   ├── build_verified_paper_assets.py          # Paper asset builder
│   ├── generate_paper.py                       # LaTeX paper generator
│   ├── polish_final_manuscript.py              # Manuscript polisher
│   └── ... (15+ additional scripts)
├── tests/                                      # MATLAB unit tests
│   └── BenchmarkVerificationTest.m
├── paper.tex                                   # LaTeX source (IEEE Transactions format)
├── paper_orchestra_input/                      # Input assets for paper generation
│   └── ...
├── paper_orchestra_output/                     # Generated paper assets
│   └── ...
├── data/                                       # Computed KPI result matrices
│   ├── model0_kpis.mat                         # Model 0 KPI structure
│   ├── model1_kpis.mat                         # Model 1 KPI structure
│   ├── model2_kpis.mat                         # Model 2 KPI structure
│   └── model3_kpis.mat                         # Model 3 KPI structure
├── demo_all.m                                  # Master table printer
├── plot_all_10_kpis.m                          # KPI figure generator
├── startup.m                                   # Path configuration & Simulink cache setup
├── references.bib                              # Bibliography
└── README.md                                   # Project overview and results summary
```

## 3. Simulation Execution Procedure

1. Standard Workflow:
2. Path Initialization: Run startup.m which:
   - Sets the root directory path
   - Adds models/ and scripts/ to the MATLAB path
   - Configures Simulink file generation cache folder (_sim_cache)
   - Enables Simulink Data Inspector logging
3. Model Loading: Each model is loaded and simulated with specific configurations:
   - Model 0 (WSCC01): Phasor domain, fixed-step solver
   - Model 1 (finalmodel1): EMT domain, variable-step solver
   - Model 2 (finalmodel2): EMT domain, variable-step solver
   - Model 3 (finalmodel3): EMT domain, variable-step solver
4. Solver Configuration (from fix_all_reviewer_issues.m):
   - Sample time: 50 μs (20 kHz) for EMT models
   - Simulation stop time: 110 s
   - Disturbance timing: Bus 5 +30 MW step at t = 50 s
   - Pre-disturbance window: 35 s for steady-state initialization
5. Contingency Scenarios (S1-S4):
   - S1: +30 MW load step at Bus 5 (t = 50 s)
   - S2: -45 MW load shedding at Bus 5 (t = 50 s)
   - S3: +30 MW load step at Bus 5 with weak grid (2× line impedance, SCR ≈ 1.5)
   - S4: +30 MW load step at Bus 5 with high RES penetration (100 MVA base)
6. Parallel Execution: The fix_all_reviewer_issues.m script runs 17 simulations in parallel using MATLAB parpool:
   - 4 models × 4 scenarios + 1 extra S3 25 μs check
   - Worker processes with individual cache folders
7. KPI Extraction: After simulation, dedicated KPI scripts extract:
   - Frequency nadir, zenith, max deviation
   - RoCoF (500 ms window)
   - Frequency settling time
   - Damping ratio
   - Power surge/overshoot
   - PCC voltage/current deviation
   - THDv and THDi

## 4. Controller Parameter Inventory

### Model 2 (RoCoF-VSG) Parameters:

| Parameter | Value | Description |
|-----------|-------|-------------|
| H (Virtual Inertia) | 5.0 s | Virtual inertia constant |
| Dpu (Damping Coefficient) | 80 pu | Power damping on 11 MVA base |
| krocof (RoCoF Gain) | Not explicitly specified in available docs |
| J (Inertia Constant) | 2·H·Srated/wn² | Derived from H |
| D (Damping Constant) | Dpu·Srated/wn² | Derived from Dpu |
| ωn (Base Angular Frequency) | 2π·60 rad/s | Nominal frequency |
| Rs, Ls (Inverter-side LCL) | 2.9091e-5 H, 1.9292e-6 H | 0.05 pu on 11 MVA/400 V base |
| Rg, Lg (Grid-side LCL) | 2.9091e-5 H, 1.1575e-6 H | 0.03 pu on 11 MVA/400 V base |
| Cf, C2 (Filter Capacitance) | 0.0091183 F, 0.0091183 F | 0.05 pu on 11 MVA/400 V base |
| Rd (Active Damping) | 0.0029691 | LCL resonance damping |
| ωci (Inner Current Bandwidth) | 2π·500 rad/s | 500 Hz |
| ωcv (Outer Voltage Bandwidth) | ωci/5 = 2π·100 rad/s | 100 Hz |
| Kip, Kvp, Kvi (Current Loop Gains) | ωci·Ls, ωcv·Cf, Kvp·(ωcv/4) | PI controller gains |
| Kq (Q-V Droop Gain) | 0.05·Vnpeak/Srated | 5% Q-V droop |

### Model 3 (Synchronverter) Parameters:

| Parameter | Value | Description |
|-----------|-------|-------------|
| J (Virtual Moment of Inertia) | 154.81 kg·m² | On 11 MVA/400 V base |
| Dp (Frequency Droop/Damping) | 6192.4 N·m·s | Derived from Dpu = 80 pu |
| Dq (Voltage Droop Coefficient) | 6.736×10⁵ VAr/V | On 11 MVA base |
| τv (Voltage Loop Time Constant) | 0.02 s | |
| Kv (Voltage Loop Gain) | τv·ωn·Dq | |
| H (Equivalent Inertia) | 8 s (implied by J = 2·H·Srated/wn²) | |
| ωn (Base Angular Frequency) | 2π·60 rad/s | Nominal frequency |
| Current limiting: sqrt(id² + iq²) ≤ Imax | Not explicitly configured in available docs | |

### Model 1 (GFL PV Inverter) Parameters:
- PLL bandwidth and time constant
- Current control gains (inner loop, outer voltage loop)
- DC-link capacitor size
- Modulation index limit


## 5. Network Parameter Inventory

### WSCC 9-Bus System:

| Bus | Element | Parameter | Value |
|-----|---------|-----------|-------|
| Bus 2 (Generator) | SG G2 | Inertia constant Hsg | Not explicitly specified in audit |
| Bus 2 (Generator) | SG G2 | Governor time constant | Not explicitly specified |
| Bus 2 (Generator) | SG G2 | Excitation system | Not explicitly specified |
| Line 2-3 | WSCC Line | Series impedance | Not explicitly specified |
| Line 3-4 | WSCC Line | Series impedance | Not explicitly specified |
| Line 4-5 | WSCC Line | Series impedance | Not explicitly specified |
| Line 5-6 | WSCC Line | Series impedance | Not explicitly specified |
| Line 6-7 | WSCC Line | Series impedance | Not explicitly specified |
| Line 7-8 | WSCC Line | Series impedance | Not explicitly specified |
| Line 8-9 | WSCC Line | Series impedance | Not explicitly specified |
| Line 9-2 | WSCC Line | Series impedance | Not explicitly specified |
| Transformer | G2 Step-up | Impedance | Not explicitly specified |
| Load | Bus 5 | Nominal active power | 8.28 MW (pre-step dispatch) |
| Shunt | Not specified | Capacitive compensation | Not explicitly specified |

**Base MVA:** 100 MVA (System base for Model 0), 11 MVA (Inverter base for Models 1-3)

**Voltage Base:** 400 V L-L RMS (line-to-line root-mean-square)

**Nominal Frequency:** 60 Hz

**Short-Circuit Ratio (SCR):** Approximately 1.5 in weak-grid scenario S3 (2× line impedance)

### Model 0 (All-SG) Parameters:
- Generator inertia constants (Hsg)
- Governor time constants
- Turbine model parameters
- Excitation system parameters


## 6. Available Measurement Signals

### Logged Signals (from Simulink Data Inspector):

#### Model-Specific Signals:

**Model 0 (All-SG):**
- Generator rotor angle δ
- Generator speed ω/ω0
- Terminal voltage magnitude
- Active power Pe
- Reactive power Qe
- Frequency (internal machine signal)

**Model 1 (GFL PV Inverter):**
- PCC voltage Vpcc (dq components)
- PCC current Id, Iq
- PLL frequency/angle output (f_pll, θ_pll)
- Converter modulator output
- DC-link voltage Vdc
- Inner current controller states

**Model 2 (RoCoF-VSG):**
- Virtual frequency ωv/ω0
- Rotor angle δv
- Mechanical power Pref
- Electrical power Pe
- Damping term Dpu(ωv - ω0)
- RoCoF feedforward term krocof·LPF(dωPCC/dt)
- PCC frequency fPCC (model-specific signal)
- LCL filter currents/id, iq
- LCL filter voltages/vcf, vcg
- DC-link voltage Vdc

**Model 3 (Synchronverter):**
- Internal frequency ω/ωn
- Rotor angle θ
- Electromagnetic torque Te
- Virtual momentum Mf·if
- Active power Q setpoint

## 7. Missing Parameters and Dependencies

### Critical Missing Information:

1. **RoCoF Gain (krocof) for Model 2:**
   - The manuscript mentions a "10 ms filter time constant" but the actual krocof gain value is not consistently documented
   - The frequency measurement source differs across models

2. **Frequency Measurement Signals:**
   - Model 0: Uses internal generator speed signal
   - Model 1: Uses PLL output frequency
   - Model 2: Uses model-specific Gain/rotor block output (f_out)
   - Model 3: Uses internal synchronverter frequency signal
   - **No common PCC positive-sequence frequency measurement method**

3. **Current Limiting Implementation:**
   - The project notes: "future large-signal tests will incorporate explicit circular current-limiting saturation (sqrt(id² + iq²) ≤ Imax)"
   - **Current: This constraint is NOT implemented in the existing models**
   - Converter current limits are not modeled, potentially affecting large-signal stability

4. **DC-Link Dynamics:**
   - Model 1 (GFL): Vdc = 800 V mentioned (modulation index ~0.82)
   - Models 2 and 3: DC-link dynamics not explicitly verified
   - The run_vsg_kpi.m assumes Vdclink = 800 V but this may not be physically realized

5. **LCL Filter Parameter Verification:**
   - Parameter values exist in run_vsg_kpi.m but need verification against actual Simulink blocks
   - The "finalmodel2.mat" workspace variables need to be cross-checked with finalmodel2.slx block parameters

6. **WSCC 9-Bus Network Impedance Parameters:**
   - Exact line impedances, transformer ratios, and shunt admittances need verification
   - SCR = 1.5 for weak-grid scenario needs physical verification

7. **PLL Parameters for Model 1:**
   - Natural frequency and damping ratio of the Phase-Locked Loop
   - Not explicitly documented in available scripts

8. **Synchronverter Small-Signal Parameters:**
   - Linearized state-space matrices around operating point
   - Not explicitly provided in available documentation

## 8. Identified Technical Errors

### 8.1 Frequency Measurement Inconsistency (CRITICAL)

**Problem:** Different models use different frequency signals for KPI calculation:
- Model 0: Internal generator speed (pu) converted to Hz
- Model 1: PLL output frequency
- Model 2: Model-specific Gain/rotor block output (f_out)
- Model 3: Internal synchronverter frequency signal

**Evidence from KCSV data:**
- Model 3, S2: Frequency nadir = 71.3837 Hz, Frequency zenith = 71.8075 Hz, Max deviation = 0.4238 Hz
- Model 3, S3: Frequency nadir = 91.4065 Hz, Frequency zenith = 91.7288 Hz, Max deviation = 0.3222 Hz
- Model 2, S4: Frequency nadir = 59.8043 Hz, Frequency zenith = 59.9291 Hz, Max deviation = 0.1248 Hz

**Analysis of suspicious values:**
- Model 3 S2: Nadir 71.38 Hz and zenith 71.81 Hz with max deviation 0.4238 Hz is **physically impossible** for a 60 Hz system. The values suggest a signal extraction error, possibly:
  - Incorrect pu-to-Hz conversion (e.g., multiplying by wrong factor)
  - Using a frequency signal already offset from nominal
  - Measuring from wrong reference (e.g., 13.38 Hz or 11.81 Hz offset from 60 Hz)
  - Sampling/timing offset in the measurement channel

- Model 3 S3: Nadir 91.41 Hz and zenith 91.73 Hz with max deviation 0.3222 Hz has the same impossibility problem

- Model 2 S4: Nadir 59.80 Hz, zenith 59.93 Hz, deviation 0.125 Hz is more plausible but still requires verification

**Root Cause Likely:** The frequency signals are extracted from model-internal blocks rather than a common PCC positive-sequence measurement. The "pu-to-Hz" conversion may use inconsistent bases across models.

### 8.2 Operating Point Inconsistency

**Problem:** The 11 MVA inverter rating vs. 100 MVA renewable penetration reported in the manuscript.

**Evidence:**
- Models 1-3 are rated at 11 MVA each
- Scenario S4 reports "100 MVA renewable penetration"
- Four inverter models × 11 MVA = 44 MVA total inverter capacity
- S4 description mentions "high-RES scale, Srated = 100 MVA (inverters)"

**Inconsistency:** The 100 MVA figure does not match 4 × 11 = 44 MVA. Possible explanations:
- The 100 MVA refers to total system rating, not inverter rating

## 9. Reproducibility Problems

### 9.1 Solver Cache Artifacts:
- Simulink cache folder (`_sim_cache`) may contain stale simulation results
- `startup.m` creates this folder but doesn't clear previous results

### 9.2 Model Parameter Mismatch:
- `finalmodel2.mat` and `finalmodel3.mat` workspace variables may not match the current Simulink model block parameters
- The `fix_all_reviewer_issues.m` script applies in-memory fixes that are not saved to disk

### 9.3 Inconsistent KPI Calculation Scripts:
- `run_vsg_kpi.m`, `run_synchronverter_kpi.m`, and implicit Model 0/KModel 1 scripts may calculate KPIs with different algorithms
- The `reviewer_fixed_all_scenarios.csv` is the primary results file, but its derivation path may not be fully traceable

### 9.4 Parallel Execution Variability:
- Parallel simulations via parpool may have non-deterministic behavior due to solver timing
- No fixed random seed or deterministic solver settings confirmed

### 9.5 Missing Documentation:
- The exact simulation initialization procedure (load flow, generator dispatch, converter operating point) is not fully documented
- The derivation of the 8.28 MW pre-step dispatch is only partially traced

### 9.6 Results Directory Not Self-Contained:
- Raw simulation outputs are not systematically archived with scenario and model identifiers
- Processed KPI files exist but the raw signal files may be in the Simulink cache

- Inverter ratings were increased for S4 but simulation files not updated
- The 11 MVA per inverter is the converter rating, while 100 MVA is the system base

**Relationship:** Need to verify whether the inverter ratings were changed between S1-S3 (11 MVA) and S4 (effective 100 MVA, possibly with multiple parallel converters or a different base).

### 8.3 EMT/Phasor Model Inconsistencies

**Problem:** Differences between phasor baseline (Model 0) and EMT converter models (Models 1-3).

**Evidence:**
- Model 0 uses phasor domain (frequency-domain analysis)
- Models 1-3 use EMT time-domain simulation (50 μs sampling)
- Solver settings may differ between model types
- Steady-state initialization may not be equivalent

## 10. Recommended Corrections

### Priority 1: Frequency Measurement Standardization
- Implement a common PCC positive-sequence frequency measurement method across all four models
- Use a unified PLL or phasor estimation block at the PCC
- Verify pu-to-Hz conversion using consistent bases (60 Hz nominal, appropriate per-unit scaling)
- Re-run all simulations with the common measurement method
- Recalculate all KPIs from the common frequency time series

### Priority 2: Investigate Suspicious Frequency Values
- Trace the frequency signals for Model 3 S2 and S3 back to their source blocks
- Verify the pu-to-Hz conversion factors
- Determine whether the 71+ Hz and 91+ Hz values result from signal extraction errors
- Correct or document the findings

### Priority 3: Operating Point Consistency
- Verify the relationship between 11 MVA inverter rating and 100 MVA S4 penetration
- Ensure all four models use equivalent initial operating conditions
- Document the derivation of the 8.28 MW Bus 2 dispatch
- If inverter ratings differ across scenarios, clearly state the basis and justify

### Priority 4: Current Limiting Implementation
- Implement the circular current constraint sqrt(id² + iq²) ≤ Imax in all EMT models
- Investigate how current limiting changes stability behavior of GFL, VSG, and Synchronverter controllers
- Re-run key scenarios with current limiting and report the effects

### Priority 5: EMT/Phasor Consistency Validation
- Verify that Model 0 (phasor) and Models 1-3 (EMT) have equivalent steady-state initialization
- Document any fundamental differences in measurement capability between model types
- If claiming equivalence, provide justification and verification

### Priority 6: RoCoF Filter Verification
- Document the actual krocof filter implementation (transfer function, order, corner frequency)
- Verify the 10 ms time constant is correctly implemented
- Investigate the mathematical behavior of the RoCoF feedforward term

### Priority 7: Reproducibility Enhancements
- Archive raw simulation outputs with scenario/model identifiers
- Create reproducible scripts for all tables and figures
- Document solver settings, initialization procedures, and measurement methods
- Ensure all numerical results are traceable to actual simulation outputs

### Priority 8: Harmonic and Power-Quality Analysis
- Verify THDv and THDi calculation methods
- Ensure consistent three-phase measurement procedure
- If IEEE 519 compliance is claimed, verify applicable limits and measurement procedures
- Report THD as simulation indicators with explicit limitation statements

---

### Priority 2: Investigate Suspicious Frequency Values (CRITICAL)

#### Investigation Results from CSV Data:

**Model 3, S2:**
- CSV f_pre_Hz = 60.1184 (pre-event frequency)
- CSV f_extremum_Hz = 60.5423 (frequency zenith/maximum after load shedding)
- CSV Delta_f_max_Hz = 0.4238 = |f_pre - f_extremum| = |60.1184 - 60.5423| ✓
- CSV PO_P_step_pct = 71.3837 (power overshoot percentage)

** manuscript ERRONEOUS reports:**
- "Frequency nadir: 71.3837 Hz" → Should be PO_P_step_pct = 71.3837% (power overshoot)
- "Frequency zenith: 71.8075 Hz" → Inconsistent with CSV data (CSV shows 60.5423 Hz)
- "Reported maximum deviation: 0.4238 Hz" → Correct (matches Delta_f_max_Hz)

**Model 3, S3:**
- CSV f_pre_Hz = 60.1160
- CSV f_extremum_Hz = 59.7937 (frequency nadir, below nominal after load step)
- CSV Delta_f_max_Hz = 0.3222 = |f_pre - f_extremum| = |60.1160 - 59.7937| ✓
- CSV PO_P_step_pct = 91.4065 (power overshoot percentage)

** manuscript ERRONEOUS reports:**
- "Frequency nadir: 91.4065 Hz" → Should be PO_P_step_pct = 91.4065% (power overshoot)
- "Frequency zenith: 91.7288 Hz" → Inconsistent with CSV data
- "Reported maximum deviation: 0.3222 Hz" → Correct (matches Delta_f_max_Hz)

**Model 2, S4:**
- CSV f_pre_Hz = 59.9291
- CSV f_extremum_Hz = 59.8043 (frequency nadir)
- CSV Delta_f_max_Hz = 0.1248 = |f_pre - f_extremum| = |59.9291 - 59.8043| ✓
- CSV PO_P_step_pct = 17.1286 (power overshoot percentage)

** manuscript reports (partially plausible but still needs verification):**
- "Frequency nadir: 59.8043 Hz" → Correct (matches CSV f_extremum_Hz)
- "Frequency zenith: 59.9291 Hz" → This is actually f_pre_Hz, not the zenith
- "Reported maximum deviation: 0.1248 Hz" → Correct (matches Delta_f_max_Hz)

**Root Cause:** The manuscript generation process appears to have mixed up the CSV column mappings, placing PO_P_step_pct values (power overshoot percentages) into frequency columns. The values 71.38, 91.41, etc. are percentages, not Hz values.


### Priority 3: Operating Point Consistency

#### Investigation of 11 MVA Inverter Rating vs. 100 MVA Renewable Penetration:

**Evidence from README and paper:**
- Models 1-3 are rated at 11 MVA each (total 33 MVA for three inverters)
- Scenario S4 reports "100 MVA renewable penetration"
- Four inverter models × 11 MVA = 44 MVA total inverter capacity
- S4 description: "High-RES scale, Srated = 100 MVA (inverters)"

**Inconsistency Analysis:**
- The 100 MVA figure does not match 4 × 11 = 44 MVA
- Possible explanations:
  1. The 100 MVA refers to total system MVA base, not inverter rating
  2. Inverter ratings were increased for S4 but simulation files not updated
  3. The 11 MVA per inverter is the converter rating, while 100 MVA is the system base

**CSV Data Analysis:**
- S1-S3: Inverter base = 11 MVA (as stated in model descriptions)
- S4: The CSV uses 100 MVA base for power scaling (ΔP/Srated columns show values like 18.78% at 100 MVA base)
- The per-unit power values in S4 are scaled differently

**Required Corrections:**
- Verify the actual inverter rating used in S4 simulations
- If S4 uses 100 MVA base, document whether this means:
  a) Four 25 MVA inverters, or
  b) A single 100 MVA equivalent inverter, or
  c) The 11 MVA rating was scaled up for the high-penetration test
- Ensure all four models use equivalent initial operating conditions (8.28 MW dispatch at Bus 2)
- Produce a comparison table of operating conditions across scenarios

**Required Correction:** 
- Use f_extremum_Hz for frequency nadir/zenith values
- Use Delta_f_max_Hz for maximum frequency deviation from pre-event
- Use PO_P_step_pct for power overshoot percentage
- Never use power metrics as frequency measurements


**Audit Status:** Complete  

### Priority 4: Current Limiting Implementation

**Current Status:**
- The project notes: "future large-signal tests will incorporate explicit circular current-limiting saturation (sqrt(id² + iq²) ≤ Imax)"
- **Current: This constraint is NOT implemented in the existing models**
- Converter current limits are not modeled, potentially affecting large-signal stability

**Required Actions:**
- Investigate how current limiting changes stability behavior of GFL, VSG, and Synchronverter controllers
- Implement the circular current constraint in the EMT models
- Re-run key scenarios (S3 weak-grid, S4 high-RES) with current limiting
- Report the effects on frequency nadir, RoCoF, and stability

**Audit Date:** Current  
**Next Phase:** Critical Scientific Validation (Phase 2)


**Specific Concerns:**
- Model 0 (phasor) may not capture converter transient effects
- EMT models include switching dynamics at 20 kHz sample rate
- Measurement locations may differ between model types
- The "hysteresis" in Model 1 (GFL) losing synchronism may be affected by EMT solver tolerance settings

### 8.4 RoCoF Filter Time Constant

**Problem:** The RoCoF filter time constant is reported as 10 ms, but the actual implementation needs verification.

**Evidence:** From the controller equation:
2H(dωv/dt) = Pref - Pe - Dpu(ωv - ω0) - krocof LPF(dωPCC/dt)

The "LPF" (low-pass filter) time constant is mentioned as 10 ms, but:
- The actual filter transfer function is not specified (first-order? second-order?)
- The krocof gain value is not consistently documented
- The filter may be implemented differently across simulation runs

### 8.5 S3 25 μs Timestep Verification

**Problem:** The S3 weak-grid scenario was run with both 50 μs and 25 μs solver steps, but the results may not be directly comparable.


### Priority 5: EMT/Phasor Consistency Validation

**Key Differences:**
- Model 0 (WSCC01): Phasor domain simulation
- Models 1-3 (finalmodel1/2/3): EMT time-domain simulation (50 μs sample time)
- Solver settings differ between model types
- Steady-state initialization may not be equivalent

**Measurement Provenance Issues:**
- Model 0: Uses internal generator speed signal
- Model 1: Uses PLL output frequency
- Model 2: Uses model-specific Gain/rotor block output (f_out)
- Model 3: Uses internal synchronverter frequency signal
- **No common PCC positive-sequence frequency measurement method**

**Required Actions:**
- Verify that Model 0 (phasor) and Models 1-3 (EMT) have equivalent steady-state initialization
- Document any fundamental differences in measurement capability between model types
- If claiming equivalence, provide justification and verification
- Implement a common PCC frequency measurement method across all models

**Evidence:** From README and paper:
- Model 1 (GFL) loses synchronism identically at both 50 μs and 25 μs
- Models 2 and 3 maintain stable synchronization at both timesteps
- However, the KPI values may differ between the two timesteps

### 8.6 Damping Ratio Calculation Method

**Problem:** The damping ratio ζ is calculated differently across models.

**Evidence:** From run_vsg_kpi.m, the damping ratio is calculated using logarithmic decrement method on power oscillations, but the method may not be consistent for Models 0 and 3.


9. **Measurement Filter Specifications:**
   - Filter types, orders, and corner frequencies for frequency and RoCoF estimation
   - Not consistently documented across models

10. **Initial Operating Point Details:**
    - Exact generator dispatch, load flow solution, and converter power references

### Priority 6: RoCoF Filter Verification

**Controller Equation:**
2H(dωv/dt) = Pref - Pe - Dpu(ωv - ω0) - krocof LPF(dωPCC/dt)

**Issues:**
- The "LPF" (low-pass filter) time constant is mentioned as 10 ms, but:
  - The actual filter transfer function is not specified (first-order? second-order?)
  - The krocof gain value is not consistently documented
  - The filter may be implemented differently across simulation runs

**Required Actions:**
- Document the actual krocof filter implementation
- Verify the 10 ms time constant is correctly implemented
- Investigate the mathematical behavior of the RoCoF feedforward term
- Design proper ablation experiments for RoCoF contribution

    - The 8.28 MW Bus 2 dispatch is used but derivation not fully traced

- Reactive power control

#### Common PCC Measurement Points:
- PCC voltage magnitude and angle
- PCC active and reactive power
- However, **frequency signal provenance is model-specific** (see Critical Issue A below)

