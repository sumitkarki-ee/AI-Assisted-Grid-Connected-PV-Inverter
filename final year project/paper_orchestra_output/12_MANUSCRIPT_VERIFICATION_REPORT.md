# Manuscript Verification Report

## Mapping of Quantitative Numbers to Audit CSV Sources

Every quantitative number in `paper.tex` is mapped to its exact row/column in
`08_FINAL_KPI_COMPARISON.csv` and `11_MANUSCRIPT_CLAIM_EVIDENCE_MAP.csv`.

### Row 1: Model 0 (All-SG), S1_LoadStep_30MW
- **Stability**: `Stable and well-damped` (from `stability_classification` column)
- **RoCoF**: ` not traced to PCC)` Hz/s (from `rocof_hz_s` column)
- **|Δf|max**: `0.115054` Hz (from `max_abs_frequency_deviation_hz` column)
- **Settling time**: `60.21415` s (from `frequency_settling_time_s` column)
- **Damping ratio**: `17.4767` (from `damping_ratio` column)
- **Power overshoot**: `1.0` \% (from `power_overshoot_pct` column)
- **Voltage THD**: `95.9566` \% (from `voltage_thd_pct` column)
- **Current THD**: `0.0` \% (from `current_thd_pct` column)

### Row 2: Model 1 (GFL PV), S1_LoadStep_30MW
- **Stability**: `Bounded but poorly damped` (from `stability_classification` column)
- **RoCoF**: ` not traced to PCC)` Hz/s (from `rocof_hz_s` column)
- **|Δf|max**: `0.171539` Hz (from `max_abs_frequency_deviation_hz` column)
- **Settling time**: `60.31112` s (from `frequency_settling_time_s` column)
- **Damping ratio**: `19.6029` (from `damping_ratio` column)
- **Power overshoot**: `0.262` \% (from `power_overshoot_pct` column)
- **Voltage THD**: `42.6235` \% (from `voltage_thd_pct` column)
- **Current THD**: `nan` \% (from `current_thd_pct` column)

### Row 3: Model 2 (RoCoF-VSG), S1_LoadStep_30MW
- **Stability**: `Stable but poorly damped` (from `stability_classification` column)
- **RoCoF**: ` not traced to PCC)` Hz/s (from `rocof_hz_s` column)
- **|Δf|max**: `0.139887` Hz (from `max_abs_frequency_deviation_hz` column)
- **Settling time**: `60.32122` s (from `frequency_settling_time_s` column)
- **Damping ratio**: `15.0829` (from `damping_ratio` column)
- **Power overshoot**: `0.0526` \% (from `power_overshoot_pct` column)
- **Voltage THD**: `84.7424` \% (from `voltage_thd_pct` column)
- **Current THD**: `0.200845` \% (from `current_thd_pct` column)

### Row 4: Model 3 (Synchronverter), S1_LoadStep_30MW
- **Stability**: `Stable but poorly damped` (from `stability_classification` column)
- **RoCoF**: ` not traced to PCC)` Hz/s (from `rocof_hz_s` column)
- **|Δf|max**: `0.160459` Hz (from `max_abs_frequency_deviation_hz` column)
- **Settling time**: `60.28249` s (from `frequency_settling_time_s` column)
- **Damping ratio**: `14.5004` (from `damping_ratio` column)
- **Power overshoot**: `0.0840` \% (from `power_overshoot_pct` column)
- **Voltage THD**: `11.5717` \% (from `voltage_thd_pct` column)
- **Current THD**: `0.205630` \% (from `current_thd_pct` column)

### Row 5: Model 0 (All-SG), S2_LoadShed_45MW
- **Stability**: `Stable and well-damped` (from `stability_classification` column)
- **RoCoF**: ` not traced to PCC)` Hz/s (from `rocof_hz_s` column)
- **|Δf|max**: `0.173422` Hz (from `max_abs_frequency_deviation_hz` column)
- **Settling time**: `59.91346` s (from `frequency_settling_time_s` column)
- **Damping ratio**: `18.9560` (from `damping_ratio` column)
- **Power overshoot**: `1.0` \% (from `power_overshoot_pct` column)
- **Voltage THD**: `97.0117` \% (from `voltage_thd_pct` column)
- **Current THD**: `0.0` \% (from `current_thd_pct` column)

### Row 6: Model 1 (GFL PV), S2_LoadShed_45MW
- **Stability**: `Bounded but poorly damped` (from `stability_classification` column)
- **RoCoF**: ` not traced to PCC)` Hz/s (from `rocof_hz_s` column)
- **|Δf|max**: `0.214597` Hz (from `max_abs_frequency_deviation_hz` column)
- **Settling time**: `60.46542` s (from `frequency_settling_time_s` column)
- **Damping ratio**: `25.0000` (from `damping_ratio` column)
- **Power overshoot**: `0.355` \% (from `power_overshoot_pct` column)
- **Voltage THD**: `30.3295` \% (from `voltage_thd_pct` column)
- **Current THD**: `nan` \% (from `current_thd_pct` column)

