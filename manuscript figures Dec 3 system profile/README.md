# Profile of research by health-system type (3 December 2026)

A figure to replace **Table 1** of the HF paper (`tbl-hf-systems` in `docs/manuscript_qmd/hf_paper_newmap.qmd`,
hsf repo). Drawn in the style of `fig_glance_2_profile_by_region` from `manuscript figures Dec 3`
(hff-landscape repo), with the same `theme_hee.R`. There is one column per health-system type and one
band per question. Values are printed next to every bar, so no number from the table is lost.

The master copy is in the hsf repo (`projects/hff/figures/system_profile_20261203/`). An identical copy is
in hff-landscape (`manuscript figures Dec 3 system profile/`). Either copy runs as it is.

## What each band answers

| Band | Rows | Feedback |
|---|---|---|
| Size | share of single-country publications, per 10 million people, median per country | TD-M226, TD-M285 (per country) |
| Share of research ÷ | share of health spending (filled dot), share of population (hollow dot), log scale with a parity line at 1× | JK-M42, JK-M124 |
| Growth | 2021-25 ÷ 2010-14, orange marker = all types | SL-M41, JK-M284 |
| Authors and access | local author, open access, funder recorded, orange marker = all types | (kept from Table 1) |

## Data and definitions

- **Dataset:** HFF Dec 1 clean (`HFF_dec1_clean.csv`, 50,101 publications). It is record-level, git-ignored
  and never committed. This folder holds only aggregates (`system_profile.csv`, `system_profile_kpis.csv`).
- **Definitions** follow `hff_sys_profile()` (`docs/manuscript_qmd/R/hf_numbers_newmap.R`, hsf):
  - shares, growth and the author/access rows use single-country publications with a WeSIS type
    (41,279);
  - countries, per 10M, median per country and the two ratios use publication-country counts over
    countries with a WeSIS type and at least 1 million people (155 countries, 45,412 counts).
- **Differences from the paper's Table 1:**
  - the dataset is Dec 1 clean (50,101), not the v3 new map (51,627);
  - countries and population come from the hff-landscape site reference (`docs/data/countries.json`)
    and its name matching, as in `manuscript figures Dec 3`, not the HEE country universe.

  Numbers will therefore differ slightly from the qmd's Table 1.
- **Reference files** in `reference/`:
  - WeSIS current-system clusters 2022;
  - World Bank current health expenditure per capita, accessed 30 November 2026.

## Rebuild

```
python prep_system_profile.py        # writes system_profile.csv and system_profile_kpis.csv; no API calls
Rscript make_fig_system_profile.R    # writes fig_system_profile.png (300 dpi) and .pdf, 183 mm wide
```

The prep script finds the dataset and `countries.json` in either repo layout.

The R script needs ggplot2, scales, ggtext, patchwork and ragg. ggtext also needs `litedown`. The script
looks for it in `_rlib` here, then in `manuscript figures Dec 3/_rlib`.

## Open points

- The out-of-pocket financed type rests on 158 publications from 8 countries. It is drawn in a lighter
  blue and labelled "few publications".
- The United States runs off the per-10M and median-per-country scales, so its bars end in ▸ and the
  value is printed. If the journal prefers, both rows could use a log scale instead.
- Moving Table 1 to the appendix and putting this figure in the main text makes six main-text figures.
  HF_DISPLAY_ITEMS_20261201.md planned five figures and one table, as in HEE. This needs an author
  decision.
