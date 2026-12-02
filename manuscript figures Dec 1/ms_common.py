"""Shared helpers for the December 2026 manuscript figures (HF_manuscript_DEC-1-2026.docx).

Used by calc_figure_tables.py (dataset -> figure tables) and draw_figures.py (tables -> figures).
Column names, labels and category orders live in a config JSON (see config_v2_5_test.json), so a
new dataset version needs a new config, not new code.
"""
import json
import re
import textwrap
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent

# ---------------------------------------------------------------------------
# Style: matches the figures in HF_manuscript_DEC-1-2026.docx
# ---------------------------------------------------------------------------
FONT = "Arial"
INK = "#000000"          # titles, numbers in cells
TEXT = "#333333"         # axis labels
MUTED = "#808080"        # footnotes
GRID = "#E5E5E5"
BLUE = "#2B78D6"         # bars, top of the heat-map scale
HEAT = ["#FFFFFF", "#C9CFF2", "#2B78D6"]           # white -> lavender -> blue
MAP_SCALE = ["#A6C8F5", "#2E7FD9", "#0D2F66"]      # 1 -> 100 -> 10,000+ publications (log)
DPI = 300


def use_style():
    import matplotlib as mpl
    mpl.rcParams.update({
        "font.family": FONT,
        "font.size": 10,
        "text.color": TEXT,
        "axes.labelcolor": TEXT,
        "xtick.color": TEXT,
        "ytick.color": TEXT,
        "axes.edgecolor": GRID,
        "pdf.fonttype": 42,
        "svg.fonttype": "none",
    })


def heat_cmap():
    from matplotlib.colors import LinearSegmentedColormap
    return LinearSegmentedColormap.from_list("hff_heat", HEAT)


def map_cmap():
    from matplotlib.colors import LinearSegmentedColormap
    return LinearSegmentedColormap.from_list("hff_map", MAP_SCALE)


def wrap(s, width):
    return "\n".join(textwrap.wrap(str(s), width, break_long_words=False)) or str(s)


def truncate(s, n):
    s = str(s)
    return s if len(s) <= n else s[: n - 3].rstrip() + "..."


def fmt_lift(x):
    """2.5 -> '2.5x', 3.0 -> '3x' (as in manuscript Figure 2)."""
    r = round(float(x), 1)
    return (f"{r:.0f}" if r == int(r) else f"{r:.1f}") + "x"


def pct(x):
    return f"{round(100 * float(x)):.0f}%"


def stamp_test(fig, meta):
    """Red corner stamp on figures built from a sample or a dummy input."""
    notes = []
    if meta.get("sample_frac"):
        notes.append(f"SAMPLE TEST: {meta['sample_frac']:.0%} sample, n = {meta['n_publications']:,}")
    if meta.get("dummy_health_system"):
        notes.append("DUMMY health-system types")
    if notes:
        fig.text(0.995, 0.995, " | ".join(notes), ha="right", va="top", fontsize=7,
                 color="#C00000", fontweight="bold")


def save(fig, out_dir, name):
    out_dir = Path(out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)
    fig.savefig(out_dir / f"{name}.png", dpi=DPI, facecolor="white")
    fig.savefig(out_dir / f"{name}.pdf", facecolor="white")
    print(f"  wrote {out_dir / name}.png / .pdf")


# ---------------------------------------------------------------------------
# Config and list columns
# ---------------------------------------------------------------------------
def load_config(path):
    return json.loads(Path(path).read_text(encoding="utf-8"))


def split_list(value, sep):
    if value is None or (isinstance(value, float) and value != value):
        return []
    return [t.strip() for t in str(value).split(sep) if t.strip()]


# ---------------------------------------------------------------------------
# Countries: same matching as scripts/build_data_v2_5.py (countries.json + aliases)
# ---------------------------------------------------------------------------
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


def _norm(s):
    return re.sub(r"\s+", " ", str(s).strip().lower())


class CountryMatcher:
    """Matches a free-text country token to (iso3, name) using docs/data/countries.json."""

    def __init__(self, countries_json=ROOT / "docs" / "data" / "countries.json", extra_aliases=None):
        ref = json.loads(Path(countries_json).read_text(encoding="utf-8"))
        self.by_name = {c["country"]: c["iso3"] for c in ref}
        self.lookup = {_norm(n): n for n in self.by_name}
        self.aliases = {_norm(k): v for k, v in {**ALIASES, **(extra_aliases or {})}.items()}

    def match(self, token):
        key = _norm(token)
        name = self.aliases.get(key) or self.lookup.get(key)
        return (self.by_name[name], name) if name in self.by_name else None
