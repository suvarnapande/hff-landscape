# Notes for AI assistants and new contributors

Read this before changing anything. It records how this repository works and the decisions
that are not obvious from the code. **Run `git pull` first**, then `git log --oneline -15` to
see what changed recently.

## What this is

The HFF (health financing functions) evidence map: a static site in `docs/` (plain HTML/JS,
no build step), published with GitHub Pages from this public repository. Current data: **HFF
dataset of 1 December 2026** (HFF_dec1_clean_v2), 50,101 included studies published 2010–2026; built by
the `*_dec1.py` scripts (run order in `scripts/README.md`). Until 7 December 2026: v2.5.1, 53,411 studies.

| Folder | What it holds | In git? |
|---|---|---|
| `docs/` | the website: `index.html`, `app.js`, `styles.css`, `data/*.json`, `figures/` | yes, and published |
| `scripts/` | the Python scripts that build `docs/data` and `docs/figures`; run order in `scripts/README.md` | yes |
| `scripts/dataset/` | the dataset team's scripts that make HFF v2.5 (run in their repository) | yes |
| `manuscript figures Oct 19/` | R scripts and outputs for the interim manuscript, styled with `theme_hee.R` | yes |
| `manuscript figures Dec 3 all/` | the four Dec 3 figure sets (main, US apart, system profile, HF paper Figures 2-5) on the 1 December dataset; see its README | yes (not `_rlib/`) |
| `docs/figures/manuscript_dec3/` | **website copy** of those figures (soft palette) for `docs/manuscript-dec3.html` | yes, and published |
| `archive/` | superseded scripts, v4 data and figures, mockups; nothing uses them | yes |
| `docs/dex_hff/` | raw inputs (dataset CSVs, IHME and World Bank workbooks) | **no, local only** |

Background and decisions: `README.md`, `DATA_GAPS_v2_5.md` (current version, rebuild steps),
`DATA_GAPS_v2_4.md` (countries, income groups, regions, open data gaps).

## Rules

- **Don't run the full build to make a small change.** The build overwrites text that was
  edited by hand afterwards: the plain-language wording in `docs/data/content.json`, the glance
  page's title and footer, and 70 gallery figures re-rendered with approved copy. To change one
  figure, run its script with `--only fig_name.png` and keep only that file. For a new dataset
  version, follow "How to rebuild" in `DATA_GAPS_v2_5.md` (three-way merge of the edits).
  *Why: found during the v2.5.1 update (13 October 2026); the edits had to be merged back in.*
- **Never commit raw data** (`docs/dex_hff/`) or the IHME Financing Global Health workbooks
  (`F01`–`F12`). *Why: the repository is public, the raw files run to gigabytes, and IHME's
  terms set conditions on redistribution.*
- **After changing `docs/app.js` or any file in `docs/data/`,** bump `BUILD` at the top of
  `app.js` and the matching `?v=` in `index.html`. *Why: otherwise browsers keep showing
  cached copies of the old files.*
- **Hidden figures stay in git.** Hide a figure or section from the site through
  `HIDDEN_SECTIONS` / `HIDDEN_FIGS` in `docs/app.js`; don't delete the image. *Why: the
  project lead's preference, so hidden figures can be brought back.*
- **Substantial script changes go in a new versioned copy** (e.g. `build_x_v2_6.py`), not an
  in-place edit. *Why: earlier versions stay runnable for comparison, as with `_v2_2`, `_v2_4`
  and `_v2_5`.*
- **Run scripts from the repository root** with `PYTHONIOENCODING=utf-8` and plain `python`.
  *Why: paths are set relative to the root, and the figure scripts import `fig_text_fit` from
  `scripts/`.*
- **After `scripts/copy/render_copy_v2_6.py` (or `_v2_5`), restore `docs/data/funder_types_v5.csv`** with
  `git checkout`. *Why: the renderer rewrites it as a side effect (row order only); noticed when
  re-rendering figures.*
- **Rebuild country text files only with `build_texts_v2_5.py`.** It splits large countries into
  parts (`USA.json` points to `USA.1.json`, `USA.2.json`). *Why: with v2.2 the United States
  file reached about 28 MB, and GitHub Pages rejects files over 25 MiB.*

## Conventions

- **Places:** 185 countries and territories (184 with studies). The list was inherited from the
  HEE dashboard plus 31 additions; it is not the World Bank's list. Say "countries and
  territories" in text.
  The overview's **198** (from the manuscript) is the dataset's count: the 184 on the map plus 14
  places named by one or two studies that are not on the map list (Bahamas, Cabo Verde, Seychelles,
  Macao, Guam, Cayman Islands, ...). Checked 4 November 2026.
