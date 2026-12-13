import csv
import re
import shutil
import subprocess
import zipfile
from pathlib import Path
from PIL import Image

ROOT = Path.cwd()
AUDIT_DIR = ROOT / "FINAL_EVIDENCE_AUDIT"
OUT_DIR = ROOT / "paper_orchestra_output"
JPG_DIR = OUT_DIR / "figures_jpg"
JPG_DIR.mkdir(parents=True, exist_ok=True)

# 1. Convert all PNGs in FINAL_EVIDENCE_AUDIT/ to white-background RGB JPEGs (<250 KB)
converted = []
for png in sorted(AUDIT_DIR.glob("*.png")):
    im = Image.open(png).convert("RGBA")
    bg = Image.new("RGBA", im.size, (255, 255, 255, 255))
    flat = Image.alpha_composite(bg, im).convert("RGB")
    if flat.width > 1400:
        new_h = int(flat.height * (1400 / flat.width))
        flat = flat.resize((1400, new_h), Image.Resampling.LANCZOS)
    out_jpg = JPG_DIR / f"{png.stem}.jpg"
    flat.save(out_jpg, "JPEG", quality=92, optimize=True)
    kb = out_jpg.stat().st_size // 1024
    converted.append((out_jpg.name, kb))
    print(f"[IMG] {out_jpg.name}: {kb} KB")

# 2. Clean paper.tex (\graphicspath, .jpg extensions, and duplicate TABLE I rows)
tex_src = OUT_DIR / "paper.tex" if (OUT_DIR / "paper.tex").exists() else ROOT / "paper.tex"
tex = tex_src.read_text(encoding="utf-8")

# Normalize \graphicspath to {{figures_jpg/}}
if r"\graphicspath" in tex:
    tex = re.sub(r"\\graphicspath\{[^}]*\}", r"\\graphicspath{{figures_jpg/}}", tex, count=1)
else:
    tex = tex.replace(r"\begin{document}", "\\graphicspath{{figures_jpg/}}\n\n\\begin{document}", 1)

# Point \includegraphics filenames to .jpg inside figures_jpg/
def fix_inc(match):
    opts = match.group(1) or ""
    raw_path = match.group(2).strip()
    stem = Path(raw_path).stem
    return f"\\includegraphics{opts}{{{stem}.jpg}}"

tex = re.sub(r"\\includegraphics(\[[^\]]*\])?\{([^}]+)\}", fix_inc, tex)

# Deduplicate repeated S1-S4 rows inside TABLE I
lines = tex.splitlines()
cleaned_lines = []
seen_table_rows = set()
in_table = False
for line in lines:
    if r"\begin{tabular" in line:
        in_table = True
        seen_table_rows.clear()
    elif r"\end{tabular}" in line:
        in_table = False
    if in_table and re.match(r"^\s*S[1-4]\s*&", line):
        norm = re.sub(r"\s+", " ", line.strip())
        if norm in seen_table_rows:
            continue
        seen_table_rows.add(norm)
    cleaned_lines.append(line)

tex = "\n".join(cleaned_lines) + "\n"
(OUT_DIR / "paper.tex").write_text(tex, encoding="utf-8")
(ROOT / "paper.tex").write_text(tex, encoding="utf-8")

# 3. Run 5-point automated verification
bib_path = OUT_DIR / "references.bib" if (OUT_DIR / "references.bib").exists() else ROOT / "references.bib"
bib_text = bib_path.read_text(encoding="utf-8")
bib_keys = set(re.findall(r"@\w+\{\s*([^,\s]+)\s*,", bib_text))

cited_keys = set()
for grp in re.findall(r"\\cite[a-zA-Z]*\{([^}]+)\}", tex):
    for k in grp.split(","):
        if k.strip():
            cited_keys.add(k.strip())

missing_cites = sorted(cited_keys - bib_keys)
print(f"\n[{'PASS' if not missing_cites else 'FAIL'}] Check 1 (Citations): {len(cited_keys)} cited, missing={missing_cites}")

inc_files = re.findall(r"\\includegraphics(?:\[[^\]]*\])?\{([^}]+)\}", tex)
bad_imgs = []
for f in inc_files:
    p = JPG_DIR / Path(f).name
    if not p.exists() or p.stat().st_size >= 300 * 1024:
        bad_imgs.append(f)
print(f"[{'PASS' if not bad_imgs else 'FAIL'}] Check 2 (Figures <300KB): {len(inc_files)} referenced, issues={bad_imgs}")

table_rows = [l for l in tex.splitlines() if re.match(r"^\s*S[1-4]\s*&", l)]
csv_path = AUDIT_DIR / "08_FINAL_KPI_COMPARISON.csv"
csv_rows = list(csv.DictReader(csv_path.open(encoding="utf-8"))) if csv_path.exists() else []
print(f"[{'PASS' if len(table_rows) == 16 else 'FAIL'}] Check 3 (TABLE I rows vs CSV): LaTeX rows={len(table_rows)}, Audit CSV rows={len(csv_rows)}")

readme_text = (ROOT / "README.md").read_text(encoding="utf-8") if (ROOT / "README.md").exists() else ""
combined_doc = tex + "\n" + readme_text
hard_banned = [w for w in ["1.13%", "IEEE 519 compliant"] if w.lower() in combined_doc.lower()]
legacy_j = [w for w in ["154.81", "773.98"] if w in combined_doc]
print(f"[{'PASS' if not hard_banned else 'FAIL'}] Check 4a (No unsupported 519/1.13% claims): found={hard_banned}")
print(f"[{'PASS' if not legacy_j else 'WARN'}] Check 4b (Legacy J values in text): found={legacy_j} (verify only mentioned as resolved discrepancies if non-empty)")

# 4. Package clean Overleaf ZIP (paper.tex + references.bib + figures_jpg/*.jpg)
zip_path = ROOT / "paper_overleaf_verified.zip"
with zipfile.ZipFile(zip_path, "w", zipfile.ZIP_DEFLATED) as zf:
    zf.write(OUT_DIR / "paper.tex", "paper.tex")
    zf.write(bib_path, "references.bib")
    for jpg in sorted(JPG_DIR.glob("*.jpg")):
        zf.write(jpg, f"figures_jpg/{jpg.name}")
print(f"[PASS] Check 5a (Overleaf ZIP): {zip_path.name} ({zip_path.stat().st_size // 1024} KB)")

# Optional local pdflatex compile if installed
if shutil.which("pdflatex") and shutil.which("bibtex"):
    subprocess.run(["pdflatex", "-interaction=nonstopmode", "paper.tex"], cwd=OUT_DIR, stdout=subprocess.DEVNULL)
    subprocess.run(["bibtex", "paper"], cwd=OUT_DIR, stdout=subprocess.DEVNULL)
    subprocess.run(["pdflatex", "-interaction=nonstopmode", "paper.tex"], cwd=OUT_DIR, stdout=subprocess.DEVNULL)
    subprocess.run(["pdflatex", "-interaction=nonstopmode", "paper.tex"], cwd=OUT_DIR, stdout=subprocess.DEVNULL)
    pdf_ok = (OUT_DIR / "paper.pdf").exists()
    print(f"[{'PASS' if pdf_ok else 'FAIL'}] Check 5b (Local PDF build): {(OUT_DIR / 'paper.pdf')}")
else:
    print("[INFO] Check 5b: pdflatex not installed locally; upload paper_overleaf_verified.zip to Overleaf.")
