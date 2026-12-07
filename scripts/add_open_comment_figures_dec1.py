"""Add the four "open comments" figures (7 December 2026) to the site's gallery sections.

Written 7 December 2026. The figures answer open review comments in HF_comment_response_map_20261207_v2.xlsx and are
drawn from the HFF dataset of 1 December 2026 by
  manuscript figures Dec 3 all/5 open comments - soft palette/prep_open_comments.py + make_open_comments_soft.R
(OC4 from make_open_comments_soft_v2.R, which only wraps two panel names that v1 cut off). This script does not
redraw them: it copies the PNGs and adds each entry, with its site text, after a figure in the matching section.

- copies each PNG to docs/figures_dec1/ and docs/figures/ (refuses to replace a different file of that name);
- edits docs/data_dec1/content.json and copies it to docs/data/content.json. Run after add_topic_sundial_dec1.py;
  running it twice changes nothing.

Run: python scripts/add_open_comment_figures_dec1.py   (from the repository root, PYTHONIOENCODING=utf-8)
"""
import filecmp
import json
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DOCS = ROOT / "docs"
SRC = ROOT / "manuscript figures Dec 3 all" / "5 open comments - soft palette"
SET_NOTE = ("Single-country studies, by the World Bank income group of the country studied in the publication year; "
            "low and lower-middle income are grouped, and the United States is shown apart from the other high-income "
            "countries.")
DATA = "HFF dataset of 1 December 2026."

# (source PNG, section, insert after, entry)
FIGS = [
    ("fig_oc1_growth_levels_by_setting.png", "Geographic coverage", "fig_income_bar.png", {
        "title": "Has research on low- and middle-income countries grown faster than the total?",
        "caption": ("Yes: low- and middle-income countries' share of single-country studies rose from 24% in 2010 to "
                    "38% in 2025. Studies of upper-middle-income countries grew six-fold; studies of the United States "
                    "and other high-income countries did not quite double."),
        "technical_notes": [
            SET_NOTE + " A: studies per publication year, stacked; 2025: United States 1,118 (36%), other high "
                       "income 779 (25%), upper middle income 741 (24%), low and lower-middle income 443 (14%). B: "
                       "each series' studies per year relative to 2010: upper middle income x6.1, all low- and "
                       "middle-income x3.4, low and lower-middle income x1.9, United States x1.8, other high income "
                       "x1.6; all studies x2.1 (including multi-country studies and studies naming no country).",
            "Base: 39,158 single-country studies with an income group, published 2010-2025; 2026 is left out as "
            "incomplete. " + DATA,
        ]}),
    ("fig_oc2_local_authorship_trend.png", "Research ownership & collaboration", "fig_authorship_pattern.png", {
        "title": "Are more studies of lower-income countries written by local authors?",
        "caption": ("In low- and lower-middle-income countries, the share of studies written only by authors based in "
                    "the country rose from 19% in 2010 to 43% in 2025, and the share with no local author fell from "
                    "35% to 12%. Upper-middle-income countries made a similar shift; high-income countries changed "
                    "little."),
        "technical_notes": [
            SET_NOTE + " Share of studies by where their authors are based: only in the country studied, in and "
                       "outside it, or none in it (author affiliation countries from OpenAlex).",
            "Base: single-country studies with at least one author affiliation country, published 2010-2025: low and "
            "lower-middle income 4,528, upper middle income 4,312, other high income 7,057, United States 12,184. "
            "2026 is left out as incomplete. Author locations do not show who led the research. " + DATA,
        ]}),
    ("fig_oc3_functions_trend.png", "Financing functions & outcomes", "fig_function_bar.png", {
        "title": "How has the number of studies on each financing function changed?",
        "caption": ("Studies on every financing function grew between 2010 and 2025. Supply-chain financing grew "
                    "fastest, four-fold (from 98 to 406 studies a year); studies on capital investment roughly "
                    "doubled, though they remain few."),
        "technical_notes": [
            "Studies per publication year on each v55 financing function; each panel has its own scale. Labels: "
            "studies in 2010 and in 2025, and the ratio. Orange: capital investment and supply-chain financing, "
            "small in share but growing in number.",
            "Base: all studies with a financing function, published 2010-2025; a study can address several functions. "
            "The 155 benefit incidence analyses have no function. 2026 is left out as incomplete. " + DATA,
        ]}),
    ("fig_oc4_funders_by_setting_v2.png", "Research funding", "fig_funder_types_v5.png", {
        "title": "Who funds research on each setting?",
        "caption": ("About one in five single-country studies names a funder, in every setting. National governments "
                    "are the most common funder everywhere; foundations and multilateral bodies fund a larger share "
                    "of studies of low- and lower-middle-income countries (31% and 13% of those naming a funder)."),
        "technical_notes": [
            SET_NOTE + " A: share of studies naming a funder in the research_funder metadata (OpenAlex/Crossref): "
                       "low and lower-middle income 22% (1,445 of 6,620), upper middle income 22% (1,683 of 7,587), "
                       "other high income 22% (2,426 of 11,008), United States 17% (2,719 of 16,213). B: funder "
                       "types among studies naming one, by the site's funder classification; a study can name funders "
                       "of several types, so shares sum to more than 100%.",
            "Base: single-country studies with an income group, all publication years. Most studies name no funder "
            "in the metadata; whether full texts carry funding statements has not been checked. " + DATA,
        ]}),
]


def put(src, dest):
    if dest.exists():
        if not filecmp.cmp(src, dest, shallow=False):
            raise SystemExit(f"refusing to replace a different {dest}")
        return "already there"
    shutil.copy2(src, dest)
    return "copied"


path = DOCS / "data_dec1" / "content.json"
content = json.loads(path.read_text(encoding="utf-8"))
for name, section, after, entry in FIGS:
    src = SRC / name
    assert src.exists(), src
    for d in (DOCS / "figures_dec1", DOCS / "figures"):
        print(d / name, put(src, d / name))
    entry = {"file": name, **entry, "warning": ""}
    sec = next(s for s in content["gallery"] if s["title"] == section)
    files = [f["file"] for f in sec["figs"]]
    if name in files:
        sec["figs"][files.index(name)] = entry
    else:
        sec["figs"].insert(files.index(after) + 1, entry)
    print(section, "->", [f["file"] for f in sec["figs"]])
path.write_text(json.dumps(content, ensure_ascii=False), encoding="utf-8")
shutil.copy2(path, DOCS / "data" / "content.json")