- **Income groups:** World Bank. Study counts use the group in the publication year; country
  comparisons (maps, profiles) use the current FY2027 group. Author countries (open access,
  co-authorship) also use the publication year (`scripts/wb_income_history.py`). Every figure,
  caption and label says which basis it uses; the renderer keeps only a footnote's first
  sentence, so put the basis there or in the copy's `basis` field.
- **FCAS:** the World Bank list of fragile and conflict-affected situations for the publication
  year; 2026 studies use the latest list available to the dataset.
- **Regions:** the six WHO regions. Taiwan and Hong Kong (Western Pacific) and Kosovo (European)
  are not assigned by WHO and take the region of their UN sub-region. One figure (aid vs.
  evidence) uses approximate IHME GBD super-regions and says so.
- **Wording:** "L&MICs", not "LMICs". Site text is plain language; new filter and figure text
  follows the existing `?` help style in `app.js` (`FILTER_HELP`).
- **Counting:** a study naming several countries, functions, outcomes or funders counts once in
  each, so shares can sum to more than 100%.
- **DALYs are not an HFF focus.** They are leftovers from the HEE dashboard (profile tile, bottom
  chart, landscape bubble chart, Explorer map/scatter options). Don't add DALY wording or
  definitions to captions or notes, and prefer health spending or population as comparisons.
  *Why: the project lead's decision, 23 October 2026.*
- **One chart, one question.** Don't put unrelated measures (e.g. type of analysis, has DOI,
  data source) on one axis; give a separate measure its own chart or a sentence.
- **Country profiles** compare with countries in the same current (FY2027) income group: tiles
  and the bottom chart use the median, studies per year the average per country, and the
  function, design and analysis charts pooled shares. Keep the technical note in
  `index.html` in step if this changes. Everything on the profile shows all studies except
  the study grid, which follows Explorer filters and says so ("Show all" toggle).
- **Checking changes:** there are no automated tests. `node --check docs/app.js` catches syntax
  errors. The data functions exported from `app.js` (`loadData`, `applyFilters`,
  `countryProfile`, `studiesStrip`, ...) run in Node if you set `globalThis.window` and a stub
  `document` before importing, and load the `docs/data/*.json` files with `fs`.

## Recent changes

- 2026-12-07 (later): four "open comments" figures (`manuscript figures Dec 3 all/5 open comments - soft palette/`,
  1 December data) added to the gallery by `scripts/add_open_comment_figures_dec1.py`: growth by setting (Geographic
  coverage), local authorship over time (Research ownership), studies per function over time (Financing functions),
  funders by setting (Research funding; `_v2` from `make_open_comments_soft_v2.R`, panel names no longer cut off).
  BUILD 2026-12-07c.
- 2026-12-07 (later): "Topic clusters" now shows the HF paper's topic sun dials (`fig_topic_sundial_v3.png` =
  `manuscript figures Dec 3 all/4 HF paper Figures 2-5/soft_palette/fig2_income_panels_ab_landscape_soft_v3.png`, from
  HFF_dec1_clean_v2) in place of the hidden topic maps; added by `scripts/add_topic_sundial_dec1.py` (run after
  `merge_content_dec1.py`). Section method note: 68 topic groups. Review gallery: `build_gallery_page_dec1_v2.py`.
  Checked: every figure the site shows was rebuilt from the 1 December dataset; only hidden figures keep v2.5.1 images.
- 2026-12-07: **the site moved to the HFF dataset of 1 December 2026** (50,101 studies). `scripts/make_dec1_site_csv.py`
  maps HFF_dec1_clean_v2 to the site layout (`docs/dex_hff/dec1_v2/hff_dec1_v2_site.csv`, local only): functions = v55
  (`func_list`; adds Cash transfers and vouchers, drops Overall; the 155 benefit incidence analyses have none), outcomes =
  the 11 v55 objectives plus "Means only" (replaces "Other"). `*_dec1.py` copies of the build scripts write the staging
  folders `docs/data_dec1/` and `docs/figures_dec1/` (local, not committed), which were copied into `docs/data/` and
  `docs/figures/`. Approved copy: `scripts/copy/figure_copy_dec1.json` (`render_copy_dec1.py dec1 rendered_dec1`);
  content.json hand edits carried over by `scripts/merge_content_dec1.py`. Studies without a DOI keep their v2.5.1 link
  where record_id and title match (5,334). Not rebuilt and hidden in `app.js`: topic maps (no coordinates for the new
  topic model), research-field sunburst/treemap (fields for only ~14k studies), second-opinion figure (no flag); the
  IHME sections stay hidden with their v2.5.1 images. The Methods page names the 11 objectives but still has only the
  v2.5.1 outcome-domain definitions: **v55 objective and cash-transfer definitions still to be added.**
  `docs/data/text/026.json` is a leftover v2.5.1 chunk no longer listed in `text/index.json`.
