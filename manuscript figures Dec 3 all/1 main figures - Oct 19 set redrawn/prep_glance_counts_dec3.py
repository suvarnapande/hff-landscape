"""Data for "Health financing research at a glance" (publication counts by country), Dec 3 dataset.

A redraw, in the soft palette, of a colleague's glance figure. Its definitions differ from
fig_glance_1 (prep_data_dec3.py) and are kept as the colleague set them:
  - places: the site's 185-country list PLUS countries and territories named in geo_final that
    are not on it (Cabo Verde, Bahamas, Seychelles, ...), so 196 rather than 185;
  - open access: share of all publications with a known OpenAlex status (is_oa TRUE/FALSE),
    with or without a DOI (fig_glance_1 uses only those with a DOI);
  - map: publication counts (not per 10 million people).

Country matching copies the rules of prep_data_dec3.py (same aliases), plus EXTRA below for
places off the site list and a few spelling variants. Regions ("Europe", "Global", ...) are not
counted.

Run from the repository root:  python "manuscript figures Dec 3/prep_glance_counts_dec3.py"
Writes glance_counts_by_country.csv and glance_counts_kpis.csv next to this script; changes no
other file.
"""
import csv
import json
import re
from collections import Counter
from pathlib import Path

import pandas as pd

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
SRC = ROOT / "docs" / "dex_hff" / "3DecCleandatasetHFF" / "HFF_dec1_clean.csv"
d = pd.read_csv(SRC, dtype=str, low_memory=False, keep_default_na=False, na_values=[""])
N = len(d)
years = d["year"].astype(int)

countries = json.loads((ROOT / "docs" / "data" / "countries.json").read_text(encoding="utf-8"))


def norm(s):
    return re.sub(r"\s+", " ", s.strip().lower())


# same aliases as prep_data_dec3.py (names -> site country name)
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
ALIASES = {norm(k): v for k, v in ALIASES.items()}
iso_of_name = {norm(c["country"]): c["iso3"] for c in countries}
name_of_iso = {c["iso3"]: c["country"] for c in countries}

# places off the site list, and spelling variants the aliases miss (token -> ISO3)
EXTRA = {
    "cape verde": "CPV", "cabo verde": "CPV", "antigua and barbuda": "ATG", "dominica": "DMA",
    "isle of man": "IMN", "seychelles": "SYC", "suriname": "SUR", "the bahamas": "BHS", "bahamas": "BHS",
    "mayotte": "MYT", "tuvalu": "TUV", "reunion island": "REU", "reunion": "REU", "réunion": "REU",
    "french guiana": "GUF",
    "guinea bissau": "GNB", "somaliland": "SOM", "north cyprus": "CYP", "gaza": "PSE", "west bank": "PSE",
    "palestinian territories": "PSE", "the philippines": "PHL", "illinois": "USA",
    "england and wales": "GBR",
}
EXTRA_NAMES = {"CPV": "Cabo Verde", "ATG": "Antigua and Barbuda", "DMA": "Dominica", "IMN": "Isle of Man",
               "SYC": "Seychelles", "SUR": "Suriname", "BHS": "Bahamas", "MYT": "Mayotte", "TUV": "Tuvalu",
               "REU": "Réunion", "GUF": "French Guiana"}


def to_iso(tok):
    k = norm(tok)
    if k in EXTRA:
        return EXTRA[k]
    if k in ALIASES:
        n = ALIASES[k]
        return iso_of_name[norm(n)] if n else None
    return iso_of_name.get(k)


unmatched = Counter()
s_cs = []
for raw in d["geo_final"]:
    cs = set()
    if isinstance(raw, str):
        for tok in [t.strip() for t in raw.split(",") if t.strip()]:
            iso = to_iso(tok)
            if iso:
                cs.add(iso)
            else:
                unmatched[tok] += 1
    s_cs.append(cs)

count = Counter(c for cs in s_cs for c in cs)
with open(HERE / "glance_counts_by_country.csv", "w", newline="", encoding="utf-8") as f:
    w = csv.writer(f)
    w.writerow(["iso3", "country", "publications", "on_site_list"])
    for iso, k in sorted(count.items(), key=lambda x: -x[1]):
        w.writerow([iso, name_of_iso.get(iso, EXTRA_NAMES.get(iso, iso)), k, iso in name_of_iso])

named = [cs for cs in s_cs if cs]
oa_known = d["is_oa"].isin(["TRUE", "FALSE"])
kpis = {
    "n": N, "year0": int(years.min()), "year1": int(years.max()),
    "n_from_2020": int((years >= 2020).sum()), "pct_from_2020": 100 * (years >= 2020).mean(),
    "n_places": len(count), "n_places_on_list": sum(1 for c in count if c in name_of_iso),
    "n_naming_country": len(named), "n_usa": sum("USA" in cs for cs in named),
    "pct_usa": 100 * sum("USA" in cs for cs in named) / len(named),
    "n_oa_known": int(oa_known.sum()), "n_oa": int((d["is_oa"] == "TRUE").sum()),
    "pct_oa": 100 * (d["is_oa"] == "TRUE").sum() / oa_known.sum(),
    "max_count": max(count.values()),
}
with open(HERE / "glance_counts_kpis.csv", "w", newline="", encoding="utf-8") as f:
    w = csv.writer(f)
    w.writerow(["key", "value"])
    w.writerows(kpis.items())
print(json.dumps(kpis, indent=1))
print("places off the site list:", sorted(c for c in count if c not in name_of_iso))
print("unmatched (regions etc.), top:", unmatched.most_common(15))
