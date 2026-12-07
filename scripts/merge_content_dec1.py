"""Carry the hand-edited text of docs/data/content.json (v2.5.1) over to the 1 December 2026 build.

Written 7 December 2026 for the move of the site to the HFF dataset of 1 December 2026. The full build
(build_data_dec1.py + the figure scripts) writes docs/data_dec1/content.json with build-generated text;
the live file holds text edited by hand afterwards (see DATA_GAPS_v2_5.md, "How to rebuild"). This
script does the three-way merge by rule:

  - hero, registries, section order, section blurbs: live (edited) text; "53,000" -> "50,000".
  - glance tiles: live labels, dec1 values (Countries studied: the 185 places on the map list, all
    named by at least one study; about 11 more places off the list are named by one or two studies).
  - funnel: dec1 (the v2.5.1 selection funnel does not describe the 1 December dataset).
  - each rebuilt gallery figure: title, caption and warning from the approved copy
    (scripts/copy/figure_copy_dec1.json), else the dec1 build; Kosovo notes say 2 studies (was 8);
    technical notes from TECH below: the live notes' wording with the 1 December numbers (from the
    dec1 build text, docs/dex_hff/plain_language_review/rendered_dec1/original_footnotes.json and
    docs/data_dec1/*.json). Colour wording follows the current figures (checked on the images).
  - figures not rebuilt (topic maps, research fields, second opinion, the five IHME sections): kept as
    they are; docs/app.js hides them.

Input:  docs/data/content.json (live, v2.5.1), docs/data_dec1/content_build.json (dec1 build output)
Output: docs/data_dec1/content.json
Run:    python scripts/merge_content_dec1.py   (from the repository root, PYTHONIOENCODING=utf-8)
"""
import copy
import json
import shutil
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DOCS = ROOT / "docs"
D1 = DOCS / "data_dec1"
BUILD = D1 / "content_build.json"
if not BUILD.exists():  # first run: keep the build output beside the merged file
    shutil.copyfile(D1 / "content.json", BUILD)
L = json.loads((DOCS / "data" / "content.json").read_text(encoding="utf-8"))
assert L["glance_tiles"][0]["value"] == "53,411", "docs/data/content.json is no longer the v2.5.1 file"
N = json.loads(BUILD.read_text(encoding="utf-8"))
COPY = json.loads((ROOT / "scripts" / "copy" / "figure_copy_dec1.json").read_text(encoding="utf-8"))
FOOT = json.loads((DOCS / "dex_hff" / "plain_language_review" / "rendered_dec1" / "original_footnotes.json")
                  .read_text(encoding="utf-8"))
DICT = json.loads((D1 / "dict.json").read_text(encoding="utf-8"))
nfig = {f["file"]: f for s in N["gallery"] for f in s["figs"]}

# --- numbers the dec1 build text doesn't spell out -------------------------------------------------
fn = json.loads((D1 / "function.json").read_text(encoding="utf-8"))
fn_n = Counter()
for s, g in set(zip(fn["s"], fn["g"])):
    fn_n[DICT["financing_function_grps"][g]] += 1
(f1, n1), (f2, n2) = fn_n.most_common(2)
f_last = fn_n.most_common()[-1][0]
geo = json.loads((D1 / "geo.json").read_text(encoding="utf-8"))
inc = Counter(DICT["levels"]["income"][i] for i in geo["i"] if i >= 0)
n_inc = sum(inc.values())
(i1, m1), (i2, m2) = inc.most_common(2)
n_design = len([v for v in DICT["levels"]["study_design"] if v != "Unclear"])
print(f"functions: {f1} {n1:,}, {f2} {n2:,}, last {f_last}; income pairs {n_inc:,}: {i1} {m1:,}, {i2} {m2:,}; "
      f"designs {n_design}")


def desc(k):
    return (nfig[k].get("caption") or "").strip()


def foot(k, i=0):
    return FOOT[k][i]


KOSOVO = ("Kosovo has 2 included studies but no comparable GBD 2023 DALY estimate, so it is excluded from this "
          "figure, which requires disease-burden data.")
SETTING = ("Countries are each study's setting: the country whose health system, programme, population or data "
           "the study analyses, as identified from its abstract.")