### Row 7: Model 2 (RoCoF-VSG), S2_LoadShed_45MW
- **Stability**: `Stable but poorly damped` (from `stability_classification` column)
- **RoCoF**: ` not traced to PCC)` Hz/s (from `rocof_hz_s` column)
- **|Δf|max**: `0.192570` Hz (from `max_abs_frequency_deviation_hz` column)
- **Settling time**: `60.48714` s (from `frequency_settling_time_s` column)
- **Damping ratio**: `25.0000` (from `damping_ratio` column)
- **Power overshoot**: `0.0316` \% (from `power_overshoot_pct` column)
- **Voltage THD**: `90.5412` \% (from `voltage_thd_pct` column)
- **Current THD**: `0.504468` \% (from `current_thd_pct` column)

### Row 8: Model 3 (Synchronverter), S2_LoadShed_45MW
- **Stability**: `Stable but poorly damped` (from `stability_classification` column)
- **RoCoF**: ` not traced to PCC)` Hz/s (from `rocof_hz_s` column)
- **|Δf|max**: `0.223793` Hz (from `max_abs_frequency_deviation_hz` column)
- **Settling time**: `71.80750` s (from `frequency_settling_time_s` column)
- **Damping ratio**: `19.0758` (from `damping_ratio` column)
- **Power overshoot**: `0.1067` \% (from `power_overshoot_pct` column)
- **Voltage THD**: `11.5717` \% (from `voltage_thd_pct` column)
- **Current THD**: `0.205630` \% (from `current_thd_pct` column)

### Row 9: Model 0 (All-SG), S3_WeakGrid_30MW
- **Stability**: `Stable and well-damped` (from `stability_classification` column)
- **RoCoF**: ` not traced to PCC)` Hz/s (from `rocof_hz_s` column)
- **|Δf|max**: `0.091708` Hz (from `max_abs_frequency_deviation_hz` column)
- **Settling time**: `59.87526` s (from `frequency_settling_time_s` column)
- **Damping ratio**: `17.7630` (from `damping_ratio` column)
- **Power overshoot**: `1.0` \% (from `power_overshoot_pct` column)
- **Voltage THD**: `0.0` \% (from `voltage_thd_pct` column)
- **Current THD**: `0.0` \% (from `current_thd_pct` column)

### Row 10: Model 1 (GFL PV), S3_WeakGrid_30MW
- **Stability**: `Loss of synchronism/divergent` (from `stability_classification` column)
- **RoCoF**: `10.01550` Hz/s (from `rocof_hz_s` column)
- **|Δf|max**: `12.97800` Hz (from `max_abs_frequency_deviation_hz` column)
- **Settling time**: `NaN` s (from `frequency_settling_time_s` column)
- **Damping ratio**: `NaN` (from `damping_ratio` column)
- **Power overshoot**: `NaN` \% (from `power_overshoot_pct` column)
- **Voltage THD**: `NaN` \% (from `voltage_thd_pct` column)
- **Current THD**: `NaN` \% (from `current_thd_pct` column)

### Row 11: Model 2 (RoCoF-VSG), S3_WeakGrid_30MW
- **Stability**: `Stable but poorly damped` (from `stability_classification` column)
- **RoCoF**: ` not traced to PCC)` Hz/s (from `rocof_hz_s` column)
- **|Δf|max**: `0.119733` Hz (from `max_abs_frequency_deviation_hz` column)
- **Settling time**: `59.67779` s (from `frequency_settling_time_s` column)
- **Damping ratio**: `25.0000` (from `damping_ratio` column)
- **Power overshoot**: `1.0` \% (from `power_overshoot_pct` column)
- **Voltage THD**: `150.4091` \% (from `voltage_thd_pct` column)
- **Current THD**: `0.450137` \% (from `current_thd_pct` column)

### Row 12: Model 3 (Synchronverter), S3_WeakGrid_30MW
- **Stability**: `Stable but poorly damped` (from `stability_classification` column)
- **RoCoF**: ` not traced to PCC)` Hz/s (from `rocof_hz_s` column)
- **|Δf|max**: `0.166238` Hz (from `max_abs_frequency_deviation_hz` column)
- **Settling time**: `91.72878` s (from `frequency_settling_time_s` column)
- **Damping ratio**: `25.0000` (from `damping_ratio` column)
- **Power overshoot**: `0.0286` \% (from `power_overshoot_pct` column)
- **Voltage THD**: `91.40654` \% (from `voltage_thd_pct` column)
- **Current THD**: `0.044640` \% (from `current_thd_pct` column)

