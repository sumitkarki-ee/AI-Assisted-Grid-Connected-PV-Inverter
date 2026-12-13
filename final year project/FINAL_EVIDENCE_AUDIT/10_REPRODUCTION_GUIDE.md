# Audit Reproduction Guide

## Available environment
[FAIL] MATLAB/Simulink is not available on `PATH`; `matlab -batch` was not runnable.
## Reproduce static audit
```powershell
cd "D:\Projects\final year project"
python .\FINAL_EVIDENCE_AUDIT\build_final_evidence_audit.py
```
## MATLAB rerun
1. Add MATLAB to `PATH` or invoke `<MATLAB_ROOT>\bin\matlab.exe -batch"..."`.
2. Run existing scripts only on isolated copies.
3. Preserve originals and write all new outputs under `FINAL_EVIDENCE_AUDIT/simulations/`.
4. Export raw time-series, scenario configuration and model hash/version.
5. Independently recompute each KPI and harmonic FFT.
## Automated verification
```powershell
python -m compileall -q .\FINAL_EVIDENCE_AUDIT
python -c "import pandas as pd; pd.read_csv(r'.\FINAL_EVIDENCE_AUDIT\08_FINAL_KPI_COMPARISON.csv')"
```