assert all(k in nfig for k in ("fig_map_authorship.png", "fig_funder_function_heatmap.png"))
assert "Haiti" in desc("fig_map_authorship.png") and "63% of National Social Science Fund" in desc(
    "fig_funder_function_heatmap.png")

TECH = {
    "fig_function_bar.png": [
        f"Studies by financing function — a study can carry more than one. {f1} leads at {n1:,} studies, "
        f"{n1 / n2:.1f}× {f2}'s {n2:,}; {f_last.lower()} trails furthest behind.",
        foot("fig_function_bar.png")],
    "fig_outcome_combined.png": nfig["fig_outcome_combined.png"].get("technical_notes"),
    "fig_function_outcome_themes.png": nfig["fig_function_outcome_themes.png"].get("technical_notes"),
    "fig_outcome_lollipop.png": [desc("fig_outcome_lollipop.png"), foot("fig_outcome_lollipop.png")],
    "fig_function_outcome_heatmap.png": [desc("fig_function_outcome_heatmap.png"),
                                         foot("fig_function_outcome_heatmap.png")],
    "fig_function_time_lines.png": [desc("fig_function_time_lines.png"), foot("fig_function_time_lines.png")],
    "fig_method_stream.png": [desc("fig_method_stream.png"), foot("fig_method_stream.png")],
    "fig_alluvial.png": [desc("fig_alluvial.png")],
    "fig_outcome_other_themes_v5.png": [
        desc("fig_outcome_other_themes_v5.png"),
        "Base: 23,693 “Means only” studies; a study can carry two themes. Themes come from the older “Other "
        "outcome” coding (outcome_other_theme), made against the earlier outcome domains. 11,131 studies (47%) "
        "have no theme and are not shown."],
    "fig_outcome_trend_v5.png": [desc("fig_outcome_trend_v5.png"), foot("fig_outcome_trend_v5.png")],
    "fig_theme_rank.png": [desc("fig_theme_rank.png"), foot("fig_theme_rank.png")],
    "fig_disease_circular.png": [
        desc("fig_disease_circular.png"),
        "Colour: share of study-country pairs in L&MICs, by each country's World Bank income group in the year "
        "the study was published."],
    "fig_disease_method.png": [desc("fig_disease_method.png"), foot("fig_disease_method.png")],
    "fig_funder_opportunity.png": [desc("fig_funder_opportunity.png")],
    "fig_transition.png": [desc("fig_transition.png"), foot("fig_transition.png")],
    "fig_funder_trajectory.png": [desc("fig_funder_trajectory.png"), foot("fig_funder_trajectory.png")],
    "fig_map_disease.png": [desc("fig_map_disease.png"), foot("fig_map_disease.png")],
    "fig_methods_characteristics.png": [
        desc("fig_methods_characteristics.png"),
        foot("fig_methods_characteristics.png"),
        f"Study design: the {n_design} categories come from the dataset's study_design field, coded from titles "
        "and abstracts by a language model that gave each study exactly one category. Some categories describe "
        "the research method (for example experimental or cross-sectional), others the focus of the study (for "
        "example policy and implementation, or provider payment systems). The figure shows them as two groups.",
        foot("fig_methods_characteristics.png", 2)],
    "fig_worldmap.png": [
        "Countries and territories are each study's setting: the place whose health system, programme, "
        "population or data the study analyses, as identified from its abstract.",
        "Studies examining each country or territory, per 10 million people (log scale), shown on a diverging "
        "red–blue scale. North America, Western Europe, Australia and the Gulf are studied far more intensively "
        "per capita than South Asia or sub-Saharan Africa — 50.3 studies per 10M people is the median.",
        "Base: 183 countries and territories with ≥1 study and population data, of the 185 on the map list. "
        "Grey = no study naming the place. Population: World Bank.",
        "Kosovo has 2 included studies but no comparable GBD 2023 DALY estimate. This map uses the country "
        "subset with disease-burden data, so Kosovo is omitted even though the displayed rate is based on "
        "population."],
    "fig_top_countries.png": [
        SETTING,
        "Top 20 countries by study count — a multi-country study is counted once per country it examines. "
        "United States of America leads with 16,562 study-country pairs, 5.0× China's 3,305.",
        "Base: 45,678 study-country pairs across 185 countries and territories."],
    "fig_income_bar.png": [
        SETTING,
        "Each study counts once for every country it examines (study–country pairs), grouped by that country's "
        f"World Bank income group in the study's publication year. {i1} accounts for {m1:,} pairs "
        f"({100 * m1 / n_inc:.1f}%), ahead of {i2.lower()} with {m2:,} ({100 * m2 / n_inc:.1f}%).",
        f"Base: {n_inc:,} study–country pairs; countries without an income group are excluded. The group comes "
        "from the dataset's publication-year field; gaps are filled from the World Bank's historical "
        "classification, else the current (FY2027) group."],
    "fig_map_growth.png": [
        "Share of a country's HFF studies published in 2018–2026, the later half of the window (global average "
        "62%). Green = more recent evidence base than average; brown = older. The share of recent studies is "
        "highest in the Gulf and parts of Africa; several Latin American and Eastern European countries still "
        "carry a majority pre-2018 evidence base.",
        foot("fig_map_growth.png")],
    "fig_map_method.png": [
        "The most common type of analysis among studies examining each country (countries examined by at least "
        "5 studies). Colour is the modal category. Quantitative is the modal type in 150 of 160 countries with "
        "enough studies to classify; qualitative leads in only 10."],
    "fig_glance_functions.html": [desc("fig_glance_functions.html")],
    "fig_map_bivariate.png": [
        desc("fig_map_bivariate.png"),
        "Burden: GBD 2023 all-cause DALYs (IHME), whole-country. Evidence: HFF studies naming the country. "
        "Robinson projection. 2 countries lack burden data (rendered grey).",
        KOSOVO],
    "fig_map_burden.png": [desc("fig_map_burden.png"), foot("fig_map_burden.png"), KOSOVO],
    "fig_map_deserts.png": [
        "Countries by number of HFF studies naming them, against the whole map of GBD 2023 burden. Red would mark "
        "a country that carries disease burden but has no HFF study; in this dataset every such country has at "
        "least one. 28 countries with GBD burden data are named by only 1–5 studies; Eritrea, Djibouti, "
        "Kiribati, Palau and Montenegro have the fewest.",
        KOSOVO],
    "fig_burden.png": [desc("fig_burden.png"), foot("fig_burden.png"), KOSOVO],
    "fig_deficit.png": [desc("fig_deficit.png"), foot("fig_deficit.png"), KOSOVO],
    "fig_injustice.png": [
        desc("fig_injustice.png"),
        foot("fig_injustice.png").replace(" Equatorial Guinea and Djibouti have burden data but no identified "
                                          "studies and are not plotted.", ""),
        KOSOVO],
    "fig_equity_time.png": [
        desc("fig_equity_time.png"), foot("fig_equity_time.png"),
        "Kosovo has 2 included studies but no comparable GBD 2023 DALY estimate. Its studies can contribute to "
        "the research shares where eligible, but Kosovo is absent from the disease-burden benchmark."],
    "fig_inequality.png": [desc("fig_inequality.png"), foot("fig_inequality.png"), KOSOVO],
    "fig_forest.png": [
        desc("fig_forest.png").replace("analysis, and Low income studies have", "analysis, and"),
        "Each point is the adjusted odds ratio with its 95% confidence interval in brackets; the horizontal lines "
        "show the same interval (Wald, from the model's standard errors: exp(β ± 1.96 SE)).",
        foot("fig_forest.png")],
    "fig_map_authorship.png": [desc("fig_map_authorship.png"), foot("fig_map_authorship.png")],
    "fig_authorship_pattern.png": [desc("fig_authorship_pattern.png"), foot("fig_authorship_pattern.png")],
    "fig_authorship_by_function.png": [desc("fig_authorship_by_function.png"), foot("fig_authorship_by_function.png")],
    "fig_authorship_outcome_heatmap.png": [desc("fig_authorship_outcome_heatmap.png"),
                                           foot("fig_authorship_outcome_heatmap.png")],
    "fig_collab_chord.png": [
        desc("fig_collab_chord.png"),
        "Author countries are grouped by their World Bank income group in the year each study was published."],
    "fig_funder_capacity.png": [desc("fig_funder_capacity.png"), foot("fig_funder_capacity.png"), KOSOVO],
    "fig_funder_types_v5.png": [desc("fig_funder_types_v5.png"), foot("fig_funder_types_v5.png")],
    "fig_funder_funders_treemap.png": [desc("fig_funder_funders_treemap.png"), foot("fig_funder_funders_treemap.png")],
    "fig_funder_function_heatmap.png": [
        "Each top funder's financing-function mix (share of that funder's studies with a financing function; a "
        "study can carry more than one function). 63% of National Social Science Fund of China's studies cover "
        "Pooling, its most concentrated pairing among the top 12 funders.",
        foot("fig_funder_function_heatmap.png")],
    "fig_funder_outcome_heatmap.png": [desc("fig_funder_outcome_heatmap.png"), foot("fig_funder_outcome_heatmap.png")],
    "fig_funder_trend.png": [desc("fig_funder_trend.png"), foot("fig_funder_trend.png")],
    "fig_funder_authorship_alluvial.png": [desc("fig_funder_authorship_alluvial.png"),
                                           foot("fig_funder_authorship_alluvial.png")],
    "fig_funder_scorecard.png": [
        "This is an exploratory proportional-share benchmark, not a validated recommendation about funding or an "
        "estimate of the number of studies required. " + desc("fig_funder_scorecard.png"),
        foot("fig_funder_scorecard.png"), KOSOVO],
    "fig_fcas_countries_v5.png": [
        desc("fig_fcas_countries_v5.png"),
        foot("fig_fcas_countries_v5.png").replace(" The 0 FCAS studies published in 2026 use the latest World Bank "
                                                  "list available.", "")],
    "fig_fcas_trend_v5.png": [desc("fig_fcas_trend_v5.png"), foot("fig_fcas_trend_v5.png")],
    "fig_outcome_by_context_v5.png": [desc("fig_outcome_by_context_v5.png"), foot("fig_outcome_by_context_v5.png")],
    "fig_map_oa_author_v5.png": [desc("fig_map_oa_author_v5.png"), foot("fig_map_oa_author_v5.png")],
    "fig_oa_trend_v5.png": [desc("fig_oa_trend_v5.png"), foot("fig_oa_trend_v5.png")],
    "fig_oa_author_income_v5.png": [desc("fig_oa_author_income_v5.png"), foot("fig_oa_author_income_v5.png")],
    "fig_oa_author_countries_v5.png": [desc("fig_oa_author_countries_v5.png"), foot("fig_oa_author_countries_v5.png")],
}

