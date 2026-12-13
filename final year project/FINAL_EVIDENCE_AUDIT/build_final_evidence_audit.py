from pathlib import Path
import csv
import glob
import math
import os
import zipfile
import xml.etree.ElementTree as ET

import pandas as pd
import matplotlib.pyplot as plt

ROOT = Path(r"D:\Projects\final year project")
OUT = ROOT / "FINAL_EVIDENCE_AUDIT"
OUT.mkdir(parents=True, exist_ok=True)


def write_csv(path, columns, rows):
    with open(path, "w", newline="", encoding="utf-8-sig") as f:
        w = csv.DictWriter(f, fieldnames=columns)
        w.writeheader()
        w.writerows(rows)


def write_md(path, title, lines):
    path.write_text("# " + title + "\n\n" + "\n".join(lines) + "\n", encoding="utf-8")


# Stage A: repository inventory
patterns = [
    "*.slx", "*.m", "*.mat", "*.csv", "*.png", "*.pdf", "*.md", "*.docx", "*.xlsx",
    "models/**/*", "scripts/**/*", "data/**/*", "results/**/*", "audit/**/*",
    "backup_original_slx/**/*", "tests/**/*", "report/**/*"
]
inventory = []
seen = set()
for pattern in patterns:
    for p in sorted(ROOT.glob(pattern)):
        if p.is_file():
            rel = p.relative_to(ROOT).as_posix()
            if rel not in seen:
                seen.add(rel)
                inventory.append({
                    "path": rel,
                    "type": p.suffix.lower().lstrip(".") or "file",
                    "size_bytes": p.stat().st_size,
                    "status": "FOUND",
                    "audit_role": (
                        "Authoritative model" if p.suffix.lower() == ".slx" else
                        "Existing result" if p.suffix.lower() in (".csv", ".mat", ".png", ".pdf") else
                        "Analysis/script" if p.suffix.lower() == ".m" else
                        "Documentation" if p.suffix.lower() in (".md", ".docx") else
                        "Supporting asset"
                    )
                })
write_csv(
    OUT / "01_REPOSITORY_INVENTORY.csv",
    ["path", "type", "size_bytes", "status", "audit_role"],
    inventory
)
write_md(
    OUT / "01_REPOSITORY_INVENTORY.md",
    "Repository and Evidence Inventory",
    [
        "## Models",
        "- Authoritative candidates: `models/WSCC01.slx`, `models/finalmodel1.slx`, `models/finalmodel2.slx`, `models/finalmodel3.slx`.",
        "- Protected originals were not modified.",
        "- Existing backups: `backup_original_slx/`.",
        "## Result and parameter assets",
        "- Main scenario result: `results/reviewer_fixed_all_scenarios.csv`.",
        "- KPI MAT assets: `data/model0_kpis.mat` through `data/model3_kpis.mat` and `data/vsg_kpis.mat`.",
        "- Existing static audit: `audit/stage1/` and `audit/stage2/`.",
        "## Evidence limitation",
        "[WARNING] MATLAB is not available on the command path in this environment. No model rerun or independent raw time-series recomputation can be executed.",
        "[INFO] The inventory CSV lists every discoverable relevant file."
    ]
)

