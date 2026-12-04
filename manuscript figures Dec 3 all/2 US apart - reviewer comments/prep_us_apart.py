"""Tables for the Dec 3 figures redrawn with the United States apart (3 December 2026).

Answers two sets of reviewer comments (hf_feedback_firstread_20261201.csv, hsf repo):
  - United States apart from other high-income countries (JK-M154, M163, M165, A144, A145; SW-M155)
    and from the rest of the Americas in any regional display (JK-M170, M172; SL-M150).
  - Functions as a stacked bar with totals, segmented by income group (TD-M167, TD-M168).

A versioned copy of the relevant parts of "manuscript figures Dec 3/prep_data_dec3.py" (hff-landscape repo),
with the same data, coding decisions and country matching. That folder is not changed. Only these
figures are rebuilt: fig2 (functions by income, now stacked counts), fig3 (functions by WHO region),
fig7 (author location by income), open access by income, and the profile by WHO region.

Grouping:
  - income: "United States" (always high income) | "Other high income" | upper middle | lower middle | low.
  - region: "United States" | "Americas without the United States" | the other five WHO regions.

Dataset: HFF_dec1_clean.csv (50,101 studies; git-ignored, never committed). Only aggregates are written.
Needs the hff-landscape repo (scripts/wb_income_history.py, scripts/build_figures_v2_5.py, docs/data/countries.json).
No API calls. Run from this folder:  python prep_us_apart.py
"""
import ast
import csv
import json
import re
import sys
from collections import Counter
from pathlib import Path

import pandas as pd

HERE = Path(__file__).resolve().parent


def first(*cands):
    for c in cands:
        if c.exists():
            return c
    raise SystemExit("not found; tried:\n  " + "\n  ".join(map(str, cands)))


# hff-landscape: <repo>/<this folder>; hsf: <repo>/projects/hff/figures/<this folder>
HSF = HERE.parents[3] if len(HERE.parents) > 3 else HERE
LAND = first(HERE.parent / "scripts" / "wb_income_history.py",
             HSF.parent / "hff-landscape" / "hff-landscape" / "scripts" / "wb_income_history.py").parents[1]
SRC = first(LAND / "docs" / "dex_hff" / "3DecCleandatasetHFF" / "HFF_dec1_clean.csv",
            HSF / "projects" / "hff" / "data" / "HFF_dec1_clean.csv")
sys.path.insert(0, str(LAND / "scripts"))
from wb_income_history import pub_year_group  # noqa: E402

d = pd.read_csv(SRC, dtype=str, low_memory=False, keep_default_na=False, na_values=[""])
N = len(d)
assert d["record_id"].is_unique
d["year"] = d["year"].astype(int)
YEARS = d["year"].tolist()


