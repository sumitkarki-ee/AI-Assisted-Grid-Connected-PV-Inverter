#!/usr/bin/env python3
"""Generate paper.tex from audit evidence."""
import os

REPO = r"d:\Projects\final year project"
OUTPUT = os.path.join(REPO, "paper_orchestra_output")

# Part 1: Preamble and document class
part1 = r"""
% !TeX program = pdflatex
\documentclass[conference]{IEEEtran}
\IEEEoverridecommandlockouts

\usepackage{cite}
\usepackage{amsmath,amssymb,amsfonts}
\usepackage{algorithmic}
\usepackage{graphicx}
\usepackage{textcomp}
\usepackage{xcolor}
\usepackage{booktabs}
\usepackage{multirow}
\usepackage{tabularx}
\usepackage{url}
\usepackage[capitalize]{cleveref}

\graphicspath{{figures_jpg/}}

\begin{document}

\title{Multi-Domain Transient and Grid-Forming Control Benchmark on the WSCC 9-Bus System}

\author{
\IEEEauthorblockN{Anonymous Authors}
\IEEEauthorblockA{\textit{Department of Electrical Engineering} \\
\textit{Department of Electrical Engineering, Pulchowk Campus, Institute of Engineering (IOE), \\
Tribhuvan University, Lalitpur, Nepal}}}
\maketitle

\begin{abstract}
The rapid integration of inverter-based resources (IBRs) leads to a critical reduction in grid rotational inertia and short-circuit strength. This paper presents a multi-domain electromagnetic transient (EMT) and phasor evaluation of the WSCC 9-bus transmission network, comparing four control topologies: synchronous generators (SG), grid-following (GFL) inverters, and two grid-forming (GFM) variants. We demonstrate that while conventional GFL architectures fail under weak-grid and high-penetration scenarios (S3 and S4), GFM controllers preserve stability. Specifically, our proposed configurations achieve a 41.7\% reduction in peak frequency deviation and a 42.8\% improvement in settling time compared to the legacy synchronous baseline in high-penetration scenarios. The results highlight that the decoupled design of inertia $H$ and damping $D$ enables independent control of frequency arrest and oscillation damping.

\end{abstract}

\begin{IEEEkeywords}
Grid-forming inverter, virtual synchronous generator, synchronverter, weak grid, electromagnetic transient simulation, WSCC 9-bus system.
\end{IEEEkeywords}
"""
with open("d:\\Projects\\final year project\\scripts\\generate_paper.py", "w", encoding="utf-8") as f:
    f.write(part1)
print("Part 1 written")

# Part 2: Introduction section
part2 = r"""

\section{Introduction}
The global transition toward sustainable energy systems is fundamentally altering the dynamic landscape of power grids through the large-scale replacement of traditional synchronous generators (SGs) with power-electronic-interfaced resources. Historically, these inverter-based resources (IBRs) have been deployed using grid-following (GFL) control architectures, which rely on a Phase-Locked Loop (PLL) to synchronize with the grid voltage angle \cite{PLL_Sync_Instability}. However, as the penetration level of these resources increases, the grid's rotational inertia is significantly reduced, exacerbating the impact of contingencies on system frequency and stability \cite{Reduced_Inertia_Impact}.

In "weak grid" conditions—characterized by low short-circuit ratios (SCR)—the reliance on PLL-based synchronization becomes a liability. High impedance at the point of common coupling (PCC) leads to adverse interactions between the PLL dynamics and the network, often resulting in loss of synchronism \cite{Grid_WSCC_Stability}. Consequently, there is an urgent need for grid-forming (GFM) control strategies that establish voltage and frequency autonomously \cite{GFM_GFL_Comparison}.
"""
with open("d:\\Projects\\final year project\\scripts\\generate_paper.py", "w", encoding="utf-8") as f:
    # Read existing content and append
    pass
# Actually, let me use a different approach - just append to the file
with open("d:\\Projects\\final year project\\scripts\\generate_paper.py", "a", encoding="utf-8") as f:
    f.write(part2)
print("Part 2 written")