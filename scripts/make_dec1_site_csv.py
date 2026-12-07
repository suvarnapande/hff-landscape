"""HFF dataset of 1 December 2026 (HFF_dec1_clean_v2_20261204.csv) -> dec1_v2/hff_dec1_v2_site.csv,
laid out like v2_5_1/hff_v2_5_1_site.csv so the *_dec1.py build scripts (copies of the v2.5/v2.6
site scripts) can read it. Written 7 December 2026 to redraw the site's visuals on the new dataset.

Input:  docs/dex_hff/4DecCleandatasetHFF/HFF_dec1_clean_v2_20261204.csv (50,101 included studies)
Output: docs/dex_hff/dec1_v2/hff_dec1_v2_site.csv  (local only, git-ignored like all of dex_hff)

Mapping (decisions of 3 December 2026 for the Dec 3 manuscript figures, applied here too):
  - financing_function_final = func_list (v55 functions, in words). The 155 benefit incidence
    analyses have no v55 function (no_function_v55 = benefit_incidence): empty here, so they stay in
    counts, maps and trends and are left out of function shares.
  - outcome_domain_final = objectives_v55_labels (11 objectives plus "Means only"). "Means only"
    takes the place of v2.5's "Other". outcome_other_theme is kept as it is (it was coded against
    the older outcome domains); the theme figures use it for "Means only" studies.
  - income_level = the dataset's income_level (current group of every named country), recoded to
    the v5 codes the scripts expect (HIC / MIC = upper middle / LMIC / LIC).
  - income_level_bundled = income group(s) in the publication year, codes as above:
    single-country studies take income_group_pubyear_clean; multi-country studies take the
    World Bank history (wb_income_history.py, fiscal year Y+1) of each named country, else its
    current group from docs/data/countries.json.
  - url = doi.org link if the study has a DOI, else oa_url.
  - mesh_source: mesh_theme holds PubMed MeSH terms or, where a study has none, an OpenAlex
    "Domain / Field / Subfield" path. "pubmed" for the first, "openalex" for the second.
  - ml_thematic_cluster: the OpenAlex path where mesh_theme holds one (not used for figures: it
    covers only studies without MeSH terms, about 14,000).
  - function_label_source = "panel" for every study (the Dec 1 file has no second-opinion flag).
  - has_error = 0.

Run: python scripts/make_dec1_site_csv.py   (from the repository root, PYTHONIOENCODING=utf-8)
"""
import json
import re
from pathlib import Path

import pandas as pd

from wb_income_history import pub_year_group

DOCS = Path(__file__).resolve().parent.parent / "docs"
DEX = DOCS / "dex_hff"
SRC = DEX / "4DecCleandatasetHFF" / "HFF_dec1_clean_v2_20261204.csv"
DST = DEX / "dec1_v2" / "hff_dec1_v2_site.csv"
DST.parent.mkdir(exist_ok=True)

CODE = {"High income": "HIC", "Upper middle income": "MIC", "Lower middle income": "LMIC", "Low income": "LIC"}

df = pd.read_csv(SRC, dtype=str, keep_default_na=False, na_values=[""])
n_in = len(df)
years = pd.to_numeric(df["year"], errors="coerce")
assert years.between(2010, 2026).all(), "studies outside 2010-2026 or without a year"


def recode(v):
    if pd.isna(v):
        return v
    out = []
    for t in str(v).split(";"):
        t = t.strip()
        if t:
            if t not in CODE:
                raise ValueError(f"unrecognised income group {t!r} in {v!r}")
            out.append(CODE[t])
    return "; ".join(out)


# --- functions and outcomes ----------------------------------------------------------------------
df["financing_function_final"] = df["func_list"]
assert df.loc[df["func_list"].isna(), "no_function_v55"].eq("benefit_incidence").all()
df["outcome_domain_final_pre_v55"] = df["outcome_domain_final"]
df["outcome_domain_final"] = df["objectives_v55_labels"]
df["function_label_source"] = "panel"
df["has_error"] = "0"
# is_oa is TRUE/FALSE here; the v2.5 site file (and build_open_access) use True/False.
assert set(df["is_oa"].dropna()) <= {"TRUE", "FALSE"}, set(df["is_oa"].dropna())
df["is_oa"] = df["is_oa"].map({"TRUE": "True", "FALSE": "False"})