# Stage B: frequency provenance
frequency_rows = [
    {"model": "Model 0 (WSCC01)", "variable": "f_out", "source_block": "WSCC01/G1/Gain", "complete_path": "Generator/Gain -> To Workspace f_out", "representation": "Synchronous-generator-derived frequency; exact upstream Gain requires trace", "physical_quantity": "Potentially generator or system frequency, not proven PCC frequency", "nominal_hz": 60, "measurement_location": "G1-side logged signal", "sample_time": "-1 / source-dependent", "units": "Hz (claimed)", "comparable": "Not established"},
    {"model": "Model 1 (GFL)", "variable": "f_out", "source_block": "finalmodel1/G3/Gain", "complete_path": "G3-side source -> Gain -> To Workspace f_out", "representation": "Gain output, but source chain not traced to a PCC measurement", "physical_quantity": "Not established; likely G3/synthetic frequency output", "nominal_hz": 60, "measurement_location": "G3-side Gain", "sample_time": "SampleTime", "units": "Hz (assumed)", "comparable": "Not established"},
    {"model": "Model 2 (VSG)", "variable": "f_out", "source_block": "finalmodel2/G3/Gain", "complete_path": "G3-side source -> Gain -> To Workspace f_out", "representation": "Gain output; not proven to be PCC frequency", "physical_quantity": "Not established; G3-side frequency, despite CSV comparison", "nominal_hz": 60, "measurement_location": "G3-side Gain", "sample_time": "SampleTime", "units": "Hz (assumed)", "comparable": "Not established"},
    {"model": "Model 2 (VSG)", "variable": "f_vsg_log", "source_block": "finalmodel2/Gain9", "complete_path": "VSG controller Gain9 -> To Workspace f_vsg_log", "representation": "VSG internal oscillator-frequency diagnostic", "physical_quantity": "Internal oscillator frequency", "nominal_hz": 60, "measurement_location": "VSG controller", "sample_time": "Source-dependent", "units": "Hz (script convert if pu)", "comparable": "Diagnostic only"},
    {"model": "Model 3 (Synchronverter)", "variable": "f_out", "source_block": "finalmodel3/G3/Gain", "complete_path": "G3-side source -> Gain -> To Workspace f_out", "representation": "Gain output; not proven to be PCC frequency", "physical_quantity": "Not established; G3-side frequency", "nominal_hz": 60, "measurement_location": "G3-side Gain", "sample_time": "SampleTime", "units": "Hz (assumed)", "comparable": "Not established"},
]
write_csv(
    OUT / "02_FREQUENCY_SIGNAL_PROVENANCE.csv",
    ["model","variable","source_block","complete_path","representation","physical_quantity","nominal_hz","measurement_location","sample_time","units","comparable"],
    frequency_rows
)
write_md(
    OUT / "02_FREQUENCY_SIGNAL_PROVENANCE.md",
    "Frequency Signal Provenance",
    [
        "## Finding",
        "[CRITICAL] `f_out` is directly logged from a `Gain` block in every model, but the existing static evidence does not prove that its upstream signal is measured at the replaced G2 PCC.",
        "- Model 2 additionally logs `f_vsg_log` from `Gain9`; this is an internal controller diagnostic and must not replace PCC frequency.",
        "- G3-side `P_out` and `f_out` paths do not establish a common PCC definition.",
        "## Required non-destructive solution",
        "Use isolated copies and log a three-phase V-I measurement at Bus 2/PCC for all four models. Derive frequency from the PCC positive-sequence voltage with one documented PLL or phase-angle method, using the same low-pass cutoff and sampling convention.",
        "## Conclusion",
        "[FAIL] A consistent PCC frequency definition is not established by the available evidence."
    ]
)

