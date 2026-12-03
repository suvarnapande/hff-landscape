"""Numbers for the "Profile of research by health-system type" figure (replaces Table 1 of the HF paper).

Reads the HFF dataset of 1 December 2026 (HFF_dec1_clean.csv, 50,101 studies; git-ignored, never committed) and
writes system_profile.csv (one row per health-system type, aggregates only) and system_profile_kpis.csv.

Definitions follow hff_sys_profile() in docs/manuscript_qmd/R/hf_numbers_newmap.R (hsf repo), i.e. Table 1:
  - Publications, share, growth, local author, open access, funder: single-country publications whose country
    has a WeSIS health-system type (the dataset's own `health_system` column).
  - Countries, per 10 million people, median per country, research / spending and research / population shares:
    publication-country counts (a publication naming several countries counts once for each), over countries
    with a WeSIS type and at least one million people.
  - Growth: publications in 2021-25 divided by those in 2010-14.
Differences from the paper's Table 1 (stated in the figure caption):
  - dataset: HFF Dec 1 clean (50,101), not the v3 new map (51,627);
  - countries and population: the hff-landscape site reference (docs/data/countries.json) and its name matching,
    as in "manuscript figures Dec 3", instead of the HEE country universe (Natural Earth sovereign + World Bank
    population). Both keep countries of at least one million people.

No API calls. Run from this folder:  python prep_system_profile.py
Paths are looked up in the hff-landscape layout first, then the hsf layout.
"""
import csv
import json
import re
import statistics
from collections import Counter
from pathlib import Path

import pandas as pd

HERE = Path(__file__).resolve().parent


def first(*cands):
    for c in cands:
        if c.exists():
            return c
    raise SystemExit("input not found; tried:\n  " + "\n  ".join(map(str, cands)))


# hff-landscape: <repo>/<this folder>; hsf: <repo>/projects/hff/figures/<this folder>
LAND = HERE.parent
HSF = HERE.parents[3] if len(HERE.parents) > 3 else HERE
SRC = first(LAND / "docs" / "dex_hff" / "3DecCleandatasetHFF" / "HFF_dec1_clean.csv",
            HSF / "projects" / "hff" / "data" / "HFF_dec1_clean.csv")
COUNTRIES = first(LAND / "docs" / "data" / "countries.json",
                  HSF.parent / "hff-landscape" / "hff-landscape" / "docs" / "data" / "countries.json")
WESIS = first(HERE / "reference" / "wesis_hc_current_cluster_2022.csv")
CHE = first(HERE / "reference" / "wb_che_per_capita_20261130.csv")

WESIS_LAB = {"1": "National health service or insurance", "2": "Etatist social health insurance",
             "6": "Social health insurance", "7": "Private health system (United States)",
             "3": "Out-of-pocket financed", "4": "Donor financed"}
ORDER = ["Private health system (United States)", "National health service or insurance",
         "Etatist social health insurance", "Social health insurance", "Out-of-pocket financed", "Donor financed"]
NOT_FUNDER = {"", "Multiple", "Global", "None", "nan", "NA", "Could not find", "Not reported", "Unclear"}

d = pd.read_csv(SRC, dtype=str, keep_default_na=False)
assert d["record_id"].is_unique
d["yr"] = pd.to_numeric(d["year"], errors="coerce")

# ---- countries: WeSIS type, population, health spending -----------------------------------------------
wesis = {r["iso3c_abb"]: WESIS_LAB.get(r["health_hc_regulation_currentclustercode_doi_0.001"])
         for r in csv.DictReader(open(WESIS, encoding="utf-8"))}
che = {r["iso3"]: float(r["che_pc_usd"]) for r in csv.DictReader(
    (l for l in open(CHE, encoding="utf-8") if not l.startswith("#"))) if r["che_pc_usd"]}
countries = json.loads(COUNTRIES.read_text(encoding="utf-8"))
universe = {c["iso3"]: c for c in countries if (c.get("pop") or 0) >= 1e6 and wesis.get(c["iso3"])}

