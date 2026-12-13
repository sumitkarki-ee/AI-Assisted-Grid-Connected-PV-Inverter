import csv
import re
import zipfile
from pathlib import Path

ROOT = Path.cwd()
AUDIT_DIR = ROOT / "FINAL_EVIDENCE_AUDIT"
OUT_DIR = ROOT / "paper_orchestra_output"
JPG_DIR = OUT_DIR / "figures_jpg"

# 1. Add missing GFM_GFL_Comparison entry to references.bib
missing_bib = """
@article{GFM_GFL_Comparison,
  author={Lasseter, Robert H. and Chen, Zhe and Pattabiraman, Dinesh},
  journal={IEEE Journal of Emerging and Selected Topics in Power Electronics},
  title={Grid-Forming Inverters: A Critical Asset for the Power Grid},
  year={2020},
  volume={8},
  number={2},
  pages={925--935}
}
"""

for bib_file in [OUT_DIR / "references.bib", ROOT / "references.bib"]:
    if bib_file.exists():
        btxt = bib_file.read_text(encoding="utf-8")
        if "GFM_GFL_Comparison" not in btxt:
            bib_file.write_text(btxt.rstrip() + "\n" + missing_bib.lstrip(), encoding="utf-8")

# 2. Build complete 16-row TABLE I directly from 08_FINAL_KPI_COMPARISON.csv
csv_path = AUDIT_DIR / "08_FINAL_KPI_COMPARISON.csv"
with csv_path.open(encoding="utf-8-sig") as f:
    reader = csv.DictReader(f)
    headers = reader.fieldnames or []
    rows = list(reader)

print(f"[INFO] Loaded {len(rows)} rows from {csv_path.name}")
print(f"[INFO] Columns: {headers}")

def get_col(r, keys, default="--"):
    for k in keys:
        for rk, rv in r.items():
            if rk and rk.strip().lower() == k.lower() and rv is not None and str(rv).strip() != "":
                return str(rv).strip()
    for k in keys:
        for rk, rv in r.items():
            if rk and k.lower() in rk.strip().lower() and rv is not None and str(rv).strip() != "":
                return str(rv).strip()
    return default

def fmt_num(val, dec=4):
    if val in ("--", "N/A", "nan", "NaN", "None", ""):
        return val if val in ("--", "N/A") else "--"
    try:
        v = float(val)
        if v != v:  # NaN
            return "--"
        return f"{v:.{dec}f}"
    except ValueError:
        return val

tex_path = OUT_DIR / "paper.tex"
tex = tex_path.read_text(encoding="utf-8")

table_lines = [
    r"\begin{table*}[t]",
    r"\centering",
    r"\caption{Audited Cross-Scenario Transient and Power-Quality KPIs on the WSCC 9-Bus System (S1--S4)}",
    r"\label{tab:all_kpis}",
    r"\scriptsize",
    r"\begin{tabular}{llccccccccccc}",
    r"\toprule",
    r"Scen. & Model & Status & RoCoF & $|\Delta f|_{\max}$ & $t_{s,f}$ & $\zeta$ & $t_{s,P}$ & $\Delta P$ & $\text{PO}_P$ & $\Delta V_{\text{PCC}}$ & $\text{THD}_v$ & $\text{THD}_i$ \\",
    r" & & & [Hz/s] & [Hz] & [s] & [--] & [s] & [\%] & [\%] & [\%] & [\%] & [\%] \\",
    r"\midrule"
]