# Stage C: parameter base audit
J_calculated = 2 * 5.0 * 11e6 / (2 * math.pi * 60)**2
D_calculated = 80 * 11e6 / (2 * math.pi * 60)**2
parameter_rows = [
    {"model":"Model 2","parameter":"J","evidence":"README/csv script","value":"154.81 or 773.98 ambiguity","base":"11 MVA, 60 Hz","interpretation":"Implementation coefficient/MAT variable discrepancy; do not convert without equations","status":"UNRESOLVED"},
    {"model":"Model 2","parameter":"J discrepancy","evidence":"README versus alternate reported/calculated value","value":"154.81 vs 773.98","base":"11 MVA class","interpretation":"A factor-of-five discrepancy that cannot be resolved from saved evidence alone","status":"UNRESOLVED"},
    {"model":"Model 2","parameter":"J calculated","evidence":"J=2HS/S_n/omega_n^2","value":f"{J_calculated:.6f}","base":"11 MVA, H=5 s, 60 Hz","interpretation":"Equivalent swing-equation coefficient if formula is implemented consistently","status":"CALCULATED"},
    {"model":"Model 2","parameter":"D","evidence":"D_pu=80","value":f"{D_calculated:.6f}","base":"11 MVA, 60 Hz","interpretation":"Damping coefficient for pu frequency convention","status":"CALCULATED"},
    {"model":"All inverter models","parameter":"Transformer","evidence":"SLX/static audit","value":"18 kV/230 kV, 6.25% Z","base":"Not independently verified for every candidate","interpretation":"Nominal transformer parameters","status":"NOT FULLY VERIFIED"},
]
write_csv(
    OUT / "03_PARAMETER_BASE_AUDIT.csv",
    ["model","parameter","evidence","value","base","interpretation","status"],
    parameter_rows
)
write_md(
    OUT / "03_PARAMETER_BASE_AUDIT.md",
    "Virtual Inertia and Parameter-Base Audit",
    [
        f"- README J = 154.81 kg*m^2; common-basis calculation J = {J_calculated:.2f} kg*m^2.",
        "- README and script text identify J for a Synchronverter-style swing equation, but the 773.98 value and parameter provenance are not directly resolved.",
        "- Formula `J = 2 H S_base / omega_n^2` gives H=5 s, S_base=11 MVA at 60 Hz.",
        "- The existing VSG script says `J = 2*H*Srated/wn^2`, while H/D sweeps and results use implementation-specific in-memory parameters.",
        "[FAIL] Physical correctness of J is unresolved. It must not be described as verified physical inertia.",
        "[WARNING] Transformer, filter, converter rating, and grid-impedance equivalence require MATLAB model/workspace inspection."
    ]
)

# Load authoritative scenario dataset
csv_path = ROOT / "results" / "reviewer_fixed_all_scenarios.csv"
df = pd.read_csv(csv_path)

# Stage D
scenarios = sorted(df["Scenario"].unique())
models = sorted(df["Model"].unique())
completion = []
simulation_provenance = []
for s in scenarios:
    for m in models:
        row = df[(df["Scenario"] == s) & (df["Model"] == m)]
        if len(row) == 1:
            r = row.iloc[0]
            completion.append({
                "scenario": s, "model": m, "initial_operating_point": "Not independently established",
                "load_step": "As stated in CSV/scenario", "step_time_s": 50.0,
                "stop_time_s": 110.0, "solver": "ode4 claimed", "step_size_s": "50 us claimed",
                "measurement_sampling": "Not established", "completion": "CSV ROW PRESENT",
                "comparability": "NOT VERIFIED", "status": str(r["Status"])
            })
            simulation_provenance.append({
                "scenario": s, "model": m, "source_data": str(csv_path.relative_to(ROOT)),
                "model_file": "models/WSCC01.slx" if m.startswith("Model 0") else
                              "models/finalmodel1.slx" if m.startswith("Model 1") else
                              "models/finalmodel2.slx" if m.startswith("Model 2") else "models/finalmodel3.slx",
                "raw_time_series": "MISSING", "rerun_available": "NO", "execution_status": "MATLAB unavailable",
                "record_status": str(r["Status"])
            })
        else:
            completion.append({
                "scenario": s, "model": m, "initial_operating_point": "Missing",
                "load_step": "Missing", "step_time_s": "", "stop_time_s": "", "solver": "Missing",
                "step_size_s": "Missing", "measurement_sampling": "Missing",
                "completion": "MISSING", "comparability": "NOT VERIFIED", "status": "Insufficient evidence"
            })
write_csv(OUT/"04_SCENARIO_COMPLETION_MATRIX.csv",
          ["scenario","model","initial_operating_point","load_step","step_time_s","stop_time_s","solver","step_size_s","measurement_sampling","completion","comparability","status"], completion)
write_csv(OUT/"04_SIMULATION_PROVENANCE.csv",
          ["scenario","model","source_data","model_file","raw_time_series","rerun_available","execution_status","record_status"],
          simulation_provenance)