out = copy.deepcopy(L)
out["hero"] = [dict(h, text=h["text"].replace("more than 53,000", "more than 50,000")) for h in L["hero"]]
ntiles = {t["label"]: t for t in N["glance_tiles"]}
out["glance_tiles"] = [dict(t, value=ntiles[t["label"]]["value"]) for t in L["glance_tiles"]]
out["funnel"] = N["funnel"]

for sec in out["gallery"]:  # the research-field figures are hidden (not rebuilt)
    if sec["title"] == "Topic clusters":
        assert "research fields" in sec["blurb"], sec["blurb"]
        sec["blurb"] = "Explore the largest groups of studies on similar subjects, found from the text of their abstracts."

n_rebuilt = n_kept = 0
for sec in out["gallery"]:
    for f in sec["figs"]:
        k = f["file"]
        if k not in nfig:
            n_kept += 1
            continue
        c = COPY.get(k, {})
        f["title"] = c.get("title") or nfig[k]["title"]
        if k != "fig_glance_functions.html":  # the glance page keeps its live plain-language caption
            f["caption"] = (c.get("caption") or nfig[k]["caption"]).strip()
        w = c.get("warning") or nfig[k].get("warning") or ""
        live_w = f.get("warning") or ""
        if "Kosovo has 8" in live_w:
            w = live_w.replace("Kosovo has 8", "Kosovo has 2")
        f["warning"] = w
        assert k in TECH, k
        f["technical_notes"] = TECH[k]
        n_rebuilt += 1

for stale in ("53,411", "Kosovo has 8", "7,881"):
    for sec in out["gallery"]:
        for f in sec["figs"]:
            if f["file"] in nfig and stale in json.dumps(f, ensure_ascii=False):
                raise SystemExit(f"stale {stale!r} left in {f['file']}")
(D1 / "content.json").write_text(json.dumps(out, ensure_ascii=False), encoding="utf-8")
print(f"merged: {n_rebuilt} figures updated, {n_kept} kept as they were (not rebuilt) -> {D1 / 'content.json'}")
