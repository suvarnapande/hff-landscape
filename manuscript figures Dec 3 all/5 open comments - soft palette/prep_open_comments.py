"""prep_open_comments.py - data for figures answering open comments in HF_comment_response_map_20261207_v2.xlsx.

Reuses the geography, income, author-location and funder-type logic of
  ../2 US apart - reviewer comments/prep_us_apart.py  (exec'd in-memory; outputs redirected here)
  ../../scripts/build_funder_types_v2_5.py            (funder_type rules, as prep_data_dec3.py)
Unit: single-country studies (income group of the country studied in the publication year), so each study
counts once. Settings follow TD-M227: low + lower-middle income, upper-middle income, other high income,
United States.
Writes: growth_by_setting.csv, local_author_by_year.csv, functions_by_year.csv, funders_by_setting.csv
"""
import re
from collections import Counter
from pathlib import Path

HERE = Path(__file__).resolve().parent
US_DIR = HERE.parent / "2 US apart - reviewer comments"
src = (US_DIR / "prep_us_apart.py").read_text(encoding="utf-8")
src = src.replace('LAND = first(HERE.parent / "scripts" / "wb_income_history.py",',
                  'LAND = first(HERE.parent / "scripts" / "wb_income_history.py",\n'
                  '             HERE.parents[1] / "scripts" / "wb_income_history.py",')
src = src.replace('with open(HERE / name, "w"', 'with open(OUTDIR / name, "w"')  # keep that folder untouched
ns = {"__file__": str(US_DIR / "prep_us_apart.py"), "__name__": "prep_us_apart", "OUTDIR": HERE / "_scratch"}
(HERE / "_scratch").mkdir(exist_ok=True)
exec(compile(src, "prep_us_apart.py", "exec"), ns)
d, single, countries, inc_us, author_iso3, LOC, s_fns, FN_ORDER, YEARS, LAND = (
    ns[k] for k in ("d", "single", "countries", "inc_us", "author_iso3", "LOC", "s_fns", "FN_ORDER", "YEARS", "LAND"))
ns["OUTDIR"] = HERE  # from here on, write next to this script
out = ns["out"]

SET4 = ["Low and lower-middle income", "Upper middle income", "Other high income", "United States"]


def setting(g):
    return {"Low income": SET4[0], "Lower middle income": SET4[0], "Upper middle income": SET4[1],
            "Other high income": SET4[2], "United States": SET4[3]}.get(g)


st = {s: setting(inc_us(s, c)) for s, c in single.items()}
st = {s: g for s, g in st.items() if g}
yr = range(min(YEARS), max(YEARS) + 1)

# ---- growth by setting (JK-M254, SL-M41, TEAM-774e2cf0, VIS-016-A, TD-M219, TD-M227) ----
gc = Counter((YEARS[s], g) for s, g in st.items())
allc = Counter(YEARS)
out("growth_by_setting.csv", ["year", "setting", "n", "n_all_studies"],
    [[y, g, gc[(y, g)], allc[y]] for y in yr for g in SET4])

# ---- local authorship over time (VIS-038-B) -------------------------------------------
auth = d["author_affiliation_countries"].tolist()
la = Counter()
for s, g in st.items():
    ac = author_iso3(auth[s])
    if not ac:
        continue
    home = countries[single[s]]["iso3"]
    la[(YEARS[s], g, LOC[0] if ac == {home} else LOC[1] if home in ac else LOC[2])] += 1
out("local_author_by_year.csv", ["year", "setting", "location", "n"],
    [[y, g, k, la[(y, g, k)]] for y in yr for g in SET4 for k in LOC])

# ---- functions over time, levels (JK-M287) --------------------------------------------
fc = Counter((YEARS[s], f) for s in range(len(d)) for f in s_fns[s])
out("functions_by_year.csv", ["year", "function", "n", "n_all_studies"],
    [[y, f, fc[(y, f)], allc[y]] for y in yr for f in FN_ORDER])

# ---- funder reporting and funder type by setting (JK-M210, JK-M221, JK-M42, TD-M236) ----
fsrc = (LAND / "scripts" / "build_funder_types_v2_5.py").read_text(encoding="utf-8")
fns = {"re": re}
exec(fsrc[fsrc.index('PHARMA = "'):fsrc.index("\ndf = pd.read_csv(V4")], fns)
NO_FUNDER = re.compile(r"^\W*(none|nil|n\W?a|not applicable|not funded|unfunded|self.funded)\W*$"
                       r"|^\W*(funded|funding|research|grants?|projekt deal)\W*$"
                       r"|\b(no|not|none|without)\b.{0,40}\b(fund|funding|funded|grant|financial support)",
                       re.IGNORECASE)
fund = d["research_funder"].tolist()
ft, n_set, n_fund = Counter(), Counter(), Counter()
for s, g in st.items():
    n_set[g] += 1
    v = fund[s]
    toks = {x.strip() for x in v.replace("&amp;", "&").split(";")
            if x.strip() and not NO_FUNDER.search(x.strip())} if isinstance(v, str) and v.strip() != "Could not find" else set()
    if toks:
        n_fund[g] += 1
        for t in {fns["funder_type"](x) for x in toks}:
            ft[(g, t)] += 1
types = [t for t, _ in Counter({t: v for (g, t), v in ft.items()}).most_common()]
types = sorted({t for _, t in ft}, key=lambda t: -sum(ft[(g, t)] for g in SET4))
out("funders_by_setting.csv", ["setting", "n_studies", "n_funded", "type", "n_type"],
    [[g, n_set[g], n_fund[g], t, ft[(g, t)]] for g in SET4 for t in types])
print("single-country studies by setting:", dict(n_set))
print("funded:", dict(n_fund))
print("funder types:", types)
