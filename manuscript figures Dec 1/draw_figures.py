"""Figure tables -> the five figures of HF_manuscript_DEC-1-2026.docx (PNG at 300 dpi and PDF).

    fig1_study_selection        from flow_counts.json (checked: each step adds up)
    fig2_topics_by_function     from fig2_topic_lift.csv
    fig3_objectives_by_function from fig3_objectives_by_function.csv
    fig4_at_a_glance            from fig4_kpis.json + fig4_map.csv (map drawn with plotly + kaleido)
    fig5_functions_by_system    from fig5_function_by_system.csv

Run from the repository root:
    PYTHONIOENCODING=utf-8 python "manuscript figures Dec 1/draw_figures.py" \
        --config "manuscript figures Dec 1/config_v2_5_test.json" \
        --tables "manuscript figures Dec 1/test_sample_output/tables" \
        --out "manuscript figures Dec 1/test_sample_output/figures"
Add --only fig2 fig4 to draw some of them.
"""
import argparse
import io
import json
import math
import sys
import textwrap
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
import matplotlib.ticker  # noqa: E402,F401
import numpy as np  # noqa: E402
import pandas as pd  # noqa: E402
from matplotlib.colors import LogNorm, Normalize  # noqa: E402
from matplotlib.patches import Rectangle  # noqa: E402

sys.path.insert(0, str(Path(__file__).resolve().parent))
import ms_common as mc  # noqa: E402


def footnote(fig, text, x=0.012, y=0.012, fontsize=6.8, width_in=None):
    width_in = width_in or fig.get_figwidth() * 0.97
    chars = int(width_in / (fontsize * 0.0068))
    fig.text(x, y, textwrap.fill(text, chars), ha="left", va="bottom", fontsize=fontsize, color=mc.MUTED,
             linespacing=1.35)


def title(fig, text, y=0.975, x=0.012, size=11.5):
    fig.text(x, y, text, ha="left", va="top", fontsize=size, fontweight="bold", color=mc.INK)


# ---------------------------------------------------------------------------
# Figure 1: study selection (flow diagram)
# ---------------------------------------------------------------------------
def check_flow(steps):
    problems, prev_main, removed = [], None, 0
    for s in steps:
        det = [d for d in s.get("details", []) if isinstance(d, list)]
        if det and sum(d[1] for d in det) != s["n"]:
            problems.append(f"'{s['label']}': details sum to {sum(d[1] for d in det):,}, not {s['n']:,}")
        if s["kind"] == "side":
            removed += s["n"]
        else:
            if prev_main is not None and prev_main - removed != s["n"]:
                problems.append(f"'{s['label']}': {prev_main:,} - {removed:,} removed = "
                                f"{prev_main - removed:,}, not {s['n']:,}")
            prev_main, removed = s["n"], 0
    return problems