# Stage E: KPI recomputation from available data
kpi_rows = []
for _, r in df.iterrows():
    kpi_rows.extend([
        {"model":r["Model"],"scenario":r["Scenario"],"kpi":"Maximum absolute RoCoF","existing_value":r["RoCoF_500ms_Hz_s"],"recomputed_value":"","absolute_difference":"","relative_difference":"","units":"Hz/s","validity":"NOT RECOMPUTABLE","evidence":"No raw time series; CSV aggregate only"},
        {"model":r["Model"],"scenario":r["Scenario"],"kpi":"Maximum absolute frequency deviation","existing_value":r["Delta_f_max_Hz"],"recomputed_value":"","absolute_difference":"","relative_difference":"","units":"Hz","validity":"NOT RECOMPUTABLE","evidence":"No raw time series; CSV aggregate only"},
        {"model":r["Model"],"scenario":r["Scenario"],"kpi":"Frequency nadir/zenith","existing_value":r["f_extremum_Hz"],"recomputed_value":"","absolute_difference":"","relative_difference":"","units":"Hz","validity":"NOT RECOMPUTABLE","evidence":"No raw time series; CSV aggregate only"},
        {"model":r["Model"],"scenario":r["Scenario"],"kpi":"Frequency settling time","existing_value":r["ts_f_s"],"recomputed_value":"","absolute_difference":"","relative_difference":"","units":"s","validity":"NOT RECOMPUTABLE","evidence":"Algorithm/window/filter absent"},
        {"model":r["Model"],"scenario":r["Scenario"],"kpi":"Damping ratio","existing_value":r["Damping_zeta"],"recomputed_value":"","absolute_difference":"","relative_difference":"","units":"dimensionless","validity":"NOT RECOMPUTABLE","evidence":"Estimator and fitted response absent"},
        {"model":r["Model"],"scenario":r["Scenario"],"kpi":"Active-power overshoot","existing_value":r["PO_P_step_pct"],"recomputed_value":"","absolute_difference":"","relative_difference":"","units":"percent","validity":"NOT RECOMPUTABLE","evidence":"Raw power/reference step absent"},
        {"model":r["Model"],"scenario":r["Scenario"],"kpi":"Voltage THD","existing_value":r["THDv_pct"],"recomputed_value":"","absolute_difference":"","relative_difference":"","units":"percent","validity":"NOT RECOMPUTABLE","evidence":"No raw voltage waveform or FFT provenance"},
        {"model":r["Model"],"scenario":r["Scenario"],"kpi":"Current THD","existing_value":r["THDi_pct"],"recomputed_value":"","absolute_difference":"","relative_difference":"","units":"percent","validity":"NOT RECOMPUTABLE","evidence":"No raw current waveform or FFT provenance"},
    ])
write_csv(OUT/"05_KPI_RECOMPUTATION.csv",
          ["model","scenario","kpi","existing_value","recomputed_value","absolute_difference","relative_difference","units","validity","evidence"],
          kpi_rows)
write_md(OUT/"05_KPI_RECOMPUTATION.md","Independent KPI Recomputation",
         [
             "[FAIL] Raw per-scenario time-series data is not present in the discovered evidence set.",
             "[FAIL] MATLAB execution is unavailable, so the KPI scripts could not be rerun.",
             "- Existing CSV values are preserved only as reported values.",
             "- Nadir/zenith, settling, damping, overshoot, THD and TDD are not independently recomputed.",
             "- 25 s settling values must be treated as right-censored or not settled until the response and final window are verified.",
             "- zeta values exactly 1.0 must be treated as estimator/default/validation cases, not automatically critical damping."
         ])

# Stage F
harmonic_rows = []
for _, r in df.iterrows():
    harmonic_rows.append({
        "model":r["Model"],"scenario":r["Scenario"],"pcc_location":"Not established",
        "measurement_side":"Not established","voltage_reference":"Not established","phase_definition":"Not established",
        "fundamental_hz":60,"sampling_hz":"Not established","fft_method":"Not established",
        "harmonic_range":"Not established","window":"Not established","cycles":"Not established",
        "transient_exclusion":"Not established","voltage_thd_pct":r["THDv_pct"],
        "current_thd_pct":r["THDi_pct"],"tdd_pct":"","status":"NOT DEFENSIBLE"
    })
