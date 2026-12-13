# Frequency Signal Provenance

## Finding
[CRITICAL] `f_out` is directly logged from a `Gain` block in every model, but the existing static evidence does not prove that its upstream signal is measured at the replaced G2 PCC.
- Model 2 additionally logs `f_vsg_log` from `Gain9`; this is an internal controller diagnostic and must not replace PCC frequency.
- G3-side `P_out` and `f_out` paths do not establish a common PCC definition.
## Required non-destructive solution
Use isolated copies and log a three-phase V-I measurement at Bus 2/PCC for all four models. Derive frequency from the PCC positive-sequence voltage with one documented PLL or phase-angle method, using the same low-pass cutoff and sampling convention.
## Conclusion
[FAIL] A consistent PCC frequency definition is not established by the available evidence.