def draw_fig1(flow, out):
    steps = flow["steps"]
    for p in check_flow(steps):
        print(f"  WARNING fig1: {p}")
    W, H = 10.0, 11.0
    fig = plt.figure(figsize=(W, H))
    ax = fig.add_axes([0, 0, 1, 1])
    ax.set_xlim(0, W)
    ax.set_ylim(H, 0)
    ax.axis("off")
    main_x, main_w = 1.77, 3.13
    side_x, side_w = 5.42, 2.93
    # Box height grows with its number of lines; gaps as in the manuscript (inches)
    lh, per_line, base = 0.125, 0.16, 0.12
    gaps = {("main", "side"): 0.12, ("side", "main"): 0.22, ("side", "side"): 0.45, ("main", "main"): 0.4}
    styles = {"main": ("white", "black"), "main_hl": ("#E8F0F8", "#2B6FCC"), "side": ("#F2F2F0", "black")}

    def box(x, y, w, s):
        lines = [(s["label"], "normal"), (f"n = {s['n']:,}", "bold")]
        for d in s.get("details", []):
            lines.append((f"{d[0]}: {d[1]:,}" if isinstance(d, list) else d, "detail"))
        h = base + per_line * len(lines)
        fill, edge = styles[s["kind"]]
        ax.add_patch(Rectangle((x, y), w, h, facecolor=fill, edgecolor=edge, linewidth=1.0))
        ty = y + (h - lh * (len(lines) - 1)) / 2
        for text, kind in lines:
            ax.text(x + w / 2, ty, text, ha="center", va="center", color=mc.INK, fontsize=7.3,
                    fontweight="bold" if kind == "bold" else "normal")
            ty += lh
        return h

    arrow = dict(arrowstyle="-|>", color="black", lw=1.0, mutation_scale=9, shrinkA=0, shrinkB=0)
    y = 0.03
    cx = main_x + main_w / 2
    last_main_bottom, prev = None, None
    for s in steps:
        kind = "side" if s["kind"] == "side" else "main"
        if prev:
            y += gaps[(prev, kind)]
        if kind == "side":
            h = box(side_x, y, side_w, s)
            ax.annotate("", xy=(side_x, y + h / 2), xytext=(cx, y + h / 2), arrowprops=arrow)
        else:
            if last_main_bottom is not None:
                ax.annotate("", xy=(cx, y), xytext=(cx, last_main_bottom), arrowprops=arrow)
            h = box(main_x, y, main_w, s)
            last_main_bottom = y + h
        y += h
        prev = kind
    if flow.get("footnote"):
        ax.text(0.0, y + 0.35, flow["footnote"], ha="left", va="top", fontsize=7.2, color=mc.MUTED)
    H = y + 0.55
    fig.set_size_inches(W, H)
    ax.set_ylim(H, 0)
    mc.save(fig, out, "fig1_study_selection")
    plt.close(fig)


# ---------------------------------------------------------------------------
# Figure 2: topics most characteristic of each financing function
# ---------------------------------------------------------------------------
def draw_fig2(t, cfg, meta, out):
    funcs = [f for f in cfg["functions"]["order"] if f in set(t["function"])]
    fig = plt.figure(figsize=(12, 9))
    title(fig, "Topics most characteristic of each financing function", y=0.985)
    xmax = max(20, 5 * math.ceil(t["lift"].max() / 5)) if len(t) else 20
    ncol = 3
    nrow = math.ceil(len(funcs) / ncol)
    left0, colw, axw = 0.14, 0.335, 0.16
    top, bottom = 0.90, 0.10
    rowh = (top - bottom) / max(nrow, 1)
    chars = cfg["topics"].get("label_chars", 36)
    k = cfg["topics"]["top_k"]
    for i, f in enumerate(funcs):
        r, c = divmod(i, ncol)
        ax = fig.add_axes([left0 + c * colw, top - (r + 1) * rowh + 0.05, axw, rowh - 0.085])
        d = t[t["function"] == f].sort_values("lift", ascending=False)
        ypos = np.arange(len(d))
        ax.barh(ypos, d["lift"], height=0.7, color=mc.BLUE, zorder=3)
        for yy, (_, row) in zip(ypos, d.iterrows()):
            ax.text(row["lift"] + xmax * 0.02, yy, f"{mc.fmt_lift(row['lift'])}  (n={row['n_function_topic']:,})",
                    va="center", ha="left", fontsize=6.8, color=mc.TEXT)
        ax.set_yticks(ypos, [mc.truncate(s, chars) for s in d["topic_label"]], fontsize=6.8)
        ax.set_ylim(max(k, len(d)) - 0.5, -0.6)
        ax.set_xlim(0, xmax)
        ax.set_xticks(range(0, xmax + 1, 5))
        ax.grid(axis="x", color=mc.GRID, lw=0.8, zorder=0)
        ax.tick_params(length=0)
        for sp in ax.spines.values():
            sp.set_visible(False)
        if r < nrow - 1:
            ax.set_xticklabels([])
        else:
            ax.tick_params(axis="x", labelsize=7.9)
        ax.set_title(mc.wrap(f, 28), loc="left", fontsize=7.9, fontweight="bold", color=mc.INK, pad=8)
    fig.text(0.5, 0.075, "Times more common among the function's publications than among all publications",
             ha="center", fontsize=8.6, color=mc.TEXT)
    footnote(fig, f"{cfg['topics']['method_note']} For each function, the {k} topics most over-represented, "
                  f"among topics with at least {meta['topics_min_n']} of its publications.", y=0.02)
    mc.stamp_test(fig, meta)
    mc.save(fig, out, "fig2_topics_by_function")
    plt.close(fig)