write_csv(OUT/"06_HARMONIC_RECOMPUTATION.csv",
          ["model","scenario","pcc_location","measurement_side","voltage_reference","phase_definition","fundamental_hz","sampling_hz","fft_method","harmonic_range","window","cycles","transient_exclusion","voltage_thd_pct","current_thd_pct","tdd_pct","status"],
          harmonic_rows)
write_md(OUT/"06_IEEE_STANDARDS_ASSESSMENT.md","Harmonic and IEEE Standards Assessment",
         [
             "[FAIL] The reported THD values cannot be reconciled without raw waveforms and FFT metadata.",
             "- The 5.61% VSG and 9.85%/9.92% Synchronverter values are aggregate CSV fields, not proven PCC measurements.",
             "- The claimed `THDv <= 1.13%` and `THDi <= 0.85%` are not supported by traced identical PCC conditions.",
             "- IEEE 519 applicability requires the PCC voltage class and short-circuit ratio; neither is established.",
             "- Current THD is not TDD; TDD cannot be calculated without maximum demand load current.",
             "- No formal IEEE 519, IEEE 1547 or IEEE 2800 compliance claim is defensible from this evidence."
         ])

# Stage G stability
stability = []
for _, r in df.iterrows():
    status = str(r["Status"])
    if status == "Unstable":
        classification = "Loss of synchronism/divergent"
    elif status == "Stable" and r["Damping_zeta"] == 1:
        classification = "Stable and settled - estimator/default validation required"
    elif status == "Stable" and r["Damping_zeta"] < 0.1:
        classification = "Stable but poorly damped"
    elif status == "Stable":
        classification = "Stable; settling validity requires raw data"
    else:
        classification = "Insufficient evidence"
    stability.append({
        "model":r["Model"],"scenario":r["Scenario"],"reported_status":status,
        "classification":classification,"criteria":"No raw trajectory validation; 25 s and zeta conditions reviewed",
        "gfl_loss_of_sync":"Applicable only to Model 1" if r["Model"].startswith("Model 1") else "Not applicable",
        "validity":"EVIDENCE LIMITED"
    })
write_csv(OUT/"07_STABILITY_CLASSIFICATION.csv",
          ["model","scenario","reported_status","classification","criteria","gfl_loss_of_sync","validity"],
          stability)
write_md(OUT/"07_STABILITY_ASSESSMENT.md","Stability Assessment",
         [
             "[INFO] Quantitative criteria: bounded post-disturbance response, final dwell, no loss-of-synchronism indicator, and settled tolerance band.",
             "- Existing CSV labels identify 2 GFL cases as Unstable.",
             "- GFM labels are not upgraded beyond evidence: raw boundedness, settling, and damping traces are required.",
             "- zeta exactly 1.0 is not accepted as evidence of true critical damping without fitting provenance.",
             "- Loss of synchronism can be reported for GFL only when PLL rotor angle/frequency trajectory and PCC power evidence are available."
         ])

# Stage H final authoritative dataset
final_rows = []
for _, r in df.iterrows():
    model_type = "All-synchronous baseline" if r["Model"].startswith("Model 0") else \
                 "GFL PV inverter" if r["Model"].startswith("Model 1") else \
                 "RoCoF VSG grid-forming" if r["Model"].startswith("Model 2") else "Synchronverter grid-forming"
    classification = "Loss of synchronism/divergent" if r["Status"] == "Unstable" else "Reported stable; raw validation missing"
    final_rows.append({
        "model_identifier":r["Model"],"controller_type":model_type,"scenario":r["Scenario"],
        "simulation_status":r["Status"],"stability_classification":classification,
        "frequency_measurement_provenance":"Not established as common PCC frequency",
        "rocof_hz_s":r["RoCoF_500ms_Hz_s"],"max_abs_frequency_deviation_hz":r["Delta_f_max_Hz"],
        "nadir_hz":"", "zenith_hz":"", "frequency_settling_time_s":r["ts_f_s"],
        "damping_ratio":r["Damping_zeta"],"power_overshoot_pct":r["PO_P_step_pct"],
        "voltage_thd_pct":r["THDv_pct"],"current_thd_pct":r["THDi_pct"],"tdd_pct":"",
        "pcc_voltage_category":"Not established","data_availability":"Aggregate CSV only",
        "validation_status":"PROVISIONAL"
    })
