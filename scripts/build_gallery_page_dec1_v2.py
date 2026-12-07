"""Gallery page for the visuals redrawn on the HFF dataset of 1 December 2026 -> docs/figures_dec1/index.html.

v2 (7 December 2026, after the site moved to the 1 December dataset): uses gallery_page_dec1_template_v2.html
(text for the published site); skips the not-redrawn figures, which content.json still lists for the site to hide;
adds the topic sun dials (fig_topic_sundial_v3.png, from scripts/add_topic_sundial_dec1.py). Header of v1:

Written 7 December 2026 to review the redrawn visuals (and publish them as a Claude artifact) before
anything on the live site changes. Figures and section order follow docs/data_dec1/content.json with the
live site's HIDDEN_SECTIONS / HIDDEN_FIGS (docs/app.js); titles, captions and warnings come from the
approved plain-language copy (scripts/copy/figure_copy_dec1.json), else from content.json.

Run: python scripts/build_gallery_page_dec1_v2.py   (from the repository root, PYTHONIOENCODING=utf-8)
"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DOCS = ROOT / "docs"
FIG = DOCS / "figures_dec1"
content = json.loads((DOCS / "data_dec1" / "content.json").read_text(encoding="utf-8"))
copy = json.loads((ROOT / "scripts" / "copy" / "figure_copy_dec1.json").read_text(encoding="utf-8"))

# Same lists as docs/app.js (boot()).
HIDDEN_SECTIONS = {"Pipeline", "The financing backdrop", "Where financing and evidence diverge",
                   "How research priorities differ", "How research responds over time", "USA sensitivity analysis"}
HIDDEN_FIGS = {"fig_wellcome_priorities.png", "fig_outcome_lollipop.png", "fig_outcome_other_themes_v5.png",
               "fig_function_time_lines.png", "fig_outcome_trend_v5.png", "fig_alluvial.png",
               "fig_map_growth.png", "fig_map_method.png", "fig_function_outcome_heatmap.png"}
# Hidden on the site because they could not be redrawn (listed in NOT_REDRAWN below).
NOT_REDRAWN = [
    ("Topic clusters", "Topic map (studies placed by similarity of their abstracts)", "fig_topicmap.png",
     "The 1 December dataset has a new topic model (68 named topics) but no map coordinates for it. "
     "The topic sun dials replace it."),
    ("Topic clusters", "Topic map by income group", "fig_topicmap_income.png", "As above: no map coordinates."),
    ("Topic clusters", "Research fields (sunburst)", "fig_topic_landscape.png",
     "Field labels exist only for about 14,000 studies without MeSH terms (41,988 in v2.5.1), a biased subset."),
    ("Topic clusters", "Research fields (treemap)", "fig_topic_landscape_treemap.png", "As above."),
    ("Financing functions & outcomes", "Second-opinion function labels", "fig_function_second_opinion_v2_2.png",
     "The 1 December file has no flag for studies whose function was set by a second opinion."),
]


def entry(f):
    k = f["file"]
    a = copy.get(k, {})
    e = {"file": k, "title": a.get("title") or f.get("title", ""),
         "caption": a.get("caption") or (f.get("caption") or "").strip(),
         "warning": a.get("warning") or f.get("warning", "")}
    assert (FIG / k).exists(), k
    return e


NOT_SHOWN = {r[2] for r in NOT_REDRAWN}
sections, hidden = [], []
for s in content["gallery"]:
    if s["title"] in HIDDEN_SECTIONS:
        continue  # their figures need the IHME workbooks and were not rebuilt
    figs = [entry(f) for f in s["figs"] if f["file"] not in HIDDEN_FIGS and f["file"] not in NOT_SHOWN]
    hidden += [dict(entry(f), section=s["title"]) for f in s["figs"] if f["file"] in HIDDEN_FIGS]
    if figs:
        sections.append({"title": s["title"], "blurb": s.get("blurb", ""), "figs": figs})
n_shown = sum(len(s["figs"]) for s in sections)
data = {"sections": sections, "hidden": hidden,
        "notRedrawn": [dict(zip(("section", "title", "file", "why"), r)) for r in NOT_REDRAWN]}
payload = json.dumps(data, ensure_ascii=False).replace("</", "<\\/")

html = (Path(__file__).with_name("gallery_page_dec1_template_v2.html").read_text(encoding="utf-8")
        .replace("__N_SHOWN__", str(n_shown))
        .replace("__N_NR__", str(len(NOT_REDRAWN)))
        .replace("__N_HIDDEN__", str(len(hidden)))
        .replace("__DATA__", payload))
(FIG / "index.html").write_text(html, encoding="utf-8")
print(f"{FIG / 'index.html'}: {len(sections)} sections, {n_shown} figures, {len(hidden)} hidden, "
      f"{len(NOT_REDRAWN)} not redrawn")