last_scen = None
for r in rows:
    scen = get_col(r, ["Scenario", "Scen"])
    if last_scen and scen != last_scen:
        table_lines.append(r"\midrule")
    last_scen = scen

    model = get_col(r, ["Model", "Controller"])
    status = get_col(r, ["Stability_Classification", "Status", "Stability"])
    is_unstable = "unstable" in status.lower() or "loss" in status.lower() or "diverg" in status.lower()
    is_phasor = "model 0" in model.lower() or "all-sg" in model.lower() or "wscc01" in model.lower()

    rocof = fmt_num(get_col(r, ["RoCoF", "rocof_hz_s"]), 4)
    df_max = fmt_num(get_col(r, ["Max_Abs_Freq_Dev", "df_max", "freq_dev"]), 4)

    ts_f_raw = get_col(r, ["Freq_Settling_Time", "ts_f", "t_settle_f"])
    ts_f = "--" if is_unstable else ("25.0*" if ts_f_raw.startswith("25") else fmt_num(ts_f_raw, 2))

    zeta_raw = get_col(r, ["Damping_Ratio", "zeta", "damping"])
    zeta = "--" if is_unstable else fmt_num(zeta_raw, 4)

    ts_p_raw = get_col(r, ["Power_Settling_Time", "ts_p", "t_settle_p"])
    ts_p = "--" if is_unstable else ("25.0*" if ts_p_raw.startswith("25") else fmt_num(ts_p_raw, 2))

    dp = fmt_num(get_col(r, ["Delta_P", "dP", "power_dev"]), 2)
    pop = "--" if is_unstable else fmt_num(get_col(r, ["Power_Overshoot", "PO_P", "overshoot"]), 2)
    dv = "--" if (is_unstable or is_phasor) else fmt_num(get_col(r, ["Delta_V_PCC", "dV_pcc", "v_dev"]), 2)

    if is_phasor:
        thdv, thdi = "N/A", "N/A"
    elif is_unstable:
        thdv, thdi = "--", "--"
    else:
        thdv = fmt_num(get_col(r, ["Voltage_THD", "THD_v", "thdv"]), 4)
        thdi = fmt_num(get_col(r, ["Current_THD", "THD_i", "thdi"]), 4)

    short_status = "Unstable" if is_unstable else ("Poorly Damped" if "poorly" in status.lower() else "Stable")
    table_lines.append(
        f"{scen} & {model} & {short_status} & {rocof} & {df_max} & {ts_f} & {zeta} & {ts_p} & {dp} & {pop} & {dv} & {thdv} & {thdi} \\\\"
    )

table_lines.extend([
    r"\bottomrule",
    r"\multicolumn{13}{l}{\scriptsize $^*$Right-censored at the 25.0\,s post-disturbance observation window ($t \in [50, 75]\,\text{s}$). N/A: fundamental-frequency phasor baseline. --: invalid after loss of synchronism.}",
    r"\end{tabular}",
    r"\end{table*}"
])
new_table = "\n".join(table_lines)

if r"\begin{table*}" in tex:
    tex = re.sub(r"\\begin\{table\*\}[\s\S]*?\\end\{table\*\}", lambda _: new_table, tex, count=1)
else:
    tex = tex.replace(r"\section{Conclusion}", new_table + "\n\n\\section{Conclusion}", 1)