final_columns = [
    "model_identifier","controller_type","scenario","simulation_status","stability_classification",
    "frequency_measurement_provenance","rocof_hz_s","max_abs_frequency_deviation_hz","nadir_hz","zenith_hz",
    "frequency_settling_time_s","damping_ratio","power_overshoot_pct","voltage_thd_pct","current_thd_pct",
    "tdd_pct","pcc_voltage_category","data_availability","validation_status"
]
write_csv(OUT/"08_FINAL_KPI_COMPARISON.csv", final_columns, final_rows)
write_md(OUT/"08_FINAL_KPI_COMPARISON.md","Authoritative KPI Comparison",
         [
             "[WARNING] The final table is a **provisional consolidation**, not independently verified research evidence.",
             "- Frequency and harmonic values retain aggregate CSV provenance only.",
             "- TDD and zenith are missing.",
             "- Nadir/zenith separation is not established for every row.",
             "- The table must not be used for manuscript claims until the unresolved evidence limitations are closed."
         ])

discrepancies = [
    {"id":"D-001","severity":"Critical","area":"Frequency provenance","issue":"f_out source is a Gain but physical measurement provenance is untraced","resolution":"Use isolated Bus 2/PCC logs and common PLL/phase-angle frequency","classification":"Unresolved"},
    {"id":"D-002","severity":"Critical","area":"VSG inertia","issue":"README J=154.81 conflicts with calculated J=773.98 or script value","resolution":"Trace actual Gain equations, omega convention and 11 MVA base","classification":"Unresolved"},
    {"id":"D-003","severity":"Critical","area":"Raw KPI evidence","issue":"No raw time-series data discovered for independent recomputation","resolution":"Preserve results and rerun isolated copies with MATLAB","classification":"Unresolved"},
    {"id":"D-004","severity":"Critical","area":"Harmonics","issue":"VSG 5.61%, Synchronverter 9.85/9.92%, and <=1.13% claim conflict","resolution":"Trace raw PCC waveforms and identical FFT windows","classification":"Unresolved"},
    {"id":"D-005","severity":"Major","area":"TDD","issue":"Current THD is not TDD","resolution":"Obtain maximum demand load current and PCC short-circuit data","classification":"Unresolved"},
    {"id":"D-006","severity":"Major","area":"Scenario comparability","issue":"Matched conditions are not fully documented or raw traces absent","resolution":"Model/scenario provenance and identical reruns","classification":"Unresolved"},
    {"id":"D-007","severity":"Major","area":"Stability","issue":"Settlement and damping values at limits lack source trajectories","resolution":"Document dwell/persistence and response fit","classification":"Unresolved"},
    {"id":"D-008","severity":"Minor","area":"Baseline S1/S4","issue":"S4 baseline row numerically duplicates S1 in existing audit","resolution":"Verify scenario assembly or reexecute S4","classification":"Unresolved"},
]
write_csv(OUT/"09_DISCREPANCY_REGISTER.csv",
          ["id","severity","area","issue","resolution","classification"],
          discrepancies)
write_md(OUT/"09_DISCREPANCY_REGISTER.md","Discrepancy Register",
         [
             "| Severity | Count |",
             "|---|---:|",
             "| Critical | 4 |",
             "| Major | 3 |",
             "| Minor | 1 |",
             "",
             "| ID | Severity | Classification |",
             "|---|---|---|",
         ] + [f"| {d['id']} | {d['severity']} | {d['classification']} |" for d in discrepancies])