# --- links ---------------------------------------------------------------------------------------
doi = df["doi"].fillna("").str.strip()
bad = doi.str.lower().isin({"", "na", "nan", "none", "could not find"})
df["url"] = [f"https://doi.org/{d}" if not b else u for d, b, u in zip(doi, bad, df["oa_url"])]

# --- MeSH vs OpenAlex path -----------------------------------------------------------------------
PATH_RE = re.compile(r"^[^;/]+ / [^;/]+ / [^;/]+$")
is_path = df["mesh_theme"].fillna("").str.strip().map(lambda s: bool(PATH_RE.match(s)))
df["mesh_source"] = None
df.loc[df["mesh_theme"].notna() & ~is_path, "mesh_source"] = "pubmed"
df.loc[is_path, "mesh_source"] = "openalex"
df["ml_thematic_cluster"] = df["mesh_theme"].where(is_path)

# --- income groups -------------------------------------------------------------------------------
df["income_level"] = df["income_level"].map(recode)

countries = json.loads((DOCS / "data" / "countries.json").read_text(encoding="utf-8"))
by_name = {c["country"].lower(): c for c in countries}
# Same spellings build_data_v2_5.py folds together.
ALIASES = {
    "united states": "United States of America", "usa": "United States of America",
    "uk": "United Kingdom", "england": "United Kingdom", "scotland": "United Kingdom",
    "wales": "United Kingdom", "northern ireland": "United Kingdom",
    "czech republic": "Czechia", "cote d'ivoire": "Ivory Coast", "côte d'ivoire": "Ivory Coast",
    "dr congo": "Democratic Republic of the Congo", "democratic republic of congo": "Democratic Republic of the Congo",
    "republic of congo": "Republic of the Congo", "tanzania": "United Republic of Tanzania",
    "eswatini": "eSwatini", "swaziland": "eSwatini", "macedonia": "North Macedonia",
    "serbia": "Republic of Serbia", "timor-leste": "East Timor", "burma": "Myanmar",
    "hong kong": "Hong Kong S.A.R.", "hong kong sar": "Hong Kong S.A.R.", "uae": "United Arab Emirates",
    "republic of korea": "South Korea", "korea": "South Korea", "lao pdr": "Laos",
    "türkiye": "Turkey", "turkiye": "Turkey", "viet nam": "Vietnam", "russian federation": "Russia",
    "slovak republic": "Slovakia", "kyrgyz republic": "Kyrgyzstan", "the gambia": "Gambia",
    "the netherlands": "Netherlands", "republic of moldova": "Moldova",
    "occupied palestinian territory": "Palestine", "brunei darussalam": "Brunei",
    "federated states of micronesia": "Micronesia",
}


def ref_of(token):
    k = re.sub(r"\s+", " ", token.strip().lower())
    k = ALIASES.get(k, k).lower()
    return by_name.get(k)


n_multi_hist = n_multi_current = n_multi_unmatched = 0
bundled = []
for geo, yr, single, n in zip(df["geo_final"], years, df["income_group_pubyear_clean"], df["n_countries"]):
    if int(n) == 1:
        bundled.append(CODE.get(single) if pd.notna(single) else None)
        continue
    if int(n) == 0 or pd.isna(geo):
        bundled.append(None)
        continue
    groups = set()
    for tok in str(geo).split(","):
        ref = ref_of(tok)
        if ref is None:
            n_multi_unmatched += 1
            continue
        g = pub_year_group(ref["iso3"], yr)
        if g:
            n_multi_hist += 1
        else:
            g = ref.get("income")
            n_multi_current += 1
        if g in CODE:
            groups.add(CODE[g])
    order = ["HIC", "MIC", "LMIC", "LIC"]
    bundled.append("; ".join(c for c in order if c in groups) or None)
df["income_level_bundled"] = bundled

df.to_csv(DST, index=False, encoding="utf-8")
print(f"{n_in:,} studies in -> {len(df):,} rows out: {DST}")
print("Functions (v55): with a function", int(df["financing_function_final"].notna().sum()),
      "| benefit incidence, none", int(df["financing_function_final"].isna().sum()))
print("MeSH source:", df["mesh_source"].value_counts(dropna=False).to_dict())
print("Publication-year income, studies with a group:", int(df["income_level_bundled"].notna().sum()),
      f"| multi-country pairs: history {n_multi_hist}, current {n_multi_current}, unmatched names {n_multi_unmatched}")
print("Links: DOI", int((~bad).sum()), "| oa_url only", int((bad & df["oa_url"].notna()).sum()))
