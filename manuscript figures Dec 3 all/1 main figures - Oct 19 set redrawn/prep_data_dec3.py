"""Tables for the Dec 3 manuscript figures, built straight from the December dataset
(docs/dex_hff/3DecCleandatasetHFF/HFF_dec1_clean.csv, 50,101 studies; git-ignored, never committed).

Unlike the Oct 19 folder, nothing here reads the website's processed data (docs/data/*.json was
built from v2.5.1). Only the country REFERENCE is reused: docs/data/countries.json for population,
WHO region and current income group, matched with the same country-name rules as
scripts/build_data_v2_5.py, so place counts are comparable with the site.

Coding decisions (3 December 2026):
  - financing functions: v55 (func_list = functions_v55 in words). The 155 studies with no v55
    function (all flagged no_function_v55 = benefit_incidence) count in totals, maps and trends,
    and are left out of every function share.
  - outcomes: objectives_v55 (11 health-system objectives, or "Means only" = measures none).
  - income group of a study-country pair in the publication year: the dataset's own
    income_group_pubyear for single-country studies; for multi-country studies the World Bank
    history (scripts/wb_income_history.py, fiscal year Y+1); else the current group.

Run from the repository root:  python "manuscript figures Dec 3/prep_data_dec3.py"
Writes the CSVs next to this script and prints the cross-checks.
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
ROOT = HERE.parent
DOCS = ROOT / "docs"
SRC = DOCS / "dex_hff" / "3DecCleandatasetHFF" / "HFF_dec1_clean.csv"
sys.path.insert(0, str(ROOT / "scripts"))
from wb_income_history import pub_year_group  # noqa: E402

DATASET_LABEL = "HFF dataset, 1 December 2026 (HFF_dec1_clean.csv)"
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


# ---- functions (v55) ----------------------------------------------------------------
V55 = {"F1": "Revenue Raising", "F2": "Pooling", "F3": "Purchasing", "F4": "Benefits decisions",
       "F5": "Public financial management", "F6": "Capital investment: infrastructure",
       "F7": "Capital investment: other health system inputs",
       "F8": "Recurrent financing for the procurement and distribution of supply chain inputs",
       "CTV": "Cash transfers and vouchers"}
s_fns = []
for codes, names in zip(d["functions_v55"], d["func_list"]):
    a = {V55[c] for c in split(codes)}
    assert a == set(split(names)), (codes, names)  # func_list is functions_v55 in words
    s_fns.append(a)
FN_TAGGED = [i for i in range(N) if s_fns[i]]
assert all(d["no_function_v55"].iloc[i] == "benefit_incidence" for i in range(N) if not s_fns[i])
FN_ORDER = [n for n, _ in Counter(f for s in s_fns for f in s).most_common()]

# ---- objectives (v55) -----------------------------------------------------------------
MEANS = "Means only"
s_obj = [set(split(v)) for v in d["objectives_v55_labels"]]
OBJ_BASE = [i for i in range(N) if s_obj[i]]
OBJECTIVES = [o for o, _ in Counter(o for s in s_obj for o in s if o != MEANS).most_common()]
FP = "Financial protection"
assert FP in OBJECTIVES
mixed = sum(1 for s in s_obj if MEANS in s and len(s) > 1)
assert mixed == 0, f"{mixed} studies are 'Means only' and also name an objective"

# ---- geography: same matching as scripts/build_data_v2_5.py --------------------------
countries = json.loads((DOCS / "data" / "countries.json").read_text(encoding="utf-8"))
ref_by_name = {c["country"]: c for c in countries}
ALIASES = {
    "united states": "United States of America", "usa": "United States of America",
    "u.s.": "United States of America", "u.s.a.": "United States of America",
    "uk": "United Kingdom", "great britain": "United Kingdom", "england": "United Kingdom",
    "scotland": "United Kingdom", "wales": "United Kingdom", "northern ireland": "United Kingdom",
    "czech republic": "Czechia", "cote d'ivoire": "Ivory Coast", "côte d'ivoire": "Ivory Coast",
    "dr congo": "Democratic Republic of the Congo",
    "democratic republic of congo": "Democratic Republic of the Congo",
    "congo, dem. rep.": "Democratic Republic of the Congo",
    "congo-kinshasa": "Democratic Republic of the Congo",
    "republic of congo": "Republic of the Congo", "congo-brazzaville": "Republic of the Congo",
    "congo, rep.": "Republic of the Congo",
    "tanzania": "United Republic of Tanzania", "united republic of tanzania": "United Republic of Tanzania",
    "eswatini": "eSwatini", "swaziland": "eSwatini",
    "macedonia": "North Macedonia", "fyrom": "North Macedonia",
    "serbia": "Republic of Serbia",
    "timor-leste": "East Timor",
    "myanmar (burma)": "Myanmar", "burma": "Myanmar",
    "hong kong": "Hong Kong S.A.R.", "hong kong sar": "Hong Kong S.A.R.",
    "uae": "United Arab Emirates", "u.a.e.": "United Arab Emirates",
    "south korea": "South Korea", "republic of korea": "South Korea", "korea, south": "South Korea",
    "north korea": "North Korea", "korea, north": "North Korea",
    "laos": "Laos", "lao pdr": "Laos", "lao people's democratic republic": "Laos",
    "vatican city": None, "vatican": None,
    "türkiye": "Turkey", "turkiye": "Turkey",
    "viet nam": "Vietnam",
    "russian federation": "Russia",
    "slovak republic": "Slovakia",
    "korea": "South Korea",
    "kyrgyz republic": "Kyrgyzstan",
    "the gambia": "Gambia",
    "the netherlands": "Netherlands",
    "republic of moldova": "Moldova",
    "occupied palestinian territory": "Palestine",
    "brunei darussalam": "Brunei",
    "federated states of micronesia": "Micronesia",
}


def norm(s):
    return re.sub(r"\s+", " ", s.strip().lower())


ALIASES = {norm(k): v for k, v in ALIASES.items()}
name_lookup = {norm(n): n for n in ref_by_name}
idx_of = {c["country"]: i for i, c in enumerate(countries)}
INC_LV = ["Low income", "Lower middle income", "Upper middle income", "High income"]
HI = "High income"

pairs = []  # (study, country index, income group in the publication year or None)
unmatched = Counter()
s_cs = [set() for _ in range(N)]
raw_geo = d["geo_final"].tolist()
for i, raw in enumerate(raw_geo):
    if not isinstance(raw, str):
        continue
    for tok in [t.strip() for t in raw.split(",") if t.strip()]:
        key = norm(tok)
        name = ALIASES[key] if key in ALIASES else name_lookup.get(key)
        if name is None:
            if key not in ALIASES:
                unmatched[tok] += 1
            continue
        s_cs[i].add(idx_of[name])
for i in range(N):
    own = d["income_group_pubyear"].iloc[i]
    for c in s_cs[i]:
        if len(s_cs[i]) == 1 and isinstance(own, str):
            inc = own
        else:
            inc = pub_year_group(countries[c]["iso3"], YEARS[i], countries[c].get("income"))
        pairs.append((i, c, inc if inc in INC_LV else None))
pair_inc = {(s, c): g for s, c, g in pairs}
single = {i: next(iter(cs)) for i, cs in enumerate(s_cs) if len(cs) == 1}
region_of = [c["who_region"] for c in countries]
REGIONS = ["African Region", "Region of the Americas", "South-East Asia Region", "European Region",
           "Eastern Mediterranean Region", "Western Pacific Region"]
c_count = Counter(c for _, c, _ in pairs)

# ---- cross-checks against the dataset's own country fields ---------------------------
chk = []
iso_single = d["country_iso3_single"].tolist()
agree = sum(1 for i, c in single.items() if iso_single[i] == countries[c]["iso3"])
chk.append(f"single-country studies: {len(single):,} by site matching; dataset n_countries == 1: "
           f"{(d['n_countries'] == '1').sum():,}; same country as country_iso3_single: {agree:,}")
who_ds = d["who_region"].tolist()
agree_r = sum(1 for i, c in single.items() if who_ds[i] == region_of[c])
chk.append(f"WHO region, single-country studies: site reference agrees with the dataset's who_region "
           f"for {agree_r:,} of {len(single):,}")
own_vs_hist = [(d["income_group_pubyear"].iloc[i], pub_year_group(countries[c]["iso3"], YEARS[i]))
               for i, c in single.items() if isinstance(d["income_group_pubyear"].iloc[i], str)]
agree_i = sum(1 for a, b in own_vs_hist if b and a == b)
chk.append(f"income in publication year, single-country: dataset agrees with World Bank history (FY Y+1) "
           f"for {agree_i:,} of {sum(1 for _, b in own_vs_hist if b):,} with a history value")
chk.append(f"unmatched place names: {sum(unmatched.values()):,} mentions, {len(unmatched)} distinct; "
           f"top: {unmatched.most_common(12)}")

# ---- figure 1 and glance map: studies per 10 million people -------------------------
out("map_per10m.csv", ["iso3", "country", "studies", "pop", "per10m"],
    [[c["iso3"], c["country"], c_count[i], c.get("pop") or "",
      1e7 * c_count[i] / c["pop"] if c.get("pop") and c_count[i] else ""] for i, c in enumerate(countries)])

# ---- leading function by country (map) -----------------------------------------------
MIN_FN = 5
c_studies = {}
for s, c, _ in pairs:
    c_studies.setdefault(c, set()).add(s)
rows = []
for i, c in enumerate(countries):
    tagged = [s for s in c_studies.get(i, ()) if s_fns[s]]
    cnt = Counter(f for s in tagged for f in s_fns[s]).most_common()
    lead = [f for f, k in cnt if k == cnt[0][1]] if cnt else []
    status = ("none" if not c_count[i] else "few" if len(tagged) < MIN_FN else "tie" if len(lead) > 1 else "lead")
    rows.append([c["iso3"], c["country"], c_count[i], len(tagged), status, lead[0] if status == "lead" else ""])
out("leading_function.csv", ["iso3", "country", "studies", "fn_tagged", "status", "leading_function"], rows)

# ---- figure 2: functions by income group (single-country studies with a function) ---
inc_single = {s: pair_inc[(s, c)] for s, c in single.items() if pair_inc[(s, c)] and s_fns[s]}
grp2 = {"High income": [s for s, g in inc_single.items() if g == HI],
        "Low and middle income": [s for s, g in inc_single.items() if g != HI]}
out("fig2_functions_by_income.csv", ["group", "n", "function", "share"],
    [[g, len(ss), f, 100 * sum(f in s_fns[s] for s in ss) / len(ss)] for g, ss in grp2.items() for f in FN_ORDER])

# ---- figure 3: functions by WHO region (single-country studies with a function) -----
rows = []
for r in REGIONS:
    ss = [s for s, c in single.items() if region_of[c] == r and s_fns[s]]
    for f in FN_ORDER:
        rows.append([r, len(ss), f, 100 * sum(f in s_fns[s] for s in ss) / len(ss)])
out("fig3_functions_by_region.csv", ["region", "n", "function", "share"], rows)

# ---- figure 4: topics most characteristic of each function ---------------------------
TOPIC_MIN_N, TOPIC_TOP_K = 50, 5
topic = d["topic_cluster_id"].tolist()
tlabel = dict(zip(d["topic_cluster_id"], d["topic_cluster_label"]))
with_topic = [i for i in FN_TAGGED if topic[i] != "-1"]
t_all = Counter(topic[i] for i in with_topic)
rows = []
for f in FN_ORDER:
    fs = [i for i in with_topic if f in s_fns[i]]
    t_f = Counter(topic[i] for i in fs)
    cand = [(t, k, (k / len(fs)) / (t_all[t] / len(with_topic))) for t, k in t_f.items() if k >= TOPIC_MIN_N]
    cand = [x for x in cand if x[2] > 1]  # only topics over-represented in the function
    for rank, (t, k, ratio) in enumerate(sorted(cand, key=lambda x: -x[2])[:TOPIC_TOP_K], 1):
        rows.append([f, len(fs), rank, t, tlabel[t], k, ratio])
out("fig4_topics_by_function.csv", ["function", "n_function", "rank", "topic_id", "topic", "n", "ratio"], rows)
n_noise = sum(1 for t in topic if t == "-1")
n_topics = len({t for t in topic if t != "-1"})

# ---- figure 5: objectives examined ---------------------------------------------------
n_any = sum(1 for i in OBJ_BASE if s_obj[i] - {MEANS})
out("fig5_objectives.csv", ["objective", "n", "share", "base"],
    [[o, sum(o in s_obj[i] for i in OBJ_BASE), 100 * sum(o in s_obj[i] for i in OBJ_BASE) / len(OBJ_BASE),
      len(OBJ_BASE)] for o in OBJECTIVES]
    + [["Any health-system objective", n_any, 100 * n_any / len(OBJ_BASE), len(OBJ_BASE)],
       [MEANS, len(OBJ_BASE) - n_any, 100 * (len(OBJ_BASE) - n_any) / len(OBJ_BASE), len(OBJ_BASE)]])

# ---- figure 6: objectives within each function ---------------------------------------
rows = []
for f in FN_ORDER:
    fs = [i for i in OBJ_BASE if f in s_fns[i]]
    rows.append([f, len(fs), "Any health-system objective", 100 * sum(bool(s_obj[i] - {MEANS}) for i in fs) / len(fs)])
    rows += [[f, len(fs), o, 100 * sum(o in s_obj[i] for i in fs) / len(fs)] for o in OBJECTIVES]
out("fig6_objectives_by_function.csv", ["function", "n", "objective", "share"], rows)

# ---- figure 7: where authors are based, by income group -----------------------------
bf = (ROOT / "scripts" / "build_figures_v2_5.py").read_text(encoding="utf-8")
ISO2_TO_ISO3 = ast.literal_eval(re.search(r"ISO2_TO_ISO3 = (\{.*?\n\})", bf, re.S).group(1))


def author_iso3(v):
    if not isinstance(v, str) or v.strip() in ("", "Could not find"):
        return set()
    return {ISO2_TO_ISO3[t.strip()] for t in re.split(r"[;,]", v) if t.strip() in ISO2_TO_ISO3}


LOC = ["Authors based only in the country studied", "Authors based in and outside the country",
       "No author based in the country"]
loc = {g: Counter() for g in INC_LV}
auth = d["author_affiliation_countries"].tolist()
for s, c in single.items():
    g = pair_inc[(s, c)]
    ac = author_iso3(auth[s])
    if not g or not ac:
        continue
    home = countries[c]["iso3"]
    loc[g][LOC[0] if ac == {home} else LOC[1] if home in ac else LOC[2]] += 1
out("fig7_author_location_by_income.csv", ["income", "n", "location", "studies", "share"],
    [[g, sum(loc[g].values()), k, loc[g][k], 100 * loc[g][k] / sum(loc[g].values())] for g in INC_LV for k in LOC])

# ---- open access by income group -----------------------------------------------------
def oa_group(s):
    g = {pair_inc[(s, c)] for c in s_cs[s]} - {None}
    if not g:
        return "No income group"
    if g == {HI}:
        return "High income"
    return "Low and middle income" if HI not in g else "Both"


oa = Counter()
doi, is_oa = d["doi"].tolist(), d["is_oa"].tolist()
for s in range(N):
    if isinstance(doi[s], str) and is_oa[s] in ("TRUE", "FALSE"):
        oa[(oa_group(s), is_oa[s] == "TRUE")] += 1
OA_ROWS = ["Low and middle income", "High income", "Both", "No income group"]
out("oa_by_income.csv", ["group", "n", "n_oa"],
    [["All studies with a DOI", sum(oa.values()), sum(v for (g, o), v in oa.items() if o)]]
    + [[g, oa[(g, True)] + oa[(g, False)], oa[(g, True)]] for g in OA_ROWS])
n_doi_unknown = sum(1 for s in range(N) if isinstance(doi[s], str) and is_oa[s] not in ("TRUE", "FALSE"))

# ---- funder types (classification rules from scripts/build_funder_types_v2_5.py) ----
fsrc = (ROOT / "scripts" / "build_funder_types_v2_5.py").read_text(encoding="utf-8")
ns = {"re": re}
exec(fsrc[fsrc.index('PHARMA = "'):fsrc.index("\ndf = pd.read_csv(V4")], ns)  # constants + funder_type()
NO_FUNDER = re.compile(r"^\W*(none|nil|n\W?a|not applicable|not funded|unfunded|self.funded)\W*$"
                       r"|^\W*(funded|funding|research|grants?|projekt deal)\W*$"
                       r"|\b(no|not|none|without)\b.{0,40}\b(fund|funding|funded|grant|financial support)",
                       re.IGNORECASE)


def funder_tokens(fn):
    fn = fn.replace("&amp;", "&")
    return {x.strip() for x in fn.split(";") if x.strip() and not NO_FUNDER.search(x.strip())}


type_n, n_funded = Counter(), 0
for v in d["research_funder"]:
    toks = funder_tokens(v) if isinstance(v, str) and v.strip() != "Could not find" else set()
    if toks:
        n_funded += 1
        for t in {ns["funder_type"](x) for x in toks}:
            type_n[t] += 1
out("funder_types.csv", ["type", "n", "n_funded"], [[t, k, n_funded] for t, k in type_n.most_common()])

# ---- section 3.2.1: size and growth --------------------------------------------------
REVIEW = "Reviews of studies"
design = d["study_design_final"].fillna("Not classified").tolist()
out("design_counts.csv", ["design", "n"], Counter(design).most_common())
out("year_counts.csv", ["year", "n"], sorted(Counter(YEARS).items()))

# ---- region profiles: function mix, financial protection, coverage over time --------
region_studies = {r: set() for r in REGIONS}
for s, c, _ in pairs:
    if region_of[c] in region_studies:
        region_studies[region_of[c]].add(s)
rows = []
for r in REGIONS:
    tagged = [s for s in region_studies[r] if s_fns[s]]
    cnt = Counter(f for s in tagged for f in s_fns[s])
    rows += [[r, len(region_studies[r]), len(tagged), f, 100 * cnt[f] / len(tagged)] for f in FN_ORDER]
out("region_functions.csv", ["region", "n_studies", "n_fn_tagged", "function", "share"], rows)

fp_all = 100 * sum(FP in s_obj[i] for i in OBJ_BASE) / len(OBJ_BASE)
rows = []
for r in REGIONS:
    ss = [s for s in region_studies[r] if s_obj[s]]
    sg = [s for s, c in single.items() if region_of[c] == r and s_obj[s]]
    rows.append([r, len(ss), 100 * sum(FP in s_obj[s] for s in ss) / len(ss),
                 len(sg), 100 * sum(FP in s_obj[s] for s in sg) / len(sg), fp_all, len(OBJ_BASE)])
out("region_fp.csv", ["region", "n_studies", "fp_share", "n_single", "fp_share_single", "all_fp_share", "all_n"], rows)

LAST_FULL_YEAR = 2025
year0 = min(YEARS)
years_by_c = {}
for s, c, _ in pairs:
    years_by_c.setdefault(c, []).append(YEARS[s])
rows = []
for r in REGIONS + ["All regions"]:
    idx = [i for i in range(len(countries)) if r == "All regions" or region_of[i] == r]
    first = {c: sorted(years_by_c[c])[0] for c in idx if c in years_by_c}
    second = {c: sorted(years_by_c[c])[1] for c in idx if len(years_by_c.get(c, [])) >= 2}
    for y in range(year0, LAST_FULL_YEAR + 1):
        rows.append([r, y, 100 * sum(v <= y for v in first.values()) / len(idx),
                     100 * sum(v <= y for v in second.values()) / len(idx)])
out("region_trend.csv", ["region", "year", "at_least_one", "two_or_more"], rows)

# ---- headline numbers -----------------------------------------------------------------
fn_all = Counter(f for s in FN_TAGGED for f in s_fns[s])
top_fn, top_k = fn_all.most_common(1)[0]
with_inc = [s for s in range(N) if {pair_inc[(s, c)] for c in s_cs[s]} - {None}]
kpis = {
    "dataset": DATASET_LABEL, "n_studies": N, "year0": year0, "year1": max(YEARS),
    "n_reviews": design.count(REVIEW), "empirical_pct": 100 * (N - design.count(REVIEW)) / N,
    "n_recent_2019": sum(y >= 2019 for y in YEARS),
    "n_countries_ref": len(countries), "n_countries_named": sum(1 for i in range(len(countries)) if c_count[i]),
    "n_pairs": len(pairs), "n_country_named_studies": sum(1 for cs in s_cs if cs),
    "n_single": len(single), "single_pct": 100 * len(single) / N,
    "n_fn_tagged": len(FN_TAGGED), "n_no_function": N - len(FN_TAGGED),
    "top_fn": top_fn, "top_fn_pct": 100 * top_k / len(FN_TAGGED),
    "n_obj_base": len(OBJ_BASE), "n_any_objective": n_any, "fp_n": sum(FP in s_obj[i] for i in OBJ_BASE),
    "fp_pct": fp_all,
    "n_doi_known_oa": sum(oa.values()), "n_doi_unknown_oa": n_doi_unknown,
    "oa_pct": 100 * sum(v for (g, o), v in oa.items() if o) / sum(oa.values()),
    "n_funded": n_funded, "funder_pct": 100 * n_funded / N,
    "lmic_pct": 100 * sum(bool({pair_inc[(s, c)] for c in s_cs[s]} - {None, HI}) for s in with_inc) / len(with_inc),
    "n_topics": n_topics, "n_topic_noise": n_noise,
    "topic_min_n": TOPIC_MIN_N, "topic_top_k": TOPIC_TOP_K, "min_fn_studies_map": MIN_FN,
}
out("kpis.csv", ["key", "value"], kpis.items())

(HERE / "prep_checks.txt").write_text("\n".join(chk) + "\n", encoding="utf-8")
print("\n".join(chk))
print(json.dumps(kpis, indent=1, ensure_ascii=False))