- 2026-12-07: `2 US apart - reviewer comments/`: Figure 2 as two stacked panels (a = income groups within each
  function, as before; b = functions within each income group, with all-HIC and all-L&MIC rows), from
  HFF_dec1_clean_v2 (`income_group_pubyear_clean`): `prep_fig2_panels_v2.py` + `make_fig2_panels_soft_v2.R` ->
  `soft_palette/fig2_functions_by_income_panels_{studies,mentions}_v2.png/.pdf`. `studies` = share of the group's
  studies (bars pass 100%; matches the manuscript text), `mentions` = re-based to 100%. Panel a data is identical to
  `fig2_functions_by_income_stacked.csv`.
- 2026-12-04: HF paper Figure 2 drafted as a sun dial (circular bar chart, log scale) after a reviewer comment:
  `4 HF paper Figures 2-5/hf_fig2_sundial_soft_a4.R` -> `soft_palette/fig2_topics_function_sundial_soft_a4.png/.pdf`.
  Short topic and function names come from `fig2_sundial_short_labels.csv` (edit there; the script checks every
  topic has one). The script turns the dial so labels fit 160 mm and warns if they don't. The bar version is unchanged.
  Now writes `_v2` (caption spells out names marked in the CSV's `footnote` column, and abbreviations).
  Companion `hf_topics_income_sundial_soft_a4.R` -> `topics_income_sundial_soft_a4.png/.pdf`: eight largest topics
  for the US, other high income and L&MICs, read from `hsf/projects/hee/manuscriptresponses/hf_oct_draft_numbers_dec1_20261204.csv`
  (the hsf repository must sit next to hff-landscape).
  Trial `hf_fig2_sundial_income_split_soft_a4.R` -> `fig2_topics_function_sundial_income_split_soft_a4.png/.pdf`: Figure 2's
  dial with each spoke split US / other high income / L&MICs (single-country studies, income group in the publication
  year, as hsf `projects/hff/scripts/hf_oct_draft_numbers_dec1_clean_20261204.R`), from
  `hsf/projects/hff/data/HFF_dec1_clean_v2_20261204.csv`; Figure 2's 43 bars are identical on that dataset.
  Variant `hf_fig2_sundial_income_split_grey_soft_a4.R` -> `fig2_topics_function_sundial_income_split_grey_soft_a4.png/.pdf`
  (160 x 248 mm): the split is over all of a spoke's publications, with grey tips for several countries (1,424 in the
  map) and no country or income group (7,242), so the coloured length is the single-country share.
  Panels `hf_fig2_income_panels_ab_soft.R` -> `fig2_income_panels_ab_{stacked,landscape,onepage}_soft.png/.pdf`: a = the
  grey-tip dial, b = the income-group dial, one shared caption. It runs both dial scripts unchanged (their ggsave is
  switched off) and reuses their plots. stacked 160 x 436 mm at 7.5 pt; landscape 222 x 160 mm at 5.2 pt; onepage
  91 x 247 mm at 4.2 pt. The reduced ones multiply every absolute size by one factor and are drawn at print size
  (vector PDFs). grid groups (grid.define/grid.use) clip to the page, so they cannot shrink a drawing larger than it.
  v2 of both (`hf_topics_income_sundial_soft_a4_v2.R`, `hf_fig2_income_panels_ab_soft_v2.R` -> `..._v2.png/.pdf`):
  the caption's "A study belongs to one topic" is now "one topic at most; 26% of single-country studies fit no topic,
  so a group's shares add up to less than 100%". The 26% (10,733 of 41,435) is computed from HFF_dec1_clean_v2, and
  the script checks that all 24 shares use all of a group's studies, with or without a topic, as the denominator.
  Stacked v2 is 160 x 442 mm; landscape v2 is 219 x 160 mm at 5.1 pt.
  v3 of both (`..._v3.R` -> `..._v3.png/.pdf`): panel b takes panel a's income colours (US hee_seq[12], other high
  income hee_cat blue, L&MIC orange). v2's blue/violet/orange, with navy-filled drug coverage and HTA spokes, read as US
  spokes next to panel a. Drug coverage and HTA now keeps its group's colour and ends in a navy dot. The gap before
  each group name widened from 0.9 to 1.6 slots.