# ---------------------------------------------------------------------------
# Heat map helper (figures 3 and 5B)
# ---------------------------------------------------------------------------
def heat(ax, mat, row_labels, col_labels, col_wrap, label_size=8.6, cell_size=7.6, vmax=None):
    cmap = mc.heat_cmap()
    vmax = vmax or max(float(np.nanmax(mat)), 0.01)
    norm = Normalize(0, vmax)
    nr, nc = mat.shape
    for i in range(nr):
        for j in range(nc):
            ax.add_patch(Rectangle((j, i), 1, 1, facecolor=cmap(norm(mat[i, j])), edgecolor="white", lw=2.5))
            ax.text(j + 0.5, i + 0.5, mc.pct(mat[i, j]), ha="center", va="center", fontsize=cell_size,
                    color=mc.INK)
    ax.set_xlim(0, nc)
    ax.set_ylim(nr, 0)
    ax.set_yticks(np.arange(nr) + 0.5, row_labels, fontsize=label_size)
    ax.set_xticks(np.arange(nc) + 0.5, [mc.wrap(c, col_wrap) for c in col_labels], fontsize=label_size - 1)
    ax.xaxis.tick_top()
    ax.tick_params(length=0)
    for sp in ax.spines.values():
        sp.set_visible(False)
    return cmap, norm


def colorbar(fig, rect, cmap, norm):
    cax = fig.add_axes(rect)
    cb = fig.colorbar(plt.cm.ScalarMappable(norm=norm, cmap=cmap), cax=cax)
    cb.outline.set_visible(False)
    ticks = [v for v in np.arange(0, 1.01, 0.2) if v <= norm.vmax]
    cb.set_ticks(ticks, labels=[mc.pct(v) for v in ticks], fontsize=7.9)
    cax.tick_params(length=0)


# ---------------------------------------------------------------------------
# Figure 3: health-system objectives measured within each financing function
# ---------------------------------------------------------------------------
def draw_fig3(t, cfg, meta, out):
    oc = cfg["objectives"]
    rows = oc["order"] + [oc["means_only_label"]]
    cols = [f for f in cfg["functions"]["order"] if f in set(t["function"])]
    mat = t.pivot(index="objective", columns="function", values="share").reindex(index=rows, columns=cols)
    mat = mat.fillna(0).to_numpy()
    fig = plt.figure(figsize=(10, 6.5))
    title(fig, "Health-system objectives measured within each financing function", y=0.985)
    ax = fig.add_axes([0.19, 0.115, 0.735, 0.71])
    cmap, norm = heat(ax, mat, rows, cols, col_wrap=13, label_size=8.3, cell_size=6.8)
    colorbar(fig, [0.945, 0.43, 0.012, 0.11], cmap, norm)
    footnote(fig, "Share of the publications examining each function that measure each objective as a result. "
                  "A publication can measure several objectives and examine several functions. "
                  f"‘{oc['means_only_label']}’: the publication measures none of the objectives and "
                  "reports means, such as spending levels, prices, enrolment or how a mechanism operates. "
                  f"{oc['classification_note']}", y=0.015, fontsize=6.5)
    mc.stamp_test(fig, meta)
    mc.save(fig, out, "fig3_objectives_by_function")
    plt.close(fig)


# ---------------------------------------------------------------------------
# Figure 4: health financing research at a glance (tiles + world map)
# ---------------------------------------------------------------------------
def render_map_png(mp, vmax, width_px=2600, height_px=1350):
    import plotly.graph_objects as go
    cmap = mc.map_cmap()
    scale = [[i / 10, matplotlib.colors.to_hex(cmap(i / 10))] for i in range(11)]
    z = np.log10(mp["n"].clip(lower=1))
    fig = go.Figure(go.Choropleth(locations=mp["iso3"], z=z, zmin=0, zmax=math.log10(vmax),
                                  colorscale=scale, showscale=False, marker_line_color="white",
                                  marker_line_width=0.4))
    fig.update_geos(projection_type="miller", showframe=False, showcoastlines=False,
                    showcountries=True, countrycolor="white", showland=True, landcolor="white",
                    showocean=False, showlakes=False, lataxis_range=[-56, 84], lonaxis_range=[-170, 190],
                    bgcolor="white")
    fig.update_layout(width=width_px, height=height_px, margin=dict(l=0, r=0, t=0, b=0),
                      paper_bgcolor="white")
    return fig.to_image(format="png", width=width_px, height=height_px, scale=1)


