# HF paper Figures 2 to 5, redrawn on HFF Dec 1 clean (3 December 2026)

These are Figures 2 to 5 of the revised HF manuscript (`HF_manuscript_DEC-3-2026 revised numbers Dec1clean v2.docx`,
hsf repo, `projects/hee/manuscriptresponses/`). They are redrawn from the HFF dataset of 1 December 2026
(`HFF_dec1_clean.csv`, 50,101 publications). The design is unchanged: the figures are drawn by the paper's own figure
functions (`docs/manuscript_qmd/R/hf_figures_newmap.R`, hsf). Figure 1 (PRISMA) was already up to date and is not here.

| File | Manuscript figure |
|---|---|
| `fig2_topics_function.png` | Figure 2. Topics most characteristic of each financing function |
| `fig3_objectives_function.png` | Figure 3. Health-system objectives measured within each financing function |
| `fig4_glance.png` | Figure 4. Health financing research at a glance (headline numbers and world map) |
| `fig5_functions_system.png` | Figure 5. Financing functions studied, by health-system type of the country studied |

The master copy is in the hsf repo (`projects/hff/figures/manuscript_dec1_clean_20261203_v2/`). The same PNGs are
shown on the site page `docs/manuscript-dec3.html` (`docs/figures/manuscript_dec3/hf_paper/`).

## Data and definitions

- **Dataset.** HFF Dec 1 clean: the v3 new map (51,627) minus the 462 publications with no financing function and
  the 1,064 that the precision pass left Unclear (rule R1). Both exclusions are provisional until L. Sempe rules
  on them. The dataset is record-level, git-ignored and never committed.
- **Definitions** are those of `hf_data_newmap.R` and `hf_numbers_newmap.R` (hsf). The numbers script
  `hf_manuscript_numbers_dec1_clean_20261203.R` recomputes every number in the manuscript. Run on the v3
  dataset, it reproduces the v3 numbers exactly.
- **Figure 5.** Uses single-country publications with a WeSIS health-system type (41,279), from the dataset's
  `health_system` column, as in `manuscript figures Dec 3 system profile`.
- **Topics (Figure 2) were not refitted.** The clusters were fitted on the 52,322 studies kept by the precision
  pass, before duplicates were removed and before the final cleaning. Every count and over-representation ratio
  is computed on the 50,101 publications, and the caption says so. A refit on the final dataset is planned once
  the exclusions are ruled on. See `projects/hff/HFF_DEC1_DATASET.md` (hsf), "Topics and recall after cleaning".

## Rebuild

The two R scripts here are copies. They run from the **hsf** repo root, not from this folder, because they
source `docs/manuscript_qmd/R/hf_figures_newmap.R` and `projects/hee/analysis/R/theme_hee.R` there:

```
Rscript projects/hff/scripts/hf_manuscript_numbers_dec1_clean_20261203.R      # manuscript numbers (CSV)
Rscript projects/hff/scripts/hf_manuscript_figures_dec1_clean_20261203_v2.R   # Figures 2-5 (PNG, 300 dpi)
```

No API calls. ggtext is not used, because it needs `litedown`, which is not installed. Captions are plain
wrapped text. Only PNGs are made, no PDFs.
