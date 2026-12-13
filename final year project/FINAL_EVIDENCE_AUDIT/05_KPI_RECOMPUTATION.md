# Independent KPI Recomputation

[FAIL] Raw per-scenario time-series data is not present in the discovered evidence set.
[FAIL] MATLAB execution is unavailable, so the KPI scripts could not be rerun.
- Existing CSV values are preserved only as reported values.
- Nadir/zenith, settling, damping, overshoot, THD and TDD are not independently recomputed.
- 25 s settling values must be treated as right-censored or not settled until the response and final window are verified.
- zeta values exactly 1.0 must be treated as estimator/default/validation cases, not automatically critical damping.