def draw_fig4(kpis, mp, meta, out):
    fig = plt.figure(figsize=(10, 8))
    title(fig, "Health financing research at a glance", y=0.985, x=0.018)
    y0, y1 = kpis["year_min"], kpis["year_max"]
    tiles = [
        (f"{kpis['n_publications']:,}", f"publications, {y0}-{y1}"),
        (mc.pct(kpis["share_recent"]), f"published from {kpis['recent_from']}"),
        (f"{kpis['n_countries']:,}", "countries or territories studied"),
        (mc.pct(kpis["share_us_of_naming"]), "of publications naming a country study the United States"),
        (mc.pct(kpis["share_oa"]), "open access"),
    ]
    for i, (big, small) in enumerate(tiles):
        x = 0.018 + i * 0.196
        fig.text(x, 0.92, big, ha="left", va="top", fontsize=26.5, fontweight="bold", color=mc.INK)
        fig.text(x, 0.845, mc.wrap(small, 32), ha="left", va="top", fontsize=7.9, color=mc.TEXT, linespacing=1.4)
    vmax = max(int(mp["n"].max()), 10) if len(mp) else 10
    cax = fig.add_axes([0.024, 0.72, 0.365, 0.011])
    cb = fig.colorbar(plt.cm.ScalarMappable(norm=LogNorm(1, vmax), cmap=mc.map_cmap()), cax=cax,
                      orientation="horizontal")
    cb.outline.set_visible(False)
    ticks = [v for v in (1, 10, 100, 1000, 10000, 100000) if v <= vmax][::2]
    cb.set_ticks(ticks, labels=[f"{v:,}" for v in ticks], fontsize=7.2)
    cb.ax.minorticks_off()
    cax.tick_params(length=0, pad=6)
    fig.text(0.024, 0.745, "Publications naming the country (log scale)", ha="left", va="bottom", fontsize=8.3,
             color=mc.TEXT)
    if len(mp):
        img = plt.imread(io.BytesIO(render_map_png(mp, vmax)), format="png")
        ax = fig.add_axes([0.14, 0.12, 0.72, 0.52])
        ax.imshow(img)
        ax.axis("off")
    footnote(fig, f"Publications {y0}-{y1} ({y1} incomplete). Map: publications naming each country; a publication "
                  "naming several countries counts in each. White: no publication. Open access: share of the "
                  f"{kpis['n_oa_known']:,} publications with a known status (OpenAlex).", y=0.015, x=0.024,
             fontsize=6.8)
    mc.stamp_test(fig, meta)
    mc.save(fig, out, "fig4_at_a_glance")
    plt.close(fig)


