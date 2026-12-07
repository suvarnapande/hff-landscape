"""Put the topic sun dials (v3, 4 December 2026) on the site's "Topic clusters" section.

Written 7 December 2026. The topic maps (UMAP scatter) cannot be redrawn on the HFF dataset of 1 December 2026
(its topic model has no map coordinates), so the section shows the two-panel sun dial from the HF paper instead:
  manuscript figures Dec 3 all/4 HF paper Figures 2-5/soft_palette/fig2_income_panels_ab_landscape_soft_v3.png
made by hf_fig2_income_panels_ab_soft_v3.R from HFF_dec1_clean_v2_20261204.csv (numbers for panel b from
hf_oct_draft_numbers_dec1_20261204.csv). This script does not redraw it: it copies the PNG and adds its entry.

- copies the PNG to docs/figures_dec1/ and docs/figures/ as fig_topic_sundial_v3.png (refuses to replace a
  different file of that name);
- adds the entry to docs/data_dec1/content.json, right after fig_theme_rank.png, and copies that file to
  docs/data/content.json. Run after merge_content_dec1.py; running it twice changes nothing.

Run: python scripts/add_topic_sundial_dec1.py   (from the repository root, PYTHONIOENCODING=utf-8)
"""
import filecmp
import json
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DOCS = ROOT / "docs"
SRC = ROOT / "manuscript figures Dec 3 all" / "4 HF paper Figures 2-5" / "soft_palette" / \
    "fig2_income_panels_ab_landscape_soft_v3.png"
NAME = "fig_topic_sundial_v3.png"

ENTRY = {
    "file": NAME,
    "title": "Which topics stand out for each financing function and income group?",
    "caption": ("Left: the topics that stand out most among the studies of each financing function. Right: the "
                "largest topics in studies of the United States, of other high-income countries and of low- and "
                "middle-income countries. Drug coverage and health technology assessment is the only topic among "
                "the eight largest in all three groups; medical insurance in China is the largest in low- and "
                "middle-income countries."),
    "technical_notes": [
        "Panel a: for each financing function, the five topics most over-represented among its publications, "
        "among topics with at least 30 of them; * marks a topic among the top five of two functions. Spoke length: "
        "how many times more common the topic is among the function's publications than among all publications "
        "(log scale; rings at 1x, 2x, 5x and 10x); in brackets, the function's publications in the topic. Colours "
        "split each spoke by the World Bank income group of a single-country publication's country in its "
        "publication year, the United States apart (78% of the publications in the spokes, 22% to 99% per spoke); "
        "grey: several countries (2%) or no country or income group.",
        "Panel b: the eight largest topics in each group of single-country studies with an income group: United "
        "States (16,213), other high income (11,011), low and middle income (14,211). Spoke length: the share of "
        "the group's studies in the topic (rings at 5%, 10% and 15%). A study belongs to one topic at most; 26% of "
        "single-country studies (10,733 of 41,435) fit no topic, so a group's shares add up to less than 100%.",
        "Topics: clusters of titles and abstracts (sentence embeddings, UMAP, HDBSCAN), fitted on the 52,322 "
        "studies kept by the precision pass, before duplicates were removed and the final cleaning; counts and "
        "ratios are computed on the 50,101 publications in the map. HFF dataset of 1 December 2026 "
        "(HFF_dec1_clean_v2_20261204.csv). Figure from the HF paper (hf_fig2_income_panels_ab_soft_v3.R).",
    ],
    "warning": "",
}


def put(dest):
    if dest.exists():
        if not filecmp.cmp(SRC, dest, shallow=False):
            raise SystemExit(f"refusing to replace a different {dest}")
        return "already there"
    shutil.copy2(SRC, dest)
    return "copied"


assert SRC.exists(), SRC
for d in (DOCS / "figures_dec1", DOCS / "figures"):
    print(d / NAME, put(d / NAME))

path = DOCS / "data_dec1" / "content.json"
content = json.loads(path.read_text(encoding="utf-8"))
sec = next(s for s in content["gallery"] if s["title"] == "Topic clusters")
files = [f["file"] for f in sec["figs"]]
if NAME in files:
    sec["figs"][files.index(NAME)] = ENTRY
else:
    sec["figs"].insert(files.index("fig_theme_rank.png") + 1, ENTRY)
path.write_text(json.dumps(content, ensure_ascii=False), encoding="utf-8")
shutil.copy2(path, DOCS / "data" / "content.json")
print("Topic clusters:", [f["file"] for f in sec["figs"]])
