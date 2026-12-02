"""Dataset -> figure tables for the December 2026 manuscript figures 2-5.

Figure 1 (study selection) is drawn from flow_counts.json, not from the dataset.

Run from the repository root:
    PYTHONIOENCODING=utf-8 python "manuscript figures Dec 1/calc_figure_tables.py" \
        --config "manuscript figures Dec 1/config_v2_5_test.json" \
        --sample-frac 0.05 --dummy-health-system --out "manuscript figures Dec 1/test_sample_output/tables"

Writes to --out:
    fig2_topic_lift.csv           function, topic, n_function_topic, n_function, n_topic, n_total, lift, rank
    fig3_objectives_by_function.csv function, objective, n, n_function, share
    fig4_kpis.json, fig4_map.csv  headline numbers; publications naming each country (iso3, country, n)
    fig5_function_by_system.csv   function, health_system_type, n, n_type, share
    meta.json                     dataset, sample, counts, flags (read by draw_figures.py)

Counting: a publication examining several functions, objectives or countries counts once in each.
"""
import argparse
import json
import sys
import zlib
from collections import Counter
from datetime import datetime, timezone
from pathlib import Path

import pandas as pd

sys.path.insert(0, str(Path(__file__).resolve().parent))
import ms_common as mc  # noqa: E402


def read_dataset(cfg, sample_frac, seed, nrows):
    path = mc.ROOT / cfg["dataset"]
    cols = {cfg["id_column"], cfg["include"]["column"], cfg["year_column"], cfg["functions"]["column"],
            cfg["topics"]["column"], cfg["objectives"]["column"], cfg["countries"]["column"],
            cfg["open_access"]["column"]}
    cols |= {e["column"] for e in cfg["functions"].get("extra_categories", [])}
    header = pd.read_csv(path, nrows=0).columns
    missing = sorted(c for c in cols if c not in header)
    if missing:
        sys.exit(f"Columns missing from {path.name}: {missing}. Fix the config.")
    parts = []
    reader = pd.read_csv(path, usecols=sorted(cols), dtype=str, chunksize=5000, nrows=nrows,
                         keep_default_na=True)
    for i, chunk in enumerate(reader):
        parts.append(chunk.sample(frac=sample_frac, random_state=seed + i) if sample_frac else chunk)
    df = pd.concat(parts, ignore_index=True)
    inc = cfg["include"]
    keep = df[inc["column"]].str.strip().str.lower().isin([str(v).lower() for v in inc["values"]])
    print(f"Read {len(df):,} rows from {path.name}"
          + (f" ({sample_frac:.0%} sample)" if sample_frac else "") + f"; {keep.sum():,} included.")
    return df[keep].reset_index(drop=True)


def function_lists(df, cfg):
    fc = cfg["functions"]
    fmap, unmapped = fc["map"], Counter()
    out = []
    for raw in df[fc["column"]]:
        labels = []
        for tok in mc.split_list(raw, fc["sep"]):
            if tok in fmap:
                if fmap[tok]:
                    labels.append(fmap[tok])
            else:
                unmapped[tok] += 1
        out.append(labels)
    for extra in fc.get("extra_categories", []):
        truthy = {str(v).lower() for v in extra["true_values"]}
        flags = df[extra["column"]].fillna("").str.strip().str.lower().isin(truthy)
        for labels, flag in zip(out, flags):
            if flag:
                labels.append(extra["label"])
    if unmapped:
        print(f"  functions: dropped unmapped values {dict(unmapped.most_common(10))}")
    return [sorted(set(x)) for x in out]


def objective_lists(df, cfg):
    oc = cfg["objectives"]
    omap, unmapped = oc["map"], Counter()
    out = []
    for raw in df[oc["column"]]:
        labels = set()
        for tok in mc.split_list(raw, oc["sep"]):
            if tok in omap:
                if omap[tok]:
                    labels.add(omap[tok])
            else:
                unmapped[tok] += 1
        out.append(labels)
    if unmapped:
        print(f"  objectives: values not counted as objectives {dict(unmapped.most_common(10))}")
    return out


