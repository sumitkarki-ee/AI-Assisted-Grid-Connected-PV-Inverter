import re
import zipfile
from pathlib import Path

ROOT = Path.cwd()
OUT_DIR = ROOT / "paper_orchestra_output"
JPG_DIR = OUT_DIR / "figures_jpg"

def replace_braced_command(text, start_token, replacement):
    idx = text.find(start_token)
    if idx == -1:
        return text
    brace_start = text.find("{", idx)
    depth = 0
    for i in range(brace_start, len(text)):
        if text[i] == "{":
            depth += 1
        elif text[i] == "}":
            depth -= 1
            if depth == 0:
                return text[:idx] + replacement + text[i + 1 :]
    return text

# 1. Fix \graphicspath{{figures_jpg/}}} and replace Anonymous Authors block
tex_path = OUT_DIR / "paper.tex"
tex = tex_path.read_text(encoding="utf-8")

tex = re.sub(r"\\graphicspath\{+\s*[^}]+\s*\}+", r"\\graphicspath{{figures_jpg/}}", tex)

author_block = r"""\author{\IEEEauthorblockN{Raju Bahardar}
\IEEEauthorblockA{\textit{Department of Electrical Engineering} \\
\textit{Pulchowk Campus, Institute of Engineering (IOE)}\\
\textit{Tribhuvan University}\\
Lalitpur, Nepal \\
rajubahardar7@gmail.com}
\and
\IEEEauthorblockN{Anil Kumar Panjiyar}
\IEEEauthorblockA{\textit{Department of Electrical Engineering} \\
\textit{Pulchowk Campus, Institute of Engineering (IOE)}\\
\textit{Tribhuvan University}\\
Lalitpur, Nepal \\
anil.panjiyar@pcampus.edu.np}}"""

tex = replace_braced_command(tex, r"\author", author_block)

tex_path.write_text(tex, encoding="utf-8")
(ROOT / "paper.tex").write_text(tex, encoding="utf-8")

# 2. Fix IEEE_Standards BibTeX entry so author and institution/journal are populated
ieee_std_entry = """@techreport{IEEE_Standards,
  author      = {{IEEE Standards Association}},
  title       = {{IEEE Standard for Harmonic Control in Electric Power Systems}},
  institution = {IEEE},
  number      = {IEEE Std 519-2022},
  year        = {2022},
  pages       = {1--31}
}"""

for bib_file in [OUT_DIR / "references.bib", ROOT / "references.bib"]:
    if bib_file.exists():
        btxt = bib_file.read_text(encoding="utf-8")
        m = re.search(r"@\w+\{\s*IEEE_Standards\s*,", btxt)
        if m:
            btxt = replace_braced_command(btxt, m.group(0), ieee_std_entry)
        else:
            btxt = btxt.rstrip() + "\n\n" + ieee_std_entry + "\n"
        bib_file.write_text(btxt, encoding="utf-8")

# 3. Rebuild paper_overleaf_verified.zip and verify brace balance
zip_path = ROOT / "paper_overleaf_verified.zip"
with zipfile.ZipFile(zip_path, "w", zipfile.ZIP_DEFLATED) as zf:
    zf.write(tex_path, "paper.tex")
    zf.write(OUT_DIR / "references.bib", "references.bib")
    for jpg in sorted(JPG_DIR.glob("*.jpg")):
        zf.write(jpg, f"figures_jpg/{jpg.name}")

open_b = tex.count("{")
close_b = tex.count("}")
print(f"[{'PASS' if open_b == close_b else 'FAIL'}] Brace balance: {{={open_b}, }}={close_b}")
print(f"[{'PASS' if 'Raju Bahardar' in tex and 'Anil Kumar Panjiyar' in tex else 'FAIL'}] Authors populated")
print(f"[{'PASS' if r'\\graphicspath{{figures_jpg/}}' in tex and r'figures_jpg/}}}' not in tex else 'FAIL'}] \\graphicspath clean")
print(f"[PASS] Rebuilt {zip_path.name} ({zip_path.stat().st_size // 1024} KB)")
