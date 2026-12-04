# Manuscript figures (3 December 2026)

The figures of `manuscript figures Oct 19/`, redrawn from the **HFF dataset of 1 December 2026**
(`docs/dex_hff/3DecCleandatasetHFF/HFF_dec1_clean.csv`, 50,101 studies, 2010-2026), in the same
`theme_hee.R` print style (copied here unchanged). The dataset is internal and git-ignored: never commit it.

Nothing in the Oct 19 folder or the website's data (`docs/data/`) was changed. Unlike Oct 19, these
figures do not read the website's processed JSON (built from v2.5.1); they are computed from the new
dataset directly. Only the site's country reference (`docs/data/countries.json`: population, WHO
region, current income group) and its country-name matching are reused, so place counts compare.

## Coding decisions (3 December 2026)

- **Financing functions: v55** (`func_list`, the same coding as `functions_v55` in words). Nine
  functions: v55 has no "financing system as a whole" and adds "cash transfers and vouchers".
- **155 benefit incidence analyses** have no v55 function (`no_function_v55 = benefit_incidence`).
  They count in totals, maps and trends and are left out of every function share (49,946 studies with
  a function); captions say so.
- **Outcomes: objectives v55** (`objectives_v55_labels`): 11 health-system objectives, or "means
  only" (the study measures none of them). Base: the 50,051 studies with objectives coded.
- **Income group in the publication year:** the dataset's `income_group_pubyear` for single-country
  studies (it agrees with the World Bank history for all 36,074 that have a history value); the World
  Bank history (`scripts/wb_income_history.py`, fiscal year Y+1) for countries in multi-country studies;
  else the current group.

## Figures

| Figure | File | Notes |
|---|---|---|
| 1. Studies per 10 million people, by country | `fig1_studies_per_10m_map` | As Oct 19 |
| 2. Functions by income group | `fig2_functions_by_income` | Base: single-country studies with a function |
| 3. Functions by WHO region | `fig3_functions_by_who_region` | **New code** (Oct 19 had only a screenshot) |
| 4. Topics most characteristic of each function | `fig4_topics_by_function` | **New code.** Topics now have readable names in the dataset (68 clusters). Only topics with a ratio above 1 are shown, so smaller functions show fewer than 5 |
| 5. Objectives examined | `fig5_objectives_examined` | **Redesigned** for objectives v55: A at least one objective vs means only; B each objective. Oct 19's "outcomes outside the framework" layer does not exist in v55 |
| 6. Objectives within each function | `fig6_objectives_by_function` | **Redesigned** as figure 5, per function |
| 7. Author location by income group | `fig7_author_location_by_income` | As Oct 19 (author affiliation countries) |
| 8. Aid vs research by region | not drawn | Needs the IHME F04 workbook (`F04_DAH_by_GBD_super-region_forecast_2015-2030.xlsx`), not on hand |
| Open access by income group | `fig_open_access_by_income` | Base: studies with a DOI and a known status |
| Funder types | `fig_funder_types` | Funder rules of `scripts/build_funder_types_v2_5.py`, unchanged |
| Section 3.2.1 size and growth | `fig_section321_size_and_growth` | |
| The evidence at a glance | `fig_glance_1_evidence_at_a_glance` | Headline numbers now computed from the data (Oct 19's were typed from the manuscript) |
| Profile by WHO region | `fig_glance_2_profile_by_region` | Financial protection = objectives v55 |
| (Un)equal weight, map and full figure | `fig_unequal_weight_leading_function_map`, `fig_unequal_weight_full` | Panel C = objectives v55 |

Each figure is a 300 dpi PNG and a vector PDF, 183 mm wide.

## Headline numbers (from `kpis.csv`)

50,101 studies; 94% empirical (2,816 reviews of studies); 57% published 2019 or later; 185 countries
and territories with at least one study, 45,649 study-country pairs; 83% of studies examine a single
country; 39% of studies with a function address benefits decisions; 53% measure at least one
health-system objective, 5% financial protection; 65% of studies with a DOI are open access (74% on
low- and middle-income countries, 61% on high-income); 20% report a funder, 55% of them a national
government.

## Rebuild

From the repository root, then this folder:

```
python "manuscript figures Dec 3/prep_data_dec3.py"    # writes the CSVs and prep_checks.txt
cd "manuscript figures Dec 3"
Rscript make_figures_dec3.R                            # all figures; or e.g. Rscript make_figures_dec3.R fig3 fig6
```

R packages: ggplot2, scales, ggtext, sf, rnaturalearth, rnaturalearthdata, ragg, patchwork. `ggtext`
also needs `litedown`, which is installed in the git-ignored `./_rlib` here (the scripts look there first).

`prep_checks.txt` records the cross-checks against the dataset's own country fields: single-country
studies 41,428 (site matching) vs 41,439 (`n_countries`), same country for 41,426; WHO region agrees for
41,422. Place names not matched (left out of country views, counted everywhere else) are mostly regions
("Multiple", "Global", "Europe", ...); about 20 mentions are small places not on the site's country list
(e.g. Cape Verde, Seychelles, Tuvalu) or other spellings ("the Philippines", "England and Wales"), as on
the website.
