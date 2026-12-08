# How "Local author" is calculated in the system profile figure

Figure: *Profile of health financing research by health-system type of the country studied*
(`fig_system_profile_v2.png`, and `fig_system_profile_functions_v2.png` in the hff-landscape repo).
Dataset: HFF Dec 1 clean (`HFF_dec1_clean.csv`, 50,101 publications).

## The question asked of each publication

**Does at least one author work at an institution in the country the study is about?**

Example: a study of health insurance in Kenya.

| Where the authors work | Result |
|---|---|
| A university in Kenya and one in the UK | **Yes**, local author (one Kenya-based author is enough) |
| Only the UK and the US | **No** local author |
| Not known (no affiliation data) | **Left out**: counted as neither yes nor no |

## Where the information comes from

- **Country studied**: read from the title and abstract. Only publications about exactly one country are used.
- **Where the authors work**: the country of each author's institution, from OpenAlex (a bibliographic database).

## Two numbers: 79% and 98% (United States)

They answer different questions about the same 16,213 US publications.

- **79% says how many publications could be checked.** 12,822 of the 16,213 have information on where the
  authors work. The other 3,391 (21%) have none and are left out.
- **98% is the result among those that could be checked.** About 12,550 of the 12,822 have at least one
  US-based author; about 270 have none.

| | Publications |
|---|---:|
| US single-country publications | 16,213 |
| No affiliation data (left out) | 3,391 |
| **With affiliation data (79%)** | **12,822** |
| of which at least one US-based author (98%) | ~12,550 |
| of which no US-based author | ~270 |

The bar in the figure shows the 98%. The 79% is stated in the caption so the reader knows how much of the
data the bar rests on.

## All six health-system types

| Type | Publications | With affiliation data | Share with data | Local author (bar in figure) |
|---|---:|---:|---:|---:|
| US: Private health system (United States) | 16,213 | 12,822 | 79% | 98% |
| NHS: National health service or insurance | 13,495 | 9,218 | 68% | 89% |
| ESHI: Etatist social health insurance | 8,775 | 5,917 | 67% | 92% |
| SHI: Social health insurance | 1,639 | 887 | 54% | 89% |
| OOP: Out-of-pocket financed | 158 | 109 | 69% | 62% |
| DON: Donor financed | 999 | 814 | 81% | 72% |
| All types together (orange marker) | 41,279 | 29,767 | 72% | 93% |

## Points to keep in mind when reading the figure

1. **The bar is low.** One local co-author among many foreign ones still counts as local. This is why most
   values are around 90% or higher. A stricter test (first or last author local) would give lower values and
   probably wider gaps between types.
2. **It is about the institution, not the person.** A Kenyan researcher working in London does not count as
   local for a Kenya study; a foreign researcher at a Kenyan university does.
3. **Missing data differ by type** (54% to 81% with data). If the publications without affiliation data are
   more or less likely to have local authors, the comparison between types is affected.
4. **Out-of-pocket financed rests on few publications**: 109 with affiliation data.

## Where it is computed

- Flag: `docs/manuscript_qmd/R/hf_data_newmap.R` (lines 94-102). `local` is TRUE if any affiliation country
  equals the single country studied, FALSE if none does, missing if there are no affiliation countries.
  Carried unchanged into `local_author` in the v3 share, `HFF_dec1.csv` and `HFF_dec1_clean.csv`.
- Shares by type: `prep_system_profile.py` (lines 126-137), written to `system_profile.csv`
  (`local_author`, `aff_known`, `n`).
- Caption: `make_fig_system_profile_v2.R` (hsf) and `make_fig_system_profile_functions_soft_v2.R`
  (hff-landscape).