def out(name, header, rows):
    with open(HERE / name, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(header)
        w.writerows(rows)


def split(v, sep=";"):
    return [t.strip() for t in v.split(sep) if t.strip()] if isinstance(v, str) else []


# ---- functions and objectives (v55), as prep_data_dec3.py -----------------------------
V55 = {"F1": "Revenue Raising", "F2": "Pooling", "F3": "Purchasing", "F4": "Benefits decisions",
       "F5": "Public financial management", "F6": "Capital investment: infrastructure",
       "F7": "Capital investment: other health system inputs",
       "F8": "Recurrent financing for the procurement and distribution of supply chain inputs",
       "CTV": "Cash transfers and vouchers"}
s_fns = []
for codes, names in zip(d["functions_v55"], d["func_list"]):
    a = {V55[c] for c in split(codes)}
    assert a == set(split(names)), (codes, names)
    s_fns.append(a)
FN_TAGGED = [i for i in range(N) if s_fns[i]]
FN_ORDER = [n for n, _ in Counter(f for s in s_fns for f in s).most_common()]
MEANS, FP = "Means only", "Financial protection"
s_obj = [set(split(v)) for v in d["objectives_v55_labels"]]
OBJ_BASE = [i for i in range(N) if s_obj[i]]

# ---- geography: same matching as prep_data_dec3.py -------------------------------------
countries = json.loads((LAND / "docs" / "data" / "countries.json").read_text(encoding="utf-8"))
ALIASES = {
    "united states": "United States of America", "usa": "United States of America",
    "u.s.": "United States of America", "u.s.a.": "United States of America",
    "uk": "United Kingdom", "great britain": "United Kingdom", "england": "United Kingdom",
    "scotland": "United Kingdom", "wales": "United Kingdom", "northern ireland": "United Kingdom",
    "czech republic": "Czechia", "cote d'ivoire": "Ivory Coast", "côte d'ivoire": "Ivory Coast",
    "dr congo": "Democratic Republic of the Congo", "democratic republic of congo": "Democratic Republic of the Congo",
    "congo, dem. rep.": "Democratic Republic of the Congo", "congo-kinshasa": "Democratic Republic of the Congo",
    "republic of congo": "Republic of the Congo", "congo-brazzaville": "Republic of the Congo",
    "congo, rep.": "Republic of the Congo",
    "tanzania": "United Republic of Tanzania", "united republic of tanzania": "United Republic of Tanzania",
    "eswatini": "eSwatini", "swaziland": "eSwatini", "macedonia": "North Macedonia", "fyrom": "North Macedonia",
    "serbia": "Republic of Serbia", "timor-leste": "East Timor", "myanmar (burma)": "Myanmar", "burma": "Myanmar",
    "hong kong": "Hong Kong S.A.R.", "hong kong sar": "Hong Kong S.A.R.",
    "uae": "United Arab Emirates", "u.a.e.": "United Arab Emirates",
    "south korea": "South Korea", "republic of korea": "South Korea", "korea, south": "South Korea",
    "north korea": "North Korea", "korea, north": "North Korea",
    "laos": "Laos", "lao pdr": "Laos", "lao people's democratic republic": "Laos",
    "vatican city": None, "vatican": None, "türkiye": "Turkey", "turkiye": "Turkey", "viet nam": "Vietnam",
    "russian federation": "Russia", "slovak republic": "Slovakia", "korea": "South Korea",
    "kyrgyz republic": "Kyrgyzstan", "the gambia": "Gambia", "the netherlands": "Netherlands",
    "republic of moldova": "Moldova", "occupied palestinian territory": "Palestine",
    "brunei darussalam": "Brunei", "federated states of micronesia": "Micronesia",
}


def norm(s):
    return re.sub(r"\s+", " ", s.strip().lower())


ALIASES = {norm(k): v for k, v in ALIASES.items()}
name_lookup = {norm(c["country"]): c["country"] for c in countries}
idx_of = {c["country"]: i for i, c in enumerate(countries)}
INC_LV = ["Low income", "Lower middle income", "Upper middle income", "High income"]
HI, US, OHI = "High income", "United States", "Other high income"
US_IDX = next(i for i, c in enumerate(countries) if c["iso3"] == "USA")

s_cs = [set() for _ in range(N)]
for i, raw in enumerate(d["geo_final"].tolist()):
    if not isinstance(raw, str):
        continue
    for tok in [t.strip() for t in raw.split(",") if t.strip()]:
        key = norm(tok)
        name = ALIASES[key] if key in ALIASES else name_lookup.get(key)
        if name is not None:
            s_cs[i].add(idx_of[name])
pair_inc = {}
for i in range(N):
    own = d["income_group_pubyear"].iloc[i]
    for c in s_cs[i]:
        inc = own if (len(s_cs[i]) == 1 and isinstance(own, str)) else \
            pub_year_group(countries[c]["iso3"], YEARS[i], countries[c].get("income"))
        pair_inc[(i, c)] = inc if inc in INC_LV else None
single = {i: next(iter(cs)) for i, cs in enumerate(s_cs) if len(cs) == 1}


def inc_us(s, c):
    """Income group of a study-country pair, with the United States apart."""
    g = pair_inc[(s, c)]
    if g is None:
        return None
    return US if c == US_IDX else (OHI if g == HI else g)


INC5 = [US, OHI, "Upper middle income", "Lower middle income", "Low income"]
AMR = "Region of the Americas"
AMR_X = "Americas without the United States"
REG7 = ["African Region", US, AMR_X, "South-East Asia Region", "European Region",
        "Eastern Mediterranean Region", "Western Pacific Region"]
region_of = [US if i == US_IDX else (AMR_X if c["who_region"] == AMR else c["who_region"])
             for i, c in enumerate(countries)]

# ---- fig2: functions by income group, stacked counts (single-country studies) ---------
inc_single = {s: inc_us(s, c) for s, c in single.items() if inc_us(s, c) and s_fns[s]}
n_grp = Counter(inc_single.values())
out("fig2_functions_by_income_stacked.csv", ["function", "group", "n", "n_function", "n_group"],
    [[f, g, sum(1 for s, gg in inc_single.items() if gg == g and f in s_fns[s]),
      sum(1 for s in inc_single if f in s_fns[s]), n_grp[g]] for f in FN_ORDER for g in INC5])

# ---- fig3: functions by WHO region, US apart (single-country studies with a function) --
rows = []
for r in REG7:
    ss = [s for s, c in single.items() if region_of[c] == r and s_fns[s]]
    rows += [[r, len(ss), f, 100 * sum(f in s_fns[s] for s in ss) / len(ss)] for f in FN_ORDER]
out("fig3_functions_by_region.csv", ["region", "n", "function", "share"], rows)

# ---- fig7: where authors are based, by income group -----------------------------------
bf = (LAND / "scripts" / "build_figures_v2_5.py").read_text(encoding="utf-8")
ISO2_TO_ISO3 = ast.literal_eval(re.search(r"ISO2_TO_ISO3 = (\{.*?\n\})", bf, re.S).group(1))


def author_iso3(v):
    if not isinstance(v, str) or v.strip() in ("", "Could not find"):
        return set()
    return {ISO2_TO_ISO3[t.strip()] for t in re.split(r"[;,]", v) if t.strip() in ISO2_TO_ISO3}


LOC = ["Authors based only in the country studied", "Authors based in and outside the country",
       "No author based in the country"]
loc = {g: Counter() for g in INC5}
auth = d["author_affiliation_countries"].tolist()
for s, c in single.items():
    g, ac = inc_us(s, c), author_iso3(auth[s])
    if not g or not ac:
        continue
    home = countries[c]["iso3"]
    loc[g][LOC[0] if ac == {home} else LOC[1] if home in ac else LOC[2]] += 1
out("fig7_author_location_by_income.csv", ["income", "n", "location", "studies", "share"],
    [[g, sum(loc[g].values()), k, loc[g][k], 100 * loc[g][k] / sum(loc[g].values())] for g in INC5 for k in LOC])

# ---- open access by income group --------------------------------------------------------
LMIC_ONLY, OHI_ONLY, US_ONLY, MIXED, NONE = ("Low and middle income", OHI, US, "Several groups", "No income group")


def oa_group(s):
    g = {inc_us(s, c) for c in s_cs[s]} - {None}
    if not g:
        return NONE
    if g == {US}:
        return US_ONLY
    if g == {OHI}:
        return OHI_ONLY
    if not g & {US, OHI}:
        return LMIC_ONLY
    return MIXED


oa = Counter()
doi, is_oa = d["doi"].tolist(), d["is_oa"].tolist()
for s in range(N):
    if isinstance(doi[s], str) and is_oa[s] in ("TRUE", "FALSE"):
        oa[(oa_group(s), is_oa[s] == "TRUE")] += 1
OA_ROWS = [LMIC_ONLY, OHI_ONLY, US_ONLY, MIXED, NONE]
out("oa_by_income.csv", ["group", "n", "n_oa"],
    [["All studies with a DOI", sum(oa.values()), sum(v for (g, o), v in oa.items() if o)]]
    + [[g, oa[(g, True)] + oa[(g, False)], oa[(g, True)]] for g in OA_ROWS])

# ---- profile by WHO region: financial protection and coverage over time -------------------
fp_all = 100 * sum(FP in s_obj[i] for i in OBJ_BASE) / len(OBJ_BASE)
out("region_fp.csv", ["region", "n_single", "fp_share_single", "all_fp_share"],
    [[r, len(sg), 100 * sum(FP in s_obj[s] for s in sg) / len(sg), fp_all]
     for r in REG7 for sg in [[s for s, c in single.items() if region_of[c] == r and s_obj[s]]]])
LAST_FULL_YEAR = 2025
year0 = min(YEARS)
years_by_c = {}
for s, cs in enumerate(s_cs):
    for c in cs:
        years_by_c.setdefault(c, []).append(YEARS[s])
rows = []
for r in REG7 + ["All regions"]:
    idx = [i for i in range(len(countries)) if r == "All regions" or region_of[i] == r]
    first_y = {c: sorted(years_by_c[c])[0] for c in idx if c in years_by_c}
    second_y = {c: sorted(years_by_c[c])[1] for c in idx if len(years_by_c.get(c, [])) >= 2}
    for y in range(year0, LAST_FULL_YEAR + 1):
        rows.append([r, len(idx), y, 100 * sum(v <= y for v in first_y.values()) / len(idx),
                     100 * sum(v <= y for v in second_y.values()) / len(idx)])
out("region_trend.csv", ["region", "n_countries", "year", "at_least_one", "two_or_more"], rows)

# ---- headline numbers used in titles and captions ----------------------------------------
fn_all = Counter(f for s in FN_TAGGED for f in s_fns[s])
top_fn, top_k = fn_all.most_common(1)[0]
us_single = sum(1 for c in single.values() if c == US_IDX)
hi_single = sum(1 for s, c in single.items() if pair_inc[(s, c)] == HI)
amr_single = sum(1 for c in single.values() if countries[c]["who_region"] == AMR)
kpis = {
    "dataset": "HFF dataset of 1 December 2026 (HFF_dec1_clean.csv)", "n_studies": N,
    "year0": year0, "year1": max(YEARS), "n_single": len(single), "single_pct": 100 * len(single) / N,
    "n_fn_tagged": len(FN_TAGGED), "n_no_function": N - len(FN_TAGGED),
    "top_fn": top_fn, "top_fn_pct": 100 * top_k / len(FN_TAGGED),
    "n_obj_base": len(OBJ_BASE), "fp_pct": fp_all,
    "us_single": us_single, "us_pct_of_hi_single": 100 * sum(1 for s, c in single.items()
                                                             if c == US_IDX and pair_inc[(s, c)] == HI) / hi_single,
    "us_pct_of_amr_single": 100 * us_single / amr_single,
    "n_fig2_base": len(inc_single),
}
out("kpis.csv", ["key", "value"], kpis.items())
print(json.dumps(kpis, indent=1, ensure_ascii=False))
print("fig2 groups:", dict(n_grp))
print("open access:", {g: oa[(g, True)] + oa[(g, False)] for g in OA_ROWS})