# ---------------------------------------------------------------------------
# Figure 5: financing functions studied, by health-system type of the country studied
# ---------------------------------------------------------------------------
def draw_fig5(t, cfg, meta, out):
    hs = cfg["health_system"]
    types, colors = hs["order"], hs["colors"]
    counts = t.pivot(index="function", columns="health_system_type", values="n").reindex(columns=types).fillna(0)
    counts = counts[counts.sum(axis=1) > 0]
    order = counts.sum(axis=1).sort_values(ascending=False).index.tolist()
    counts = counts.loc[order]
    share = t.pivot(index="function", columns="health_system_type", values="share").reindex(
        index=order, columns=types).fillna(0)

    fig = plt.figure(figsize=(12, 6))
    title(fig, "Financing functions studied, by health-system type of the country studied", y=0.985, x=0.02)
    ax = fig.add_axes([0.157, 0.27, 0.405, 0.565])
    fig.text(0.02, 0.935, "A  Publications, by health-system type of the country studied", fontsize=9.7,
             fontweight="bold", color=mc.INK, va="top")
    ypos = np.arange(len(order))
    left = np.zeros(len(order))
    for tp, col in zip(types, colors):
        vals = counts[tp].to_numpy()
        ax.barh(ypos, vals, left=left, height=0.72, color=col, label=mc.wrap(tp, 24), zorder=3)
        left += vals
    xmax = left.max() if len(left) else 1
    for yy, tot in zip(ypos, left):
        ax.text(tot + xmax * 0.01, yy, f"{int(tot):,}", va="center", fontsize=7.9, color=mc.TEXT)
    ax.set_yticks(ypos, order, fontsize=8.6)
    ax.set_ylim(len(order) - 0.5, -0.6)
    ax.set_xlim(0, xmax * 1.12)
    ax.xaxis.set_major_formatter(matplotlib.ticker.FuncFormatter(lambda v, _: f"{int(v):,}"))
    ax.tick_params(axis="x", labelsize=7.9, length=0)
    ax.tick_params(axis="y", length=0)
    ax.grid(axis="x", color=mc.GRID, lw=0.8, zorder=0)
    for sp in ax.spines.values():
        sp.set_visible(False)
    ax.set_xlabel("Single-country publications", fontsize=8.6, labelpad=6)
    ax.legend(loc="upper left", bbox_to_anchor=(0.0, -0.15), ncol=3, frameon=False, fontsize=8.6,
              handlelength=1.0, handleheight=2.0, columnspacing=1.2, labelspacing=0.5)

    fig.text(0.625, 0.935, "B  Share of each type's publications", fontsize=9.7, fontweight="bold",
             color=mc.INK, va="top")
    bx = fig.add_axes([0.635, 0.265, 0.34, 0.555])
    heat(bx, share.to_numpy(), order, types, col_wrap=18, label_size=8.3, cell_size=7.6)
    bx.set_yticks([])
    footnote(fig, f"Base: {meta['fig5_n_with_type']:,} publications on one country with a WeSIS health-system type "
                  "(current classification). A publication can examine several functions, so bars in A count each "
                  "function it examines and shares in B do not sum to one."
                  + (" Cash transfers and vouchers are a separate category outside the eight functions."
                     if "Cash transfers and vouchers" in order else ""), y=0.012, x=0.02, fontsize=6.8)
    mc.stamp_test(fig, meta)
    mc.save(fig, out, "fig5_functions_by_system")
    plt.close(fig)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--config", required=True)
    ap.add_argument("--tables", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--flow", default=str(Path(__file__).resolve().parent / "flow_counts.json"))
    ap.add_argument("--only", nargs="*", default=None, help="e.g. fig1 fig4")
    a = ap.parse_args()
    mc.use_style()
    cfg = mc.load_config(a.config)
    tables = Path(a.tables)
    meta = json.loads((tables / "meta.json").read_text(encoding="utf-8")) if (tables / "meta.json").exists() else {}
    want = set(a.only or ["fig1", "fig2", "fig3", "fig4", "fig5"])

    if "fig1" in want:
        draw_fig1(json.loads(Path(a.flow).read_text(encoding="utf-8")), a.out)
    if "fig2" in want:
        draw_fig2(pd.read_csv(tables / "fig2_topic_lift.csv"), cfg, meta, a.out)
    if "fig3" in want:
        draw_fig3(pd.read_csv(tables / "fig3_objectives_by_function.csv"), cfg, meta, a.out)
    if "fig4" in want:
        kpis = json.loads((tables / "fig4_kpis.json").read_text(encoding="utf-8"))
        draw_fig4(kpis, pd.read_csv(tables / "fig4_map.csv", keep_default_na=False), meta, a.out)
    if "fig5" in want:
        p = tables / "fig5_function_by_system.csv"
        if p.exists():
            draw_fig5(pd.read_csv(p), cfg, meta, a.out)
        else:
            print("  fig5: no table (calc_figure_tables.py needs --health-system-map); skipped")


if __name__ == "__main__":
    main()
