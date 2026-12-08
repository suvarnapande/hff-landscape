"""Tables for the two-panel Figure 2 (functions x income group, United States apart), 7 December 2026.

Versioned copy of the fig2 part of prep_us_apart.py (same coding, country matching and grouping), on the
latest dataset: HFF_dec1_clean_v2_20261204.csv, using its income_group_pubyear_clean column (Dec 1 clean
plus 39 Ethiopia 2025 blanks filled as Low income; prep_us_apart.py already filled those blanks the same way,
so panel a's numbers do not change).

  panel a  (fig2_panel_a_v2.csv): per function, single-country studies by income group of the country studied
           (as fig2_functions_by_income_stacked.csv).
  panel b  (fig2_panel_b_v2.csv): per income group, the share of the group's studies addressing each function,
           plus "All high income" (US + other HICs) and "All L&MICs" (upper middle + lower middle + low).
           A study can address several functions; `share_of_mentions` re-bases each group's function
           counts to sum to 100% (used for the stacked bar), `share_of_studies` is the share of the group's
           studies (used in the text).

No API calls. Only aggregates are written. Run from this folder:  python prep_fig2_panels_v2.py
"""
import csv
import json
import re
import sys
from collections import Counter
from pathlib import Path

import pandas as pd

HERE = Path(__file__).resolve().parent
LAND = HERE.parents[1]  # hff-landscape/hff-landscape (this folder sits in "manuscript figures Dec 3 all/")
SRC = LAND / "docs" / "dex_hff" / "4DecCleandatasetHFF" / "HFF_dec1_clean_v2_20261204.csv"
INC_COL = "income_group_pubyear_clean"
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
FN_ORDER = [n for n, _ in Counter(f for s in s_fns for f in s).most_common()]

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
single = {i: next(iter(cs)) for i, cs in enumerate(s_cs) if len(cs) == 1}
inc_col = d[INC_COL].tolist()


def inc_us(s, c):
    own = inc_col[s]
    g = own if isinstance(own, str) else pub_year_group(countries[c]["iso3"], YEARS[s], countries[c].get("income"))
    if g not in INC_LV:
        return None
    return US if c == US_IDX else (OHI if g == HI else g)


INC5 = [US, OHI, "Upper middle income", "Lower middle income", "Low income"]
inc_single = {s: g for s, c in single.items() if s_fns[s] and (g := inc_us(s, c))}
n_grp = Counter(inc_single.values())

# ---- panel a: per function, studies by income group -------------------------------------
out("fig2_panel_a_v2.csv", ["function", "group", "n", "n_function", "n_group"],
    [[f, g, sum(1 for s, gg in inc_single.items() if gg == g and f in s_fns[s]),
      sum(1 for s in inc_single if f in s_fns[s]), n_grp[g]] for f in FN_ORDER for g in INC5])

# ---- panel b: per income group, functions studied ---------------------------------------
GROUPS_B = {g: {g} for g in INC5}
GROUPS_B["All high income"] = {US, OHI}
GROUPS_B["All L&MICs"] = set(INC5[2:])
rows = []
for gname, members in GROUPS_B.items():
    ss = [s for s, g in inc_single.items() if g in members]
    cnt = Counter(f for s in ss for f in s_fns[s])
    mentions = sum(cnt.values())
    for f in FN_ORDER:
        rows.append([gname, len(ss), mentions, f, cnt[f], 100 * cnt[f] / len(ss), 100 * cnt[f] / mentions])
out("fig2_panel_b_v2.csv", ["group", "n_group", "n_mentions", "function", "n", "share_of_studies",
                            "share_of_mentions"], rows)

out("kpis_fig2_panels_v2.csv", ["key", "value"],
    [["dataset", f"HFF dataset of 1 December 2026, v2 of 4 December ({SRC.name})"], ["n_studies", N],
     ["n_fig2_base", len(inc_single)]] + [[f"n_{g}", n_grp[g]] for g in INC5])
print("base", len(inc_single), dict(n_grp))
for r in rows:
    if r[3] in ("Pooling", "Benefits decisions", "Purchasing"):
        print(f"{r[0]:22s} {r[3]:20s} studies {r[5]:5.1f}%  mentions {r[6]:5.1f}%")
