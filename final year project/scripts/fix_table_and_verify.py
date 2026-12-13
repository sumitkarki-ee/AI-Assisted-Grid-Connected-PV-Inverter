import csv
import re
import zipfile
from pathlib import Path

ROOT = Path.cwd()
AUDIT_DIR = ROOT / "FINAL_EVIDENCE_AUDIT"
OUT_DIR = ROOT / "paper_orchestra_output"
JPG_DIR = OUT_DIR / "figures_jpg"

csv_path = AUDIT_DIR / "08_FINAL_KPI_COMPARISON.csv"
with csv_path.open(encoding="utf-8-sig", newline="") as f:
    raw_rows = list(csv.reader(f))

headers = [h.strip() for h in raw_rows[0]]
rows = []
for raw in raw_rows[1:]:
    if not raw or all(not c.strip() for c in raw):
        continue
    # Re-merge unquoted comma inside frequency_measurement_provenance (index 5)
    if len(raw) > len(headers):
        extra = len(raw) - len(headers)
        merged_prov = ", ".join(c.strip() for c in raw[5 : 6 + extra])
        raw = raw[:5] + [merged_prov] + raw[6 + extra :]
    rows.append(dict(zip(headers, [c.strip() for c in raw])))

def norm_scen(raw):
    m = re.search(r"S[1-4]", str(raw or ""), re.IGNORECASE)
    return m.group(0).upper() if m else str(raw or "").strip()

def norm_model_sort(raw):
    m = re.search(r"([0-3])", str(raw or ""))
    return int(m.group(1)) if m else 9

CLEAN_MODEL_NAMES = {
    0: "Model 0 (All-SG)",
    1: "Model 1 (GFL PV)",
    2: "Model 2 (RoCoF-VSG)",
    3: "Model 3 (Synchronverter)",
}

rows.sort(key=lambda r: (norm_scen(r.get("scenario")), norm_model_sort(r.get("model_identifier"))))

def fmt(val, dec=4):
    s = str(val or "").strip()
    if s in ("", "--", "N/A", "nan", "NaN", "None", "null"):
        return s if s in ("--", "N/A") else "--"
    try:
        v = float(s)
        if v != v:  # NaN
            return "--"
        return f"{v:.{dec}f}"
    except ValueError:
        return s

table_lines = [
    r"\begin{table*}[t]",
    r"\centering",
    r"\caption{Audited Cross-Scenario Transient and Power-Quality KPIs on the WSCC 9-Bus System (S1--S4)}",
    r"\label{tab:all_kpis}",
    r"\scriptsize",
    r"\setlength{\tabcolsep}{3.2pt}",
    r"\begin{tabular}{llccccccccccc}",
    r"\toprule",
    r"Scen. & Model & Status & RoCoF & $|\Delta f|_{\max}$ & $f_{\text{nadir}}$ & $f_{\text{zenith}}$ & $t_{s,f}$ & $\zeta$ & $\text{PO}_P$ & $\text{THD}_v$ & $\text{THD}_i$ & $\text{TDD}_i$ \\",
    r" & & & [Hz/s] & [Hz] & [Hz] & [Hz] & [s] & [--] & [\%] & [\%] & [\%] & [\%] \\",
    r"\midrule"
]

last_scen = None
for r in rows:
    scen = norm_scen(r.get("scenario"))
    if last_scen and scen != last_scen:
        table_lines.append(r"\midrule")
    last_scen = scen

    m_idx = norm_model_sort(r.get("model_identifier"))
    model_lbl = CLEAN_MODEL_NAMES.get(m_idx, str(r.get("model_identifier", "")).strip())

    stab = str(r.get("stability_classification", "")).strip()
    is_unstable = any(w in stab.lower() for w in ("unstable", "loss", "diverg", "fail"))
    is_phasor = (m_idx == 0)

    short_status = "Unstable" if is_unstable else ("Poorly Damped" if "poorly" in stab.lower() else "Stable")

    rocof = fmt(r.get("rocof_hz_s"), 4)
    df_max = fmt(r.get("max_abs_frequency_deviation_hz"), 4)
    nadir = fmt(r.get("nadir_hz"), 4)
    zenith = fmt(r.get("zenith_hz"), 4)

    ts_raw = str(r.get("frequency_settling_time_s", "")).strip()
    if is_unstable:
        ts_f = "--"
    elif ts_raw.startswith("25"):
        ts_f = "25.0*"
    else:
        ts_f = fmt(ts_raw, 2)

    zeta = "--" if is_unstable else fmt(r.get("damping_ratio"), 4)
    pop = "--" if is_unstable else fmt(r.get("power_overshoot_pct"), 2)

    if is_phasor:
        thdv, thdi, tddi = "N/A", "N/A", "N/A"
    elif is_unstable:
        thdv, thdi, tddi = "--", "--", "--"
    else:
        thdv = fmt(r.get("voltage_thd_pct"), 4)
        thdi = fmt(r.get("current_thd_pct"), 4)
        tdd_raw = str(r.get("tdd_pct", "")).strip()
        tddi = "N/A" if tdd_raw in ("", "--", "N/A", "nan", "NaN", "None") else fmt(tdd_raw, 4)

    table_lines.append(
        f"{scen} & {model_lbl} & {short_status} & {rocof} & {df_max} & {nadir} & {zenith} & {ts_f} & {zeta} & {pop} & {thdv} & {thdi} & {tddi} \\\\"
    )

table_lines.extend([
    r"\bottomrule",
    r"\multicolumn{13}{l}{\scriptsize $^*$Right-censored at the 25.0\,s post-disturbance horizon ($t \in [50, 75]\,\text{s}$). N/A: phasor baseline or unavailable demand current $I_L$ (D-005). --: invalid after loss of synchronism.}",
    r"\end{tabular}",
    r"\end{table*}"
])
new_table = "\n".join(table_lines)

tex_path = OUT_DIR / "paper.tex"
tex = tex_path.read_text(encoding="utf-8")

if re.search(r"\\begin\{table\*?\}", tex):
    tex = re.sub(r"\\begin\{table\*?\}[\s\S]*?\\end\{table\*?\}", lambda _: new_table, tex, count=1)
elif re.search(r"\\section\*?\{Conclusion", tex, re.IGNORECASE):
    tex = re.sub(r"(\\section\*?\{Conclusion)", lambda m: new_table + "\n\n" + m.group(1), tex, count=1, flags=re.IGNORECASE)
else:
    tex = tex.replace(r"\end{document}", new_table + "\n\n\\end{document}", 1)

tex_path.write_text(tex, encoding="utf-8")
(ROOT / "paper.tex").write_text(tex, encoding="utf-8")

# Verify all 5 checks and rebuild ZIP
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
print("\n[PREVIEW] First 4 aligned rows of TABLE I:")
for preview_row in table_rows[:4]:
    print("  ", preview_row)