# ---- publication-country pairs: the same name matching as "manuscript figures Dec 3/prep_data_dec3.py" ---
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
iso_of = {norm(c["country"]): c["iso3"] for c in countries}
iso_of.update({k: next(c["iso3"] for c in countries if c["country"] == v) for k, v in ALIASES.items() if v})
pairs = Counter()
for raw in d["geo_final"]:
    found = {iso_of.get(norm(t)) for t in raw.split(",") if t.strip()} - {None}
    for iso in found:
        if iso in universe:
            pairs[iso] += 1

# ---- per type ----------------------------------------------------------------------------------------
sc = d[d["n_countries"].eq("1") & d["health_system"].isin(ORDER)]
rows = []
grp = {t: [i for i in universe if wesis[i] == t] for t in ORDER}
tot_pairs = sum(pairs[i] for i in universe)
tot_pop = sum(universe[i]["pop"] for i in universe)
tot_che = sum(universe[i]["pop"] * che[i] for i in universe if i in che)
for t in ORDER:
    s = sc[sc["health_system"] == t]
    cs = grp[t]
    pair_n = sum(pairs[i] for i in cs)
    pop = sum(universe[i]["pop"] for i in cs)
    spend = sum(universe[i]["pop"] * che[i] for i in cs if i in che)
    early = int(((s["yr"] >= 2010) & (s["yr"] <= 2014)).sum())
    late = int(((s["yr"] >= 2021) & (s["yr"] <= 2025)).sum())
    la = s["local_author"][s["local_author"].isin(["TRUE", "FALSE"])]
    oa = s["is_oa"][s["is_oa"].isin(["TRUE", "FALSE"])]
    rows.append({
        "health_system": t, "n": len(s), "share": len(s) / len(sc),
        "countries": len(cs), "countries_with_pub": sum(pairs[i] > 0 for i in cs),
        "che_missing": sum(i not in che for i in cs),
        "pair_n": pair_n, "per10m": pair_n / pop * 1e7, "median_per_country": statistics.median(pairs[i] for i in cs),
        "research_share": pair_n / tot_pairs, "pop_share": pop / tot_pop, "che_share": spend / tot_che,
        "research_to_spending": (pair_n / tot_pairs) / (spend / tot_che),
        "research_to_pop": (pair_n / tot_pairs) / (pop / tot_pop),
        "early": early, "late": late, "growth": late / early if early else float("nan"),
        "local_author": (la == "TRUE").mean(), "aff_known": len(la),
        "open_access": (oa == "TRUE").mean(), "oa_known": len(oa),
        "funder": (~s["research_funder"].isin(NOT_FUNDER)).mean(),
    })
pd.DataFrame(rows).to_csv(HERE / "system_profile.csv", index=False)

# all-types reference values (orange markers) and headline numbers
la = sc["local_author"][sc["local_author"].isin(["TRUE", "FALSE"])]
oa = sc["is_oa"][sc["is_oa"].isin(["TRUE", "FALSE"])]
e_all = int(((sc["yr"] >= 2010) & (sc["yr"] <= 2014)).sum())
l_all = int(((sc["yr"] >= 2021) & (sc["yr"] <= 2025)).sum())
kpis = {
    "dataset": "HFF dataset of 1 December 2026 (HFF_dec1_clean.csv)", "n_studies": len(d),
    "n_single": int(d["n_countries"].eq("1").sum()), "n_single_typed": len(sc),
    "n_countries": len(universe), "n_pairs": tot_pairs,
    "all_growth": l_all / e_all, "all_local_author": (la == "TRUE").mean(), "all_open_access": (oa == "TRUE").mean(),
    "all_funder": (~sc["research_funder"].isin(NOT_FUNDER)).mean(),
    "all_per10m": tot_pairs / tot_pop * 1e7,
}
with open(HERE / "system_profile_kpis.csv", "w", newline="", encoding="utf-8") as f:
    w = csv.writer(f)
    w.writerow(["key", "value"])
    w.writerows(kpis.items())

print(pd.DataFrame(rows)[["health_system", "n", "share", "countries", "per10m", "median_per_country",
                          "research_to_spending", "research_to_pop", "growth", "local_author", "open_access",
                          "funder"]].round(3).to_string())
print(json.dumps(kpis, indent=1))