def country_lists(df, cfg):
    cc = cfg["countries"]
    matcher = mc.CountryMatcher(extra_aliases=cc.get("extra_aliases"))
    matched, n_tokens = [], []
    for raw in df[cc["column"]]:
        toks = mc.split_list(raw, cc["sep"])
        hits = {m for m in (matcher.match(t) for t in toks) if m}
        matched.append(sorted(hits))
        n_tokens.append(len(toks))
    return matched, n_tokens


def fig2_topic_lift(funcs, topics, cfg):
    tc = cfg["topics"]
    labels = {}
    if tc.get("labels_csv"):
        lab = pd.read_csv(mc.ROOT / tc["labels_csv"], dtype=str)
        labels = dict(zip(lab["topic"], lab["label"]))
    n_total = len(topics)
    exclude = set(tc.get("exclude", []))
    n_topic = Counter(t for t in topics if isinstance(t, str) and t not in exclude)
    n_func = Counter(f for fl in funcs for f in fl)
    n_ft = Counter((f, t) for fl, t in zip(funcs, topics) if isinstance(t, str) and t not in exclude
                   for f in fl)
    rows = []
    for (f, t), n in n_ft.items():
        if n < tc["min_n"]:
            continue
        lift = (n / n_func[f]) / (n_topic[t] / n_total)
        rows.append({"function": f, "topic": t, "topic_label": labels.get(t, t), "n_function_topic": n,
                     "n_function": n_func[f], "n_topic": n_topic[t], "n_total": n_total, "lift": lift})
    out = pd.DataFrame(rows, columns=["function", "topic", "topic_label", "n_function_topic", "n_function",
                                      "n_topic", "n_total", "lift"])
    out = out.sort_values(["function", "lift"], ascending=[True, False])
    out["rank"] = out.groupby("function").cumcount() + 1
    return out[out["rank"] <= tc["top_k"]].reset_index(drop=True)


def fig3_objectives(funcs, objs, cfg):
    oc = cfg["objectives"]
    order = oc["order"] + [oc["means_only_label"]]
    rows = []
    for f in cfg["functions"]["order"]:
        idx = [i for i, fl in enumerate(funcs) if f in fl]
        if not idx:
            continue
        cnt = Counter(o for i in idx for o in objs[i])
        cnt[oc["means_only_label"]] = sum(1 for i in idx if not objs[i])
        for o in order:
            rows.append({"function": f, "objective": o, "n": cnt[o], "n_function": len(idx),
                         "share": cnt[o] / len(idx)})
    return pd.DataFrame(rows)


def fig4(df, countries, cfg):
    year = pd.to_numeric(df[cfg["year_column"]], errors="coerce")
    oa = df[cfg["open_access"]["column"]].fillna("").str.strip().str.lower()
    oa_true = oa.isin([str(v).lower() for v in cfg["open_access"]["true_values"]])
    oa_known = oa_true | oa.isin([str(v).lower() for v in cfg["open_access"]["false_values"]])
    by_c = Counter(c for cl in countries for c in cl)
    naming = sum(1 for cl in countries if cl)
    us = cfg["countries"]["us_iso3"]
    names = {iso: name for cl in countries for iso, name in cl}
    kpis = {
        "n_publications": int(len(df)),
        "year_min": int(year.min()), "year_max": int(year.max()),
        "recent_from": cfg["year_recent_from"],
        "share_recent": float((year >= cfg["year_recent_from"]).mean()),
        "n_countries": len(by_c),
        "n_naming_a_country": naming,
        "share_us_of_naming": (sum(1 for cl in countries if any(i == us for i, _ in cl)) / naming) if naming else 0.0,
        "n_oa_known": int(oa_known.sum()),
        "share_oa": float(oa_true.sum() / oa_known.sum()) if oa_known.sum() else 0.0,
    }
    mp = pd.DataFrame([{"iso3": iso, "country": names[(iso)], "n": n}
                       for (iso, _), n in by_c.items()]).sort_values("n", ascending=False)
    return kpis, mp


def fig5(funcs, countries, n_tokens, cfg, mapping):
    single = [i for i, (cl, nt) in enumerate(zip(countries, n_tokens)) if len(cl) == 1 and nt == 1]
    typed = [(i, mapping.get(countries[i][0][0])) for i in single]
    typed = [(i, t) for i, t in typed if t]
    n_type = Counter(t for _, t in typed)
    cnt = Counter((f, t) for i, t in typed for f in funcs[i])
    rows = [{"function": f, "health_system_type": t, "n": cnt[(f, t)], "n_type": n_type[t],
             "share": cnt[(f, t)] / n_type[t] if n_type[t] else 0.0}
            for f in cfg["functions"]["order"] for t in cfg["health_system"]["order"]]
    return pd.DataFrame(rows), len(single), len(typed)