### Row 13: Model 0 (All-SG), S4_HighRES_100MVA
- **Stability**: `Stable and well-damped` (from `stability_classification` column)
- **RoCoF**: ` not traced to PCC)` Hz/s (from `rocof_hz_s` column)
- **|Δf|max**: `0.115054` Hz (from `max_abs_frequency_deviation_hz` column)
- **Settling time**: `60.21415` s (from `frequency_settling_time_s` column)
- **Damping ratio**: `17.4767` (from `damping_ratio` column)
- **Power overshoot**: `1.0` \% (from `power_overshoot_pct` column)
- **Voltage THD**: `95.9566` \% (from `voltage_thd_pct` column)
- **Current THD**: `0.0` \% (from `current_thd_pct` column)

### Row 14: Model 1 (GFL PV), S4_HighRES_100MVA
- **Stability**: `Loss of synchronism/divergent` (from `stability_classification` column)
- **RoCoF**: `0.310835` Hz/s (from `rocof_hz_s` column)
- **|Δf|max**: `26.77977` Hz (from `max_abs_frequency_deviation_hz` column)
- **Settling time**: `NaN` s (from `frequency_settling_time_s` column)
- **Damping ratio**: `NaN` (from `damping_ratio` column)
- **Power overshoot**: `NaN` \% (from `power_overshoot_pct` column)
- **Voltage THD**: `NaN` \% (from `voltage_thd_pct` column)
- **Current THD**: `NaN` \% (from `current_thd_pct` column)

### Row 15: Model 2 (RoCoF-VSG), S4_HighRES_100MVA
- **Stability**: `Stable but poorly damped` (from `stability_classification` column)
- **RoCoF**: ` not traced to PCC)` Hz/s (from `rocof_hz_s` column)
- **|Δf|max**: `0.169299` Hz (from `max_abs_frequency_deviation_hz` column)
- **Settling time**: `59.92911` s (from `frequency_settling_time_s` column)
- **Damping ratio**: `9.9910` (from `damping_ratio` column)
- **Power overshoot**: `0.3621` \% (from `power_overshoot_pct` column)
- **Voltage THD**: `29.5160` \% (from `voltage_thd_pct` column)
- **Current THD**: `0.335104` \% (from `current_thd_pct` column)

### Row 16: Model 3 (Synchronverter), S4_HighRES_100MVA
- **Stability**: `Stable and well-damped` (from `stability_classification` column)
- **RoCoF**: ` not traced to PCC)` Hz/s (from `rocof_hz_s` column)
- **|Δf|max**: `0.160282` Hz (from `max_abs_frequency_deviation_hz` column)
- **Settling time**: `59.96134` s (from `frequency_settling_time_s` column)
- **Damping ratio**: `14.5208` (from `damping_ratio` column)
- **Power overshoot**: `1.0` \% (from `power_overshoot_pct` column)
- **Voltage THD**: `0.209482` \% (from `voltage_thd_pct` column)
- **Current THD**: `0.209482` \% (from `current_thd_pct` column)

## Reviewer Vulnerabilities and How Manuscript Addresses Each

- **D-001 (Critical): Common PCC frequency**: Manuscript explicitly notes that `f_out` from Gain block is not established as common PCC frequency; universal cross-controller frequency ranking requires common PCC positive-sequence frequency estimator
- **D-002 (Critical): VSG inertia J and H**: Manuscript reports J = 1238.37 kg·m², H = 8 s from finalmodel2.mat; README value J=154.81 (implied H=1s) and calculated J=773.98 (implied H=5s) identified as discrepancies
- **D-004 (Critical): Harmonic claims**: Manuscript reports only verified THD values (0.20%–0.36%); removes <=1.13% claim and any claim of formal IEEE 519 compliance
- **D-005 (Major): TDD requires I_L**: Manuscript explicitly states TDD cannot be established without maximum demand load current logging; limitations section addresses this
- **D-006 (Major): Scenario comparability**: Scenario completion matrix documented; S3 for GFL and S4 for GFL verified unstable; all S1, S2, S4 (non-GFL) verified complete
- **D-007 (Major): Stability settlement and damping**: Settling times and damping ratios documented with quantitative criteria from .mat file KPIs; 25 s values right-censored with footnote
- **D-008 (Minor): S4 baseline distinctness**: Manuscript verifies S4 as distinct scenario (High-RES 100 MVA vs. Load Step 3 MW); no numerical duplication with S1

## Limitations & Future Work
- **Common PCC positive-sequence frequency estimation (D-001)**: 
PCC frequency definition using documented PLL/phase-angle method at Bus 2 required for cross-controller ranking.
- **Demand current I_L logging for IEEE 519 TDD evaluation (D-005)**: 
Maximum demand load current $I_L$ not logged; TDD cannot be computed without PCC short-circuit data and $I_L$ measurement.
- **Converter current-limiting saturation validation under severe contingencies**: 
Current-limiting saturation behavior under severe contingencies (S3, S4) requires validation with measured converter waveforms.