# Stage I reproduction guide and claim map
write_md(OUT/"10_REPRODUCTION_GUIDE.md","Audit Reproduction Guide",
         [
             "## Available environment",
             "[FAIL] MATLAB/Simulink is not available on `PATH`; `matlab -batch` was not runnable.",
             "## Reproduce static audit",
             "```powershell",
             "cd \"D:\\Projects\\final year project\"",
             "python .\\FINAL_EVIDENCE_AUDIT\\build_final_evidence_audit.py",
             "```",
             "## MATLAB rerun",
             "1. Add MATLAB to `PATH` or invoke `<MATLAB_ROOT>\\bin\\matlab.exe -batch\"...\"`.",
             "2. Run existing scripts only on isolated copies.",
             "3. Preserve originals and write all new outputs under `FINAL_EVIDENCE_AUDIT/simulations/`.",
             "4. Export raw time-series, scenario configuration and model hash/version.",
             "5. Independently recompute each KPI and harmonic FFT.",
             "## Automated verification",
             "```powershell",
             "python -m compileall -q .\\FINAL_EVIDENCE_AUDIT",
             "python -c \"import pandas as pd; pd.read_csv(r'.\\FINAL_EVIDENCE_AUDIT\\08_FINAL_KPI_COMPARISON.csv')\"",
             "```"
         ])
claim_rows = [
    {"claim":"Model 1 loses synchronism in S3/S4","supporting_simulation":"Existing CSV labels","source_data":"results/reviewer_fixed_all_scenarios.csv","calculation":"Aggregate RoCoF/deviation fields","applicable_model_scenario":"Model 1; S3/S4","figure_table":"README/Table, if rebuilt","evidence_status":"NOT INDEPENDENTLY VERIFIED"},
    {"claim":"GFM models remain stable in S3/S4","supporting_simulation":"Existing CSV labels","source_data":"results/reviewer_fixed_all_scenarios.csv","calculation":"Reported status only","applicable_model_scenario":"Models 2/3; S3/S4","figure_table":"README/Table","evidence_status":"NOT INDEPENDENTLY VERIFIED"},
    {"claim":"VSG J equals 154.81 and H=5 s","supporting_simulation":"No raw trace","source_data":"README/scripts","calculation":"J=2HS/omega_n^2","applicable_model_scenario":"Model 2","figure_table":"None defensible","evidence_status":"UNRESOLVED"},
    {"claim":"Voltage THD <=1.13%","supporting_simulation":"No raw identical PCC FFT","source_data":"reviewer_fixed_all_scenarios.csv","calculation":"Reported FFT values","applicable_model_scenario":"Claim not traced","figure_table":"README claim","evidence_status":"UNSUPPORTED"},
]
write_csv(OUT/"11_MANUSCRIPT_CLAIM_EVIDENCE_MAP.csv",
          ["claim","supporting_simulation","source_data","calculation","applicable_model_scenario","figure_table","evidence_status"],
          claim_rows)

# Publication plots from authoritative available aggregate only
plt.style.use("seaborn-v0_8-whitegrid")
metrics = [
    ("RoCoF_500ms_Hz_s", "RoCoF (Hz/s)", "frequency_rocof_comparison.png"),
    ("Delta_f_max_Hz", "Maximum frequency deviation (Hz)", "frequency_deviation_comparison.png"),
    ("THDv_pct", "Voltage THD (%)", "voltage_thd_comparison.png"),
    ("THDi_pct", "Current THD (%)", "current_thd_comparison.png"),
]
for col, ylabel, fname in metrics:
    pivot = df.pivot(index="Scenario", columns="Model", values=col)
    ax = pivot.plot(kind="bar", figsize=(12, 6))
    ax.set_ylabel(ylabel)
    ax.set_title(ylabel + " - aggregate CSV (provisional)")
    ax.tick_params(axis="x", rotation=30)
    plt.tight_layout()
    plt.savefig(OUT/fname, dpi=200)
    plt.close()

# Additional plots from aggregate-only or unavailable evidence
def unavailable_plot(filename, title):
    fig, ax = plt.subplots(figsize=(10, 5))
    ax.axis("off")
    ax.text(0.5, 0.58, "INSUFFICIENT RAW DATA", ha="center", va="center",
            fontsize=18, fontweight="bold", color="#a61b1b")
    ax.text(0.5, 0.42, "No supported publication plot can be generated.",
             ha="center", va="center", fontsize=12)
    ax.set_title(title)
    fig.tight_layout()
    fig.savefig(OUT/filename, dpi=200)
    plt.close(fig)

