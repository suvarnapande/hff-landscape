# Manuscript figures (1 December 2026)

Python code that reproduces the five figures in `HF_manuscript_DEC-1-2026.docx`. The manuscript used
a newer dataset than the one on hand (51,627 publications; objectives classification v55; a "Cash
transfers and vouchers" category; WeSIS health-system types), so this code has so far only been
**tested on a 5% sample of HFF v2.5.1**. Expect the figures to match the manuscript once the new
dataset and a config for it are in place.

| Manuscript figure | Output | Input |
|---|---|---|
| 1 Study selection (flow diagram) | `fig1_study_selection` | `flow_counts.json` (screening counts typed from the pipeline report; the script checks they add up) |
| 2 Topics most characteristic of each financing function | `fig2_topics_by_function` | dataset: functions, topic clusters |
| 3 Health-system objectives measured within each function | `fig3_objectives_by_function` | dataset: functions, objectives |
| 4 Health financing research at a glance (tiles + map) | `fig4_at_a_glance` | dataset: year, countries, open access |
| 5 Financing functions by health-system type of the country studied | `fig5_functions_by_system` | dataset: functions, countries + a country -> WeSIS type CSV |

Table 1 is not built here.

## How it works

Two steps, so the drawing never touches the large dataset:

1. `calc_figure_tables.py` reads the dataset and writes small tables (CSV/JSON) of the numbers each
   figure shows.
2. `draw_figures.py` draws the figures from those tables (PNG at 300 dpi and PDF). The map uses
   plotly + kaleido; everything else is matplotlib, in the manuscript's style (`ms_common.py`).

Column names, value labels and category orders live in a config file, not in the code.
`config_v2_5_test.json` maps the current v2.5.1 columns. **For the new dataset, copy it (e.g.
`config_v2_6.json`) and change the column names and value maps;** the code should not need changes.

## Definitions (as in the manuscript's figure notes)

- **Counting:** a publication examining several functions, objectives or countries counts once in each.
- **Fig 2, "times more common":** (share of the function's publications in the topic) / (share of all
  publications in the topic). For each function, the 5 highest among topics with at least 30 of the
  function's publications (`topics.min_n`, `topics.top_k`). Noise cluster excluded.
- **Fig 3:** share of the publications examining each function that measure each objective.
  "Means only" = the publication measures none of the listed objectives.
- **Fig 4:** countries studied = distinct countries matched to `docs/data/countries.json` (same matching
  as `scripts/build_data_v2_5.py`); US share = among publications naming at least one country; open
  access = share of publications with a known status.
- **Fig 5:** publications naming exactly one country that has a health-system type. Bars (A) count each
  function a publication examines; shares (B) = publications of that type examining the function.

## Run it (from the repository root)

Test on a 5% sample (what was done so far; outputs go to the git-ignored `test_sample_output/` and
carry a red "SAMPLE TEST" stamp):

```
M="manuscript figures Dec 1"
PYTHONIOENCODING=utf-8 python "$M/calc_figure_tables.py" --config "$M/config_v2_5_test.json" \
    --sample-frac 0.05 --min-topic-n 3 --dummy-health-system --out "$M/test_sample_output/tables"
PYTHONIOENCODING=utf-8 python "$M/draw_figures.py" --config "$M/config_v2_5_test.json" \
    --tables "$M/test_sample_output/tables" --out "$M/test_sample_output/figures"
```

`--min-topic-n 3` scales the topic threshold down for the small sample. `--dummy-health-system`
assigns health-system types arbitrarily, only to exercise the code: **never use it for real figures.**

With the new dataset (full run, no sample):

```
PYTHONIOENCODING=utf-8 python "$M/calc_figure_tables.py" --config "$M/config_v2_6.json" \
    --health-system-map path/to/wesis_types.csv --out "$M/tables"
PYTHONIOENCODING=utf-8 python "$M/draw_figures.py" --config "$M/config_v2_6.json" \
    --tables "$M/tables" --out "$M/figures"
```

Add `--only fig2 fig4` to draw some figures only.

## Still needed from the dataset team

- The new dataset (51,627 publications) and its column names, for the config.
- Objectives v55 and the "Cash transfers and vouchers" flag (config `objectives`, `functions.extra_categories`).
- Readable topic names (optional CSV `topic, label`; config `topics.labels_csv`). v2.5.1 topics are keyword lists.
- Country -> WeSIS health-system type CSV (`iso3, health_system_type`, types spelled as in config `health_system.order`).
- Updated `flow_counts.json` if the screening counts change.