- 2026-12-04: the four Dec 3 folders were moved, unchanged, into `manuscript figures Dec 3 all/` (`1 main figures -
  Oct 19 set redrawn`, `2 US apart - reviewer comments`, `3 system profile - replacing LS shared HF viz` (renamed the same day from `3 system profile - replaces HF paper Table 1`), `4 HF paper
  Figures 2-5`). Older notes below use the old folder names. The scripts still assume the old layout, with each
  folder directly under the root; the README says which paths to update before rebuilding. The website copy
  `docs/figures/manuscript_dec3/` now holds the soft-palette versions of every figure. HF paper Figures 2, 3 and
  5 were redrawn here (`4 HF paper Figures 2-5/hf_fig2_3_5_soft.R`).
- 2026-12-03: Dec 3 manuscript figures redrawn in the hee-landscape **soft palette** (income: low #D98F7A,
  lower middle #D6B264, upper middle #62A89B, high #6D91BE; paper #FAF9F7; navy titles #10243e), taken from
  hee-landscape `scripts/figure_style.py` and `docs/app.js`. New `theme_hee_soft.R` (same object names as
  `theme_hee.R`) and `*_soft.R` script copies in the three Dec 3 folders write to `soft_palette/`; the
  originals and their figures are unchanged.

- 2026-12-03: `docs/manuscript-dec3.html`: a standalone public page (not linked from the site's tabs; does
  not load `app.js`) showing the Dec 3, Dec 3 US apart and Dec 3 system profile manuscript figures, labelled
  with the 1 December dataset. Figures are copies in `docs/figures/manuscript_dec3/`; if a figure is redrawn,
  copy it there again.
- 2026-12-03: `manuscript figures Dec 3/`: the Oct 19 manuscript figures redrawn from the HFF dataset of
  1 December 2026 (`docs/dex_hff/3DecCleandatasetHFF/HFF_dec1_clean.csv`, 50,101 studies; local only).
  Functions = v55 (`func_list`; the 155 benefit incidence analyses have none and are left out of function
  shares), outcomes = `objectives_v55`. Figures 3-6 now have code; figure 8 needs the IHME F04 workbook.
  The site (`docs/`) still uses v2.5.1.
- 2026-11-04: overview says "countries and territories" (tile and map card); the tile notes that
  184 of the 198 are on the map.
- 2026-10-23: Explorer CSV download shows a progress bar (files and MB loaded); the
  Explorer "type of analysis" tile shows percentages only (no bar); study lists in country
  profiles link each study's DOI or URL (from `docs/data/study_meta.json`).
- 2026-10-23: country profiles: the "How studies are done and reported" chart (quantitative,
  has DOI, administrative data on one axis) is replaced by a type-of-analysis chart; the DOI
  share is a sentence under it. `signal_metrics` in `content.json` is no longer used.
- 2026-10-23: country profiles: long function and design labels wrap (hover keeps the full
  name); the technical note says which comparison (median, average, pooled shares) each
  part of the page uses.
- 2026-10-23: country profiles: DALY definition and DALY wording removed from the caption and
  technical note (DALYs are not an HFF focus; the tile and bottom chart still use them). The
  study grid says when Explorer filters narrow it, with a "Show all" toggle; study design
  labels back to one line (too many rows to wrap).
- 2026-10-22: income basis made consistent (`build_figures_v2_6.py`, `build_fcas_outcomes_v2_6.py`,
  `build_open_access_v2_6.py`, `copy/render_copy_v2_6.py`): eight figures that counted studies by
  current income now use the publication year; footnotes, Explorer labels, the CSV column and the
  glance L&MICs share (35% -> 37%) state or use the right basis. Manuscript figures: `_v2` copies.
- 2026-10-22: Explorer CSV download takes titles and abstracts (new last column) for every
  study from `docs/data/text/` (`scripts/build_study_text.py`); rerun it when the master or
  `studies.json` changes.
- 2026-10-21: manuscript figures for funder types, open access by income, and section 3.2.1
  size and growth (`manuscript figures Oct 19/`).
- 2026-10-20: scripts moved from `docs/dex_hff/` to `scripts/`, old versions to `archive/`;
  superseded raw datasets zipped locally (`archive/raw_old.zip`, not in git).
- 2026-10-20: Explorer gained **Funder** and **Publication language** filters
  (`docs/data/study_filters.json`, from `scripts/build_study_filters_v2_5.py`). About 18% of
  studies name a funder; publication language is not recorded for about a third.

For anything newer, see `git log`. Add a line here when you make a change others should know about.
