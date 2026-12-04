# Dec 3 figures with the United States apart (3 December 2026)

Five figures from `manuscript figures Dec 3` (hff-landscape repo), redrawn to answer two sets of reviewer
comments (`docs/manuscript_qmd/R/hf_feedback_firstread_20261201.csv`, hsf repo):

| Comment | What it asks | Where it is answered |
|---|---|---|
| JK-M154, M163, M165, A144, A145; SW-M155; SL-M150 | United States apart from other high-income countries | fig2, fig7, open access |
| JK-M170, M172; SL-M150 | United States apart from the rest of the Americas in any regional display | fig3, profile by WHO region |
| TD-M167, TD-M168 | Functions as a stacked bar, totals on the axis and bar labels, segmented by income group | fig2 |

The `manuscript figures Dec 3` folder is not changed; these are versioned copies of its relevant parts.
The master copy is in the hsf repo (`projects/hff/figures/dec3_us_apart_20261203/`). An identical copy is in
hff-landscape (`manuscript figures Dec 3 US apart/`).

## Figures

| File | Change from Dec 3 |
|---|---|
| `fig2_functions_by_income_stacked` | Was two side-by-side shares (LMIC, HIC). Now one bar per function, length = single-country studies, stacked United States / other high income / upper middle / lower middle / low income, total and LMIC share at the end of each bar, sorted by total |
| `fig3_functions_by_who_region` | Seven columns: the United States and "Americas without the United States" replace the Americas |
| `fig7_author_location_by_income` | Five rows: United States, other high income, then the three LMIC groups; n per row |
| `fig_open_access_by_income` | Rows for studies on other high-income countries and on the United States only; "Both" becomes "Several groups" and includes the United States with any other country |
| `fig_glance_2_profile_by_region` | Seven columns as fig3; the headline strip now says the United States is 82% of the Americas' single-country studies |

## What changes in the reading

- The United States is 60% of high-income single-country studies and 82% of the Americas'.
- Without it, the rest of the Americas looks like Europe (benefits decisions 49%), not like the US (pooling 40%,
  benefits decisions 39%).
- Open access: 57% for studies on the United States, against 67% for other high-income countries and 74% for
  LMICs. The Dec 3 figure's 61% for high income was mostly the US.
- Authors: 88% of US studies have only US-based authors, against 70% for other high-income countries.

## Data and definitions

Same as `manuscript figures Dec 3`: HFF Dec 1 clean (`HFF_dec1_clean.csv`, 50,101 studies; git-ignored, never
committed; only aggregates are written here), functions and objectives v55, the site's country reference and
name matching, and income group in the publication year. The United States is high income in every year.

## Rebuild

```
python prep_us_apart.py          # writes the CSVs; no API calls
Rscript make_figures_us_apart.R  # writes the five figures, PNG (300 dpi) and PDF, 183 mm wide
```

The prep script needs the hff-landscape repo (`scripts/wb_income_history.py`, `scripts/build_figures_v2_5.py`,
`docs/data/countries.json`) and finds it in either repo layout. The R script needs ggplot2, scales, ggtext,
patchwork and ragg; `litedown` (for ggtext) is taken from `manuscript figures Dec 3/_rlib`.

## Open points

- In the profile by WHO region, the United States trend line is 100% throughout (one country, studied every year).
  It is kept so the columns match, and the caption says so.
- The other Dec 3 regional displays (`fig_unequal_weight_full`, panels B to D) still use six WHO regions.
- The manuscript's appendix figure of functions by income group (`fig_hff_functions_income()` in
  `docs/manuscript_qmd/R/hf_figures_newmap.R`, hsf) is still side by side with the US inside high income.
