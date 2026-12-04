# Manuscript figures, 3 December 2026: all sets

On 4 December 2026, four folders that used to sit at the top of the repository were moved here.
Their contents were not changed: each folder has the same files and total size as before the move.
Every set is drawn from the HFF dataset of 1 December 2026
(`docs/dex_hff/3DecCleandatasetHFF/HFF_dec1_clean.csv`, 50,101 publications). The dataset is local only:
never commit it.

| Subfolder | Was | What it is | Figures | Where it is made |
|---|---|---|---|---|
| `1 main figures - Oct 19 set redrawn` | `manuscript figures Dec 3` | The figures of `manuscript figures Oct 19`, redrawn on the 1 December data | Fig 1-7 (map; functions by income and by WHO region; topics by function; objectives; author location), plus open access, funder types, size and growth, the glance figures and the "(un)equal weight" figures | Here |
| `2 US apart - reviewer comments` | `manuscript figures Dec 3 US apart` | Versions of five figures from set 1, drawn in answer to reviewer comments: the United States apart from other high-income countries and from the rest of the Americas | fig2 (now stacked bars), fig3, fig7, open access, profile by WHO region | The master is in hsf; this is an identical copy |
| `3 system profile - replacing LS shared HF viz` | `manuscript figures Dec 3 system profile` | Research by health-system type (US, NHS, ESHI, SHI, OOP, DON), to replace the HF visual that LS shared. The folder's own README describes it as replacing Table 1 of the HF paper | `fig_system_profile`; `soft_palette/fig_system_profile_functions` adds HF paper Figure 5B as panel B | The master is in hsf; this is an identical copy |
| `4 HF paper Figures 2-5` | `manuscript figures Dec 3 HF paper` | Figures 2-5 of the revised HF paper, drawn with that paper's own figure code | Fig 2 topics, Fig 3 objectives, Fig 4 glance and map, Fig 5 functions by system | Runs only from hsf; here are copies of the scripts and PNGs, plus two soft-palette scripts that run here |

Each subfolder keeps its own README with its data, definitions and rebuild steps.

**Soft palette.** In every set, `soft_palette/` holds the redraws in the hee-landscape soft palette
(`theme_hee_soft.R`). The original figures sit next to them, unchanged. Set 4's soft versions are drawn here, not
in hsf: `hf_fig4_glance_soft.R` draws Figure 4, and `hf_fig2_3_5_soft.R` draws Figures 2, 3 and 5. They
recompute each figure from the dataset with the HF paper script's definitions and stop if any checked value
differs from the original figure. `hf_fig2_3_5_soft.R` is written for this folder layout; `hf_fig4_glance_soft.R`
still uses the old paths. `hf_fig2_soft_a4.R` draws Figure 2 for an A4 report page
(`soft_palette/fig2_topics_function_soft_a4`): 160 × 240 mm, two columns, text at 7.5 pt or larger.

## The website copy: not in this folder

**`docs/figures/manuscript_dec3/`** holds the copies used to update the website. It stays in `docs/` because
the public page `docs/manuscript-dec3.html` links to it by path. Its subfolders follow the sets above: `dec3/`
(set 1), `us_apart/` (set 2), `system_profile/` (set 3) and `hf_paper/` (set 4). On 4 December 2026 they were
replaced with the soft-palette versions (see `docs/figures/manuscript_dec3/README.md`). If a figure is redrawn,
copy it there again, under the same file name.

## Where the sets overlap

The sets ask some of the same questions under different rules. If both manuscripts use a pair, use the same
rules in each, or say in the captions how they differ.

| Question | Set 1 | Set 4 (HF paper) | Difference |
|---|---|---|---|
| Topics by function | Fig 4 | Fig 2 | Minimum topic size: 50 in set 1, 30 in set 4. Set 1 shows only ratios above 1; set 4 shows one at 0.9× (Drug coverage and HTA under Capital investment: other inputs). Ratios are against publications with a topic and a function in set 1, and against all 37,200 with a topic in set 4, so they differ slightly (for example 3.4× vs 3.5×). In set 4, the topic named "Reviews of financing and universal health coverage" has the keywords refugees / coverage / insurance, so its name should be checked |
| At a glance | `fig_glance_1` | Fig 4 | Countries: 185 (the site's country list) vs 196 (every place named). Open access: 65% (base: studies with a DOI) vs 56% (base: all studies with a known status) |
| Functions by health-system type | (set 3, panel B of the combined figure) | Fig 5 | Same base: 41,279 single-country publications with a WeSIS type. Values agree |
| Functions by income | Fig 2: United States inside high income | (set 2 fig2: United States apart) | The HF paper's appendix version still puts the United States inside high income |
| Country matching | Site country list | countrycode (hsf) | Small differences, for example 16,563 vs 16,562 publications on the United States |

## Scripts after the move

The scripts were not edited, so they still assume the old layout, with each folder directly under the
repository root. Run from here, they will not find the dataset, `docs/data/countries.json`,
`manuscript figures Dec 3/_rlib` or `theme_hee_soft.R`:

- `prep_data_dec3.py`, `prep_glance_counts_dec3.py`, `prep_system_profile.py` and `prep_us_apart.py`
  take the repository root as `HERE.parent`; it is now `HERE.parents[1]`.
- The R scripts read `../docs/...` and `../manuscript figures Dec 3/...`. They now need `../../docs/...` and
  `../1 main figures - Oct 19 set redrawn/...`. The `_rlib` folder (git-ignored) is in set 1.

To rebuild a figure, update those paths in a versioned copy of the script. The figures already made are not
affected.