def dummy_mapping(cfg):
    """TEST ONLY: assigns every country a health-system type arbitrarily (stable hash of iso3)."""
    types = cfg["health_system"]["order"]
    ref = json.loads((mc.ROOT / "docs" / "data" / "countries.json").read_text(encoding="utf-8"))
    return {c["iso3"]: (types[0] if c["iso3"] == cfg["countries"]["us_iso3"]
                        else types[1 + zlib.crc32(c["iso3"].encode()) % (len(types) - 1)]) for c in ref}


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--config", required=True)
    ap.add_argument("--out", required=True, help="folder for the figure tables")
    ap.add_argument("--sample-frac", type=float, default=None, help="e.g. 0.05 for a 5%% random sample")
    ap.add_argument("--nrows", type=int, default=None, help="read only the first N rows (quick tests)")
    ap.add_argument("--seed", type=int, default=2026)
    ap.add_argument("--min-topic-n", type=int, default=None, help="override topics.min_n (scale down for samples)")
    ap.add_argument("--health-system-map", default=None, help="CSV: iso3, health_system_type")
    ap.add_argument("--dummy-health-system", action="store_true", help="TEST ONLY: arbitrary types")
    a = ap.parse_args()

    cfg = mc.load_config(a.config)
    if a.min_topic_n is not None:
        cfg["topics"]["min_n"] = a.min_topic_n
    out = Path(a.out)
    out.mkdir(parents=True, exist_ok=True)

    df = read_dataset(cfg, a.sample_frac, a.seed, a.nrows)
    funcs = function_lists(df, cfg)
    objs = objective_lists(df, cfg)
    countries, n_tokens = country_lists(df, cfg)

    t2 = fig2_topic_lift(funcs, df[cfg["topics"]["column"]].tolist(), cfg)
    t2.to_csv(out / "fig2_topic_lift.csv", index=False)
    t3 = fig3_objectives(funcs, objs, cfg)
    t3.to_csv(out / "fig3_objectives_by_function.csv", index=False)
    kpis, mp = fig4(df, countries, cfg)
    (out / "fig4_kpis.json").write_text(json.dumps(kpis, indent=1), encoding="utf-8")
    mp.to_csv(out / "fig4_map.csv", index=False)

    hs_csv = a.health_system_map or cfg["health_system"].get("mapping_csv")
    mapping, n_single, n_typed = None, 0, 0
    if a.dummy_health_system:
        mapping = dummy_mapping(cfg)
        print("  fig5: DUMMY health-system types (test only)")
    elif hs_csv:
        m = pd.read_csv(mc.ROOT / hs_csv if not Path(hs_csv).is_absolute() else hs_csv, dtype=str)
        mapping = dict(zip(m["iso3"], m["health_system_type"]))
        bad = set(mapping.values()) - set(cfg["health_system"]["order"])
        if bad:
            sys.exit(f"Health-system types not in config order: {bad}")
    if mapping:
        t5, n_single, n_typed = fig5(funcs, countries, n_tokens, cfg, mapping)
        t5.to_csv(out / "fig5_function_by_system.csv", index=False)
    else:
        print("  fig5: skipped (no --health-system-map and no --dummy-health-system)")

    meta = {
        "generated_utc": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        "config": str(Path(a.config).name), "dataset": cfg["dataset"],
        "sample_frac": a.sample_frac, "nrows": a.nrows, "seed": a.seed,
        "n_publications": int(len(df)),
        "n_with_function": sum(1 for f in funcs if f),
        "topics_min_n": cfg["topics"]["min_n"], "topics_top_k": cfg["topics"]["top_k"],
        "fig5_n_single_country": n_single, "fig5_n_with_type": n_typed,
        "dummy_health_system": bool(a.dummy_health_system),
    }
    (out / "meta.json").write_text(json.dumps(meta, indent=1), encoding="utf-8")
    print(f"Tables written to {out}")


if __name__ == "__main__":
    main()
