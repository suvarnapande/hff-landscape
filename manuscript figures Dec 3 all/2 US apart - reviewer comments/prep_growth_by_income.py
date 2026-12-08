"""prep_growth_by_income.py - study-country pairs per publication year by income group, US apart (7 December 2026).

For the two-panel "evidence at a glance" (map + stacked time series). Reuses prep_us_apart.py's geography and
income logic (exec in its namespace; that script's CSVs are rewritten unchanged). Each study counts once in each
country it names, as in the map; income = World Bank group of that country in the publication year.
Writes growth_by_income.csv (year, group, n).
"""
from collections import Counter
from pathlib import Path

HERE = Path(__file__).resolve().parent
src = (HERE / "prep_us_apart.py").read_text(encoding="utf-8")
src = src.replace('LAND = first(HERE.parent / "scripts" / "wb_income_history.py",',
                  'LAND = first(HERE.parent / "scripts" / "wb_income_history.py",\n'
                  '             HERE.parents[1] / "scripts" / "wb_income_history.py",')
ns = {"__file__": str(HERE / "prep_us_apart.py"), "__name__": "prep_us_apart"}
exec(compile(src, "prep_us_apart.py", "exec"), ns)
s_cs, inc_us, YEARS, INC5, out = (ns[k] for k in ("s_cs", "inc_us", "YEARS", "INC5", "out"))

cnt = Counter()
for s, cs in enumerate(s_cs):
    for c in cs:
        cnt[(YEARS[s], inc_us(s, c) or "No income group")] += 1
groups = INC5 + ["No income group"]
out("growth_by_income.csv", ["year", "group", "n"],
    [[y, g, cnt[(y, g)]] for y in range(min(YEARS), max(YEARS) + 1) for g in groups])
print("pairs:", sum(cnt.values()), {g: sum(v for (y, gg), v in cnt.items() if gg == g) for g in groups})