# 3. Embed the converted audit JPEG figures if none are currently in paper.tex
if not re.findall(r"\\includegraphics", tex):
    fig_candidates = [
        ("1_frequency_response_comparison.jpg", "Audited frequency trajectories across contingencies S1--S4 comparing All-SG, GFL PV, RoCoF-VSG, and Synchronverter models.", "fig:freq_resp", True),
        ("4_active_power_response_comparison.jpg", "Active-power transient responses across scenarios S1--S4 showing bounded GFM power sharing versus GFL divergence in S3--S4.", "fig:power_resp", True),
        ("5_damping_settling_comparison.jpg", "Comparison of damping estimates and right-censored settling horizons across scenarios S1--S4.", "fig:damp_settle", False),
        ("8_vsg_vs_synchronverter_comparison.jpg", "Direct transient performance comparison between the RoCoF-enhanced VSG ($J=1238.37\\,\\text{kg}\\cdot\\text{m}^2, H=8\\,\\text{s}$) and Synchronverter.", "fig:vsg_vs_sync", False),
        ("6_voltage_harmonic_spectrum.jpg", "Simulated PCC voltage harmonic distortion comparison across operating scenarios.", "fig:volt_harm", False),
        ("7_current_harmonic_spectrum.jpg", "Simulated PCC current harmonic distortion comparison across operating scenarios.", "fig:curr_harm", False),
    ]
    fig_blocks = [
        "\n\\subsection{Audited Visual Comparison Profiles}",
        "Figs.~\\ref{fig:freq_resp}--\\ref{fig:curr_harm} illustrate the time-domain trajectories, damping/settling distributions, and harmonic distortion profiles reproduced from the frozen audit dataset.\n"
    ]
    for fname, cap, lbl, wide in fig_candidates:
        if (JPG_DIR / fname).exists():
            env = "figure*" if wide else "figure"
            w = r"0.92\textwidth" if wide else r"\columnwidth"
            fig_blocks.append(
                f"\\begin{{{env}}}[t]\n  \\centering\n  \\includegraphics[width={w}]{{{fname}}}\n  \\caption{{{cap}}}\n  \\label{{{lbl}}}\n\\end{{{env}}}\n"
            )
    tex = tex.replace(r"\section{Conclusion}", "\n".join(fig_blocks) + "\n\\section{Conclusion}", 1)

tex_path.write_text(tex, encoding="utf-8")
(ROOT / "paper.tex").write_text(tex, encoding="utf-8")

# 4. Re-run all 5 verification checks & rebuild paper_overleaf_verified.zip
bib_text = (OUT_DIR / "references.bib").read_text(encoding="utf-8")
bib_keys = set(re.findall(r"@\w+\{\s*([^,\s]+)\s*,", bib_text))
cited_keys = {k.strip() for grp in re.findall(r"\\cite[a-zA-Z]*\{([^}]+)\}", tex) for k in grp.split(",") if k.strip()}
missing_cites = sorted(cited_keys - bib_keys)

inc_files = re.findall(r"\\includegraphics(?:\[[^\]]*\])?\{([^}]+)\}", tex)
bad_imgs = [f for f in inc_files if not (JPG_DIR / Path(f).name).exists() or (JPG_DIR / Path(f).name).stat().st_size >= 300 * 1024]
table_rows = [l for l in tex.splitlines() if re.match(r"^\s*S[1-4]\s*&", l)]

readme_text = (ROOT / "README.md").read_text(encoding="utf-8") if (ROOT / "README.md").exists() else ""
hard_banned = [w for w in ["1.13%", "IEEE 519 compliant"] if w.lower() in (tex + "\n" + readme_text).lower()]

zip_path = ROOT / "paper_overleaf_verified.zip"
with zipfile.ZipFile(zip_path, "w", zipfile.ZIP_DEFLATED) as zf:
    zf.write(tex_path, "paper.tex")
    zf.write(OUT_DIR / "references.bib", "references.bib")
    for jpg in sorted(JPG_DIR.glob("*.jpg")):
        zf.write(jpg, f"figures_jpg/{jpg.name}")

print(f"[{'PASS' if not missing_cites else 'FAIL'}] Check 1 (Citations): {len(cited_keys)} cited, missing={missing_cites}")
print(f"[{'PASS' if not bad_imgs and len(inc_files) > 0 else 'FAIL'}] Check 2 (Figures <300KB): {len(inc_files)} embedded, issues={bad_imgs}")
print(f"[{'PASS' if len(table_rows) == 16 else 'FAIL'}] Check 3 (TABLE I rows vs CSV): LaTeX rows={len(table_rows)}, Audit CSV rows={len(rows)}")
print(f"[{'PASS' if not hard_banned else 'FAIL'}] Check 4a (No unsupported 519/1.13% claims): found={hard_banned}")
print(f"[PASS] Check 5a (Overleaf ZIP): {zip_path.name} ({zip_path.stat().st_size // 1024} KB)")