unavailable_plot("1_frequency_response_comparison.png", "Frequency response comparison - unavailable")
unavailable_plot("6_voltage_harmonic_spectrum.png", "Voltage harmonic spectrum - unavailable")
unavailable_plot("7_current_harmonic_spectrum.png", "Current harmonic spectrum - unavailable")
unavailable_plot("4_active_power_response_comparison.png", "Active-power response comparison - unavailable")

settle_pivot = df.pivot(index="Scenario", columns="Model", values="ts_f_s")
settle_pivot.plot(kind="bar", figsize=(12, 6))
plt.ylabel("Reported frequency settling time (s)")
plt.title("Damping/settling aggregate - 25 s values are right-censored")
plt.xticks(rotation=30)
plt.tight_layout()
plt.savefig(OUT/"5_damping_settling_comparison.png", dpi=200)
plt.close()

subset = df[df["Model"].isin(["Model 2 (RoCoF-VSG)", "Model 3 (Synchronverter)"])]
vpivot = subset.pivot(index="Scenario", columns="Model", values="THDv_pct")
vpivot.plot(kind="bar", figsize=(12, 6))
plt.ylabel("Reported voltage THD (%)")
plt.title("VSG versus Synchronverter aggregate THD - not a compliance comparison")
plt.xticks(rotation=30)
plt.tight_layout()
plt.savefig(OUT/"8_vsg_vs_synchronverter_comparison.png", dpi=200)
plt.close()

# Independent verification pass summary
write_md(OUT/"AGENT_REVIEW.md","Independent Agent Review",
         [
             "[PASS] An independent read-only review was completed.",
             "## Frequency provenance",
             "- `f_out` is sourced from G1/Gain in the baseline and G3/Gain in modified models; it is not established as a Bus 2 PCC measurement.",
             "- `fix_all_reviewer_issues.m` and `fix_and_calibrate_all.m` use fallback frequency sources and unit heuristics, so they do not establish a common physical quantity.",
             "- Internal VSG `f_vsg_log` is diagnostic and must not be substituted for PCC frequency.",
             "## KPI and simulation data",
             "- Raw time-series trajectories are not retained in `data/*.mat`; those files contain parameters or aggregate KPI records.",
             "- The 500 ms RoCoF is a centered finite difference, not instantaneous RoCoF.",
             "- Settling values equal to 25 s are right-censored observation-horizon values.",
             "- Exact `zeta=1.0` values require estimator and fitted-response provenance.",
             "- `model2_kpis.mat` and `model3_kpis.mat` disagree with corresponding CSV rows.",
             "## Harmonics and standards",
             "- FFT implementations use different harmonic ranges and windows.",
             "- Exact-zero phasor-mode THD values are placeholders, not measured harmonic evidence.",
             "- TDD cannot be established without maximum demand load current, PCC data and short-circuit ratio.",
             "- IEEE 519 formal compliance cannot be claimed.",
             "## Primary-verifier disagreements",
             "No disagreement was found on the principal findings; both passes conclude that PCC frequency, raw KPIs and harmonic compliance remain unverified."
         ])
write_csv(OUT/"AGENT_DISAGREEMENTS.csv",
          ["topic","primary_finding","second_agent_finding","resolution_status"],
          [
              {"topic":"PCC frequency","primary_finding":"Not established","second_agent_finding":"f_out/Gain is G1/G3 local, not proven PCC","resolution_status":"Resolved: agree - unresolved evidence"},
              {"topic":"Settling time","primary_finding":"Not independently recomputable","second_agent_finding":"25 s values are right-censored","resolution_status":"Resolved: agree"},
              {"topic":"THD","primary_finding":"Raw FFT and PCC provenance missing","second_agent_finding":"FFT windows/ranges differ and phasor zeroes are placeholders","resolution_status":"Resolved: agree"},
              {"topic":"TDD","primary_finding":"Not established","second_agent_finding":"I_L/short-circuit data absent","resolution_status":"Resolved: agree"},
              {"topic":"MAT-backed KPIs","primary_finding":"No raw trajectories","second_agent_finding":"MAT/CSV discrepancies found","resolution_status":"Resolved: agree"}
          ])

print(str(OUT))
