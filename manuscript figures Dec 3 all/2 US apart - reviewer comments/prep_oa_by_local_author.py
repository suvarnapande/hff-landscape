"""prep_oa_by_local_author.py - open access by local authorship, United States apart (7 December 2026).

Reuses the geography, income and author-location logic of prep_us_apart.py (run in its namespace, which also
rewrites that script's aggregate CSVs unchanged). Single-country studies with a DOI, a known open-access status
and at least one author affiliation country; local authorship as in fig7. Writes oa_by_local_author.csv.
"""
from collections import Counter
from pathlib import Path

HERE = Path(__file__).resolve().parent
src = (HERE / "prep_us_apart.py").read_text(encoding="utf-8")
# this folder sits two levels below the repo root here, so also try parents[1] for the scripts folder
src = src.replace('LAND = first(HERE.parent / "scripts" / "wb_income_history.py",',
                  'LAND = first(HERE.parent / "scripts" / "wb_income_history.py",\n'
                  '             HERE.parents[1] / "scripts" / "wb_income_history.py",')
ns = {"__file__": str(HERE / "prep_us_apart.py"), "__name__": "prep_us_apart"}
exec(compile(src, "prep_us_apart.py", "exec"), ns)
d, single, countries = ns["d"], ns["single"], ns["countries"]
inc_us, author_iso3, LOC, out, US, OHI = (ns[k] for k in ("inc_us", "author_iso3", "LOC", "out", "US", "OHI"))

GROUPS = ["Low and middle income", OHI, US]
cnt = Counter()
doi, is_oa, auth = d["doi"].tolist(), d["is_oa"].tolist(), d["author_affiliation_countries"].tolist()
for s, c in single.items():
    g, ac = inc_us(s, c), author_iso3(auth[s])
    if not g or not ac or not isinstance(doi[s], str) or is_oa[s] not in ("TRUE", "FALSE"):
        continue
    g = g if g in (US, OHI) else GROUPS[0]
    home = countries[c]["iso3"]
    k = LOC[0] if ac == {home} else LOC[1] if home in ac else LOC[2]
    cnt[(g, k, is_oa[s] == "TRUE")] += 1

out("oa_by_local_author.csv", ["income", "location", "n", "n_oa"],
    [[g, k, cnt[(g, k, True)] + cnt[(g, k, False)], cnt[(g, k, True)]] for g in GROUPS for k in LOC])
print("wrote oa_by_local_author.csv")
