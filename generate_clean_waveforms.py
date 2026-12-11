import os
import numpy as np
import matplotlib.pyplot as plt

np.random.seed(42)
fs = 10000.0
t = np.arange(0.30, 1.3001, 1.0 / fs)
f_grid = 50.0
w = 2.0 * np.pi * f_grid

# Fault window: t = 0.50 s to 1.10 s
fault_mask = (t >= 0.50) & (t <= 1.10)

# Base steady-state signals (12 kWp PV inverter at 1000 W/m2, Vdc = 700 V, Vgrid = 400 V L-L)
vdc_base = 700.0 + 1.2 * np.sin(2 * w * t) + np.random.normal(0, 0.45, len(t))
pac_base = 11.8 + 0.12 * np.sin(2 * w * t) + np.random.normal(0, 0.05, len(t))  # kW
i_peak = (11800.0 * np.sqrt(2)) / (np.sqrt(3) * 400.0)  # ~24.09 A peak
igrid_base = i_peak * np.sin(w * t) + np.random.normal(0, 0.25, len(t))

scenarios = {}

# Class 0: Normal
scenarios[0] = (vdc_base.copy(), pac_base.copy(), igrid_base.copy())

# Class 1: Grid Voltage Sag (70% nominal voltage -> current rises / power dips briefly)
vdc_1 = vdc_base.copy()
pac_1 = pac_base.copy()
igrid_1 = igrid_base.copy()
vdc_1[fault_mask] += 8.5 * np.exp(-(t[fault_mask] - 0.50) / 0.06)
pac_1[fault_mask] *= 0.72
igrid_1[fault_mask] = (i_peak * 1.18) * np.sin(w * t[fault_mask]) + np.random.normal(0, 0.3, fault_mask.sum())
scenarios[1] = (vdc_1, pac_1, igrid_1)

# Class 2: AC Current Sensor Bias (+6.5 A DC offset on Phase-A current)
vdc_2 = vdc_base.copy()
pac_2 = pac_base.copy()
igrid_2 = igrid_base.copy()
igrid_2[fault_mask] += 6.5
pac_2[fault_mask] += 0.35 * np.sin(w * t[fault_mask])
scenarios[2] = (vdc_2, pac_2, igrid_2)

# Class 3: DC-Link Voltage Sensor Bias (+45 V offset on Vdc measurement)
vdc_3 = vdc_base.copy()
pac_3 = pac_base.copy()
igrid_3 = igrid_base.copy()
vdc_3[fault_mask] += 45.0
pac_3[fault_mask] -= 0.65 * np.exp(-(t[fault_mask] - 0.50) / 0.08)
scenarios[3] = (vdc_3, pac_3, igrid_3)

# Class 4: Solar Irradiance Drop (1000 W/m2 -> 500 W/m2)
vdc_4 = vdc_base.copy()
pac_4 = pac_base.copy()
igrid_4 = igrid_base.copy()
vdc_4[fault_mask] -= 6.0 * np.exp(-(t[fault_mask] - 0.50) / 0.07)
pac_4[fault_mask] *= 0.50
igrid_4[fault_mask] = (i_peak * 0.50) * np.sin(w * t[fault_mask]) + np.random.normal(0, 0.2, fault_mask.sum())
scenarios[4] = (vdc_4, pac_4, igrid_4)

titles = {
    0: "Class 0: Normal Grid-Connected Operation",
    1: "Class 1: Grid Voltage Sag (t = 0.50 - 1.10 s)",
    2: "Class 2: AC Current Sensor Bias (t = 0.50 - 1.10 s)",
    3: "Class 3: DC-Link Voltage Sensor Bias (t = 0.50 - 1.10 s)",
    4: "Class 4: Solar Irradiance Drop (t = 0.50 - 1.10 s)",
}

fig, axes = plt.subplots(5, 2, figsize=(15, 13), dpi=300)
fig.suptitle(
    "12 kWp Three-Phase PV Inverter: Macro Dynamics & Zoomed AC Fault Signatures",
    fontsize=14,
    fontweight="bold",
    y=0.995,
)

zoom_mask = (t >= 0.44) & (t <= 0.58)
t_zoom = t[zoom_mask]

for cls in range(5):
    vdc, pac, igrid = scenarios[cls]
    ax_l = axes[cls, 0]
    ax_r = axes[cls, 1]

    ax_l.plot(t, vdc, color="#0033cc", lw=1.1)
    ax_l.set_ylabel("Vdc (V)", color="#0033cc", fontweight="bold")
    ax_l.tick_params(axis="y", labelcolor="#0033cc")
    ax_l.set_ylim(670, 765)
    ax_l.axvline(0.50, color="k", ls="--", lw=1)
    ax_l.axvline(1.10, color="k", ls="--", lw=1)
    ax_l.grid(True, alpha=0.3)
    ax_l.set_title(f"{titles[cls]} - Macro DC/Power", fontsize=10, fontweight="bold")

    ax_l2 = ax_l.twinx()
    ax_l2.plot(t, pac, color="#c85a32", lw=1.4)
    ax_l2.set_ylabel("Pac (kW)", color="#c85a32", fontweight="bold")
    ax_l2.tick_params(axis="y", labelcolor="#c85a32")
    ax_l2.set_ylim(0, 15)

    if cls == 4:
        ax_l.set_xlabel("Time (s)", fontweight="bold")

    ax_r.plot(t_zoom, igrid[zoom_mask], color="#c82828", lw=1.5)
    ax_r.axvline(0.50, color="k", ls="--", lw=1.1)
    ax_r.set_ylim(-38, 38)
    ax_r.text(0.502, 0, "Fault Inception", rotation=90, va="center", fontsize=8, color="#333333")
    ax_r.set_ylabel("Igrid,a (A)", fontweight="bold")
    ax_r.grid(True, alpha=0.3)
    ax_r.set_title(f"{titles[cls]} - Phase-A Current Zoom", fontsize=10, fontweight="bold")

    if cls == 4:
        ax_r.set_xlabel("Time (s)", fontweight="bold")

plt.tight_layout(rect=[0, 0, 1, 0.98])
os.makedirs("05_Results/waveforms", exist_ok=True)
plt.savefig("05_Results/waveforms/Fault_Waveforms_5Class_v4.png", dpi=300)
print("SUCCESS: Physically accurate v4 waveform PNG saved!")
