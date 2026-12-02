// Cache-busting build token — bump alongside index.html's ?v= query string
// whenever app.js or the data files change.
const BUILD = "2026-11-04b";

const CODED_COLS = ["study_design", "type_of_analysis", "data_type", "data_source",
  "unit_of_observation", "geo_scope", "era"];
const UNCLEAR_FOOTNOTE = '"Unclear" indicates that the available record did not provide sufficient information to classify the study confidently.';
// Figures whose image already explains "Unclear", so the page doesn't repeat it.
const FIGURES_WITH_OWN_UNCLEAR_NOTE = new Set(["fig_methods_characteristics.png", "fig_functions_outcomes.png"]);
const UNCLEAR_FOOTNOTE_SECTIONS = new Set([
  "Financing functions & outcomes",
  "Methods & data"
]);
const OTHER_OUTCOME_NOTE = 'The largest themes within "Other" are service use, access and coverage (8,189); spending, prices and funding (4,418); stakeholder views and implementation experience (2,577); adequacy of financing (1,913); and insurance markets and enrolment (1,842).';
const OTHER_OUTCOME_NOTE_FIGURES = new Set([
  "fig_outcome_bar.png",
  "fig_outcome_lollipop.png",
  "fig_outcome_combined.png",
  "fig_function_outcome_heatmap.png",
  "fig_function_outcome_themes.png"
]);
// These figures draw the "Other" themes themselves, so they skip OTHER_OUTCOME_NOTE.
const FIGURES_WITH_OTHER_THEMES = new Set(["fig_outcome_combined.png", "fig_function_outcome_themes.png"]);
// Plain-language note on why the main "Other" themes don't belong to a named outcome
// domain. Shown under the outcome-domain and "Other" themes figures. Counts match
// fig_outcome_other_themes_v5.png (fcas_outcomes_v5.json "other_themes").
const OTHER_OUTCOME_EXPLAINER = {
  title: 'Why are these outcomes "Other"?',
  intro: 'A study\'s outcome is coded "Other" when the study clearly says what it measured, but that outcome does '
    + 'not fit the definition of any of the eight outcome domains. Several "Other" themes sound close to a named '
    + 'domain. What decides it is what the study actually measured:',
  items: [
    { theme: "Service use, access and coverage", n: "8,189", near: "Equitable distribution",
      why: "These studies report how many people use services or are covered. They count as equitable distribution "
        + "only when they compare groups (for example richer and poorer, or rural and urban) or use a measure of "
        + "inequality. Without that comparison, they are \"Other\"." },
    { theme: "Levels, trends and drivers of spending, prices or funding", n: "4,418",
      near: "Efficiency or Financial protection",
      why: "Describing how much is spent, or why spending changes, is neither. Efficiency needs spending set against "
        + "what it produces; financial protection needs evidence of financial hardship for households, such as "
        + "catastrophic out-of-pocket payments." },
    { theme: "Stakeholder perceptions and implementation experience", n: "2,577",
      near: "Quality of service provision or Responsiveness",
      why: "These studies report what health workers, managers or policymakers think, for example health workers' "
        + "views on how pay-for-performance affects quality of care. Quality itself was not measured, so the "
        + "outcome is their views. Responsiveness covers the experience of people using services, not providers." },
    { theme: "Adequacy or sufficiency of financing", n: "1,913", near: "Efficiency",
      why: "These studies ask whether there is enough money, not how well money is turned into services or health." },
    { theme: "Insurance markets and enrolment behaviour", n: "1,842", near: "Financial protection",
      why: "Who enrols in insurance, or how insurance markets behave, does not by itself show whether people were "
        + "protected from financial hardship." }
  ],
  outro: '6,827 studies classified as "Other" could not be assigned a theme. Technical notes explain how the themes were identified.'
};
const OUTCOME_CATEGORY_NOTE ='"Other" indicates an identifiable outcome that falls outside the predefined outcome categories; "Unclear" indicates that the available record did not provide sufficient information to classify the study confidently.';

const OVERVIEW_TILE_COPY = {
  "Records analysed": { label: "Studies captured in the map", sub: null },
  "Years covered": { label: "Publication years covered", sub: null },
  "Countries studied": { label: "Countries and territories covered by studies", sub: "Named by at least one study; 184 are shown on the map" },
  "Financing functions coded": {
    label: "Health financing functions covered",
    sub: "8 WHO outcome domains mapped",
    help: true
  },
  "Quantitative analysis": { label: "Studies using quantitative analysis", sub: null },
  "Has a recovered DOI": { label: "Studies with a publication link", sub: "DOI or URL available" },
  "Studies with DOI/URL": { label: "Studies with a publication link", sub: "DOI or URL available" },
  "Single-country studies": { label: "Studies focused on one country", sub: null }
};

// HTML-escapes a string for HTML sinks. Plotly renders hover `text` and
// hovertemplate output as HTML, so every data-derived string concatenated into
// hover text must pass through esc() first.
export function esc(s) {
  return String(s)
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;")
    .replace(/'/g, "&#39;");
}

// R-compatible round(x, digits) — half-to-even resolved on the EXACT binary
// value of the double, matching R >= 4.0.0 (DATA_CONTRACT.md §12). x is
// decomposed exactly into sign * m * 2^e from its IEEE-754 bits; |x| * 10^d is
// kept as the exact BigInt rational num/den; the half-to-even integer
// q = round(num/den) is computed with no floating-point error at all; the
// result is the correctly-rounded double q / 10^d.
// Proofs (verified against R 4.4.1): round(2.675, 2) = 2.67 (the stored double
// is BELOW the midpoint), round(0.125, 2) = 0.12 (exact in binary, tie -> even),
// round(0.135, 2) = 0.14 (the stored double is ABOVE the midpoint).
export function rRound(x, digits = 0) {
  if (x == null || !isFinite(x)) return x;
  if (x === 0) return x;
  const d = Math.trunc(digits);

  const dv = new DataView(new ArrayBuffer(8));
  dv.setFloat64(0, x);
  const hi = dv.getUint32(0), lo = dv.getUint32(4);
  const negative = (hi >>> 31) === 1;
  const biasedExp = (hi >>> 20) & 0x7ff;
  const frac = (BigInt(hi & 0xfffff) << 32n) | BigInt(lo >>> 0);
  let m, e;
  if (biasedExp === 0) {
    m = frac; e = -1074;                                  // subnormal
  } else {
    m = (1n << 52n) | frac; e = biasedExp - 1023 - 52;    // normal: |x| = m * 2^e
  }

  // num/den = |x| * 10^d, exact
  let num = m, den = 1n;
  if (d >= 0) num *= 10n ** BigInt(d); else den *= 10n ** BigInt(-d);
  if (e >= 0) num *= 2n ** BigInt(e); else den *= 2n ** BigInt(-e);

  // half-to-even quotient
  let q = num / den;
  const twice = (num % den) * 2n;
  if (twice > den || (twice === den && q % 2n === 1n)) q += 1n;
  if (negative) q = -q;

  return Number(q) / Math.pow(10, d);
}

export function fmtNum(x) {
  if (x == null) return "";
  return Number(x).toLocaleString("en-US");
}

function num(v) {
  return (typeof v === "number" && isFinite(v)) ? v : null;
}

function ratio(n, d) {
  const dd = num(d);
  return (dd != null && dd > 0) ? n / dd : null;
}

function sortedYearObj(map) {
  const out = {};
  for (const y of [...map.keys()].sort((a, b) => a - b)) out[y] = map.get(y);
  return out;
}

// Builds the ordered label→column registries (DATA_CONTRACT.md §15.6) from
// content.json. Map preserves insertion order, so selector/legend order is the
// content.json array order. Replaces the previously hardcoded TREND_VARS /
// COMP_VARS / STACK_VARS / MAP_METRICS / SCAT_X / SCAT_Y / SIGNAL_METRICS.
export function buildRegistries(content) {
  if (!content || !content.registries) {
    throw new Error("buildRegistries: content.json with .registries is required");
  }
  const r = content.registries;
  const toMap = arr => new Map(arr.map(o => [o.label, o.column]));
  return {
    TREND_VARS: toMap(r.trend_vars),
    COMP_VARS: toMap(r.comp_vars),
    STACK_VARS: toMap(r.stack_vars),
    MAP_METRICS: toMap(r.map_metrics),
    SCAT_X: toMap(r.scat_x),
    SCAT_Y: toMap(r.scat_y),
    SIGNAL_METRICS: r.signal_metrics.slice()
  };
}

export function loadData({ dict, studies, geo, func, outcome, countries, content }) {
  const levels = dict.levels;
  const codeOf = {};
  for (const col of CODED_COLS) {
    codeOf[col] = new Map(levels[col].map((lab, i) => [lab, i]));
  }
  const pal = dict.meta.pal_inc;
  const palInc = {};
  if (Array.isArray(pal)) dict.meta.inc_lv.forEach((lv, i) => { palInc[lv] = pal[i]; });
  else Object.assign(palInc, pal);
  // Softer income colours, shared with the Country landscape.
  Object.assign(palInc, LANDSCAPE_INCOME_COLORS);
  const functionSets = dict.financing_function_grps.map(() => new Set());
  for (let i = 0; i < func.s.length; i++) functionSets[func.g[i]].add(func.s[i]);
  const outcomeSets = dict.outcome_domain_grps.map(() => new Set());
  for (let i = 0; i < outcome.s.length; i++) outcomeSets[outcome.g[i]].add(outcome.s[i]);
  return {
    dict, levels, studies, geo, function: func, outcome, countries,
    content,
    registries: buildRegistries(content),
    nStudies: studies.id.length,
    codeOf,
    palInc,
    incLv: dict.meta.inc_lv.slice(),
    incOrder: dict.meta.inc_lv.slice().reverse(),
    incomeOf: countries.map(r => r.income),
    // Income group of each geo row (study-country pair) in the publication year (geo.json "i",
    // an index into levels.income; built by build_data_v2_2.py). Countries themselves keep
    // their current group (incomeOf), e.g. in country profiles and peer comparisons.
    geoIncome: geo.i ? geo.i.map(k => (k >= 0 ? levels.income[k] : null)) : null,
    // WHO region (who_region); un_region (UN M49) is kept in countries.json, archived.
    regionOf: countries.map(r => r.who_region),
    function_grps: dict.financing_function_grps,
    outcome_grps: dict.outcome_domain_grps,
    functionSets,
    outcomeSets,
    years: dict.years
  };
}

export function normalizeFilter(filt, db) {
  const f = filt || {};
  const one = v => Array.isArray(v) ? (v.length ? v[0] : "All") : (v == null ? "All" : v);
  const arr = v => Array.isArray(v) ? v : (v == null ? [] : [v]);
  return {
    years: f.years ? [f.years[0], f.years[1]] : (db ? db.years.slice() : [2010, 2026]),
    income: arr(f.income),
    region: arr(f.region),
    function: arr(f.function),
    outcome: arr(f.outcome),
    design: arr(f.design),
    funder: arr(f.funder),
    language: arr(f.language),
    analysis: one(f.analysis),
    datatype: one(f.datatype),
    datasource: one(f.datasource),
    scope: one(f.scope)
  };
}

export function applyFilters(db, filt) {
  const f = normalizeFilter(filt, db);
  const st = db.studies;
  const n = db.nStudies;
  const [lo, hi] = f.years;
  const base = new Uint8Array(n);

  const designCodes = f.design.length
    ? new Set(f.design.map(l => db.codeOf.study_design.get(l))) : null;
  const analysisCode = f.analysis !== "All" ? db.codeOf.type_of_analysis.get(f.analysis) : null;
  const datatypeCode = f.datatype !== "All" ? db.codeOf.data_type.get(f.datatype) : null;
  const datasourceCode = f.datasource !== "All" ? db.codeOf.data_source.get(f.datasource) : null;
  const scopeCode = f.scope !== "All" ? db.codeOf.geo_scope.get(f.scope) : null;
  // Funder and language come from data/study_filters.json (db.studyFilters).
  const sf = db.studyFilters;
  const funderIdx = sf && f.funder.length
    ? new Set(f.funder.map(name => sf.funders.indexOf(name))) : null;
  const languageIdx = sf && f.language.length
    ? new Set(f.language.map(name => sf.languages.indexOf(name))) : null;
  let funcSet = null;
  if (f.function.length) {
    funcSet = new Set();
    for (const g of f.function) {
      const gi = db.function_grps.indexOf(g);
      if (gi >= 0) for (const s of db.functionSets[gi]) funcSet.add(s);
    }
  }
  let outcomeSet = null;
  if (f.outcome.length) {
    outcomeSet = new Set();
    for (const g of f.outcome) {
      const gi = db.outcome_grps.indexOf(g);
      if (gi >= 0) for (const s of db.outcomeSets[gi]) outcomeSet.add(s);
    }
  }

  for (let s = 0; s < n; s++) {
    const y = st.year[s];
    if (y < lo || y > hi) continue;
    if (designCodes && !designCodes.has(st.study_design[s])) continue;
    if (analysisCode !== null && st.type_of_analysis[s] !== analysisCode) continue;
    if (datatypeCode !== null && st.data_type[s] !== datatypeCode) continue;
    if (datasourceCode !== null && st.data_source[s] !== datasourceCode) continue;
    if (scopeCode !== null && st.geo_scope[s] !== scopeCode) continue;
    if (funcSet && !funcSet.has(s)) continue;
    if (outcomeSet && !outcomeSet.has(s)) continue;
    if (funderIdx && !sf.funder[s].some(i => funderIdx.has(i))) continue;
    if (languageIdx && !languageIdx.has(sf.language[s])) continue;
    base[s] = 1;
  }

  const g = db.geo;
  const incSet = f.income.length ? new Set(f.income) : null;
  const regSet = f.region.length ? new Set(f.region) : null;
  const countryFilterActive = !!(incSet || regSet);
  const geoRows = [];
  const geoStudySet = countryFilterActive ? new Set() : null;
  for (let i = 0; i < g.s.length; i++) {
    const s = g.s[i];
    if (!base[s]) continue;
    const c = g.c[i];
    if (incSet && !incSet.has(db.geoIncome ? db.geoIncome[i] : db.incomeOf[c])) continue;
    if (regSet) {
      const r = db.regionOf[c];
      if (r == null || !regSet.has(r)) continue;
    }
    geoRows.push(i);
    if (geoStudySet) geoStudySet.add(s);
  }

  const studies = [];
  const mask = new Uint8Array(n);
  for (let s = 0; s < n; s++) {
    if (!base[s]) continue;
    if (geoStudySet && !geoStudySet.has(s)) continue;
    studies.push(s);
    mask[s] = 1;
  }

  const counts = new Int32Array(db.countries.length);
  for (const i of geoRows) counts[g.c[i]]++;
  const present = [];
  const rest = [];
  for (let c = 0; c < db.countries.length; c++) {
    if (counts[c] > 0) present.push(c); else rest.push(c);
  }
  present.sort((a, b) => db.countries[a].iso3 < db.countries[b].iso3 ? -1
    : db.countries[a].iso3 > db.countries[b].iso3 ? 1 : 0);
  const byCountry = present.concat(rest).map(c => {
    const r = db.countries[c];
    const dalys = num(r.dalys);
    const spend = num(r.total_spend_bn);
    const pop = num(r.pop);
    return {
      c,
      iso3: r.iso3,
      country: r.country,
      income: r.income,
      un_region: r.un_region,
      who_region: r.who_region,
      pop: pop,
      dalys: dalys,
      total_spend_bn: spend,
      studies: counts[c],
      per100k: ratio(counts[c], dalys == null ? null : dalys / 1e5),
      per_bn: ratio(counts[c], spend),
      per_million: ratio(counts[c], pop == null ? null : pop / 1e6),
      spend_per_capita: (spend != null && pop) ? (spend * 1e9) / pop : null
    };
  });

  return { filt: f, mask, studies, geoRows, byCountry };
}

export function valueBoxes(db, flt) {
  const n = flt.studies.length;
  const cs = new Set();
  for (const i of flt.geoRows) cs.add(db.geo.c[i]);
  const qCode = db.codeOf.type_of_analysis.get("Quantitative");
  let q = 0, doi = 0, link = 0;
  for (const s of flt.studies) {
    if (db.studies.type_of_analysis[s] === qCode) q++;
    if (db.studies.has_doi[s] === 1) doi++;
    if (db.studies.has_publication_link[s] === 1) link++;
  }
  return {
    v_studies: n,
    v_countries: cs.size,
    v_quant_pct: n ? rRound(100 * q / n) : null,
    v_doi_pct: n ? rRound(100 * doi / n) : null,
    v_link_pct: n ? rRound(100 * link / n) : null
  };
}

export function trendSeries(db, flt, varName) {
  if (varName === "none") {
    const counts = new Map();
    for (const s of flt.studies) {
      const y = db.studies.year[s];
      counts.set(y, (counts.get(y) || 0) + 1);
    }
    return sortedYearObj(counts);
  }
  const isGeo = varName === "income" || varName === "who_region" || varName === "un_region";
  const grp = grpDim(db, varName);
  const counts = new Map();
  const bump = (y, cat) => {
    let m = counts.get(y);
    if (!m) { m = new Map(); counts.set(y, m); }
    m.set(cat, (m.get(cat) || 0) + 1);
  };
  if (isGeo) {
    const seen = new Set();
    for (const i of flt.geoRows) {
      const s = db.geo.s[i], y = db.geo.y[i], c = db.geo.c[i];
      const cat = varName === "income" ? (db.geoIncome ? db.geoIncome[i] : db.incomeOf[c]) : db.regionOf[c];
      if (cat == null) continue;
      const key = s + "|" + y + "|" + cat;
      if (seen.has(key)) continue;
      seen.add(key);
      bump(y, cat);
    }
  } else if (grp) {
    for (let i = 0; i < grp.rows.s.length; i++) {
      const s = grp.rows.s[i];
      if (!flt.mask[s]) continue;
      bump(db.studies.year[s], grp.grps[grp.rows.g[i]]);
    }
  } else {
    const lv = db.levels[varName];
    for (const s of flt.studies) {
      bump(db.studies.year[s], lv[db.studies[varName][s]]);
    }
  }
  const out = {};
  for (const y of [...counts.keys()].sort((a, b) => a - b)) {
    out[y] = Object.fromEntries(counts.get(y));
  }
  return out;
}

// The two multi-value dimensions (financing function, outcome domain) each get
// their own {s,g} junction table, same shape as HEE's disease.json/diseaseSets
// used to be. grpDim() resolves a registry column name to the right table.
function grpDim(db, xv) {
  if (xv === "func_grp") return { rows: db.function, grps: db.function_grps };
  if (xv === "outcome_grp") return { rows: db.outcome, grps: db.outcome_grps };
  return null;
}

function studyCatGetter(db, varName) {
  const st = db.studies;
  if (varName === "doi_label") return s => st.has_doi[s] === 1 ? "Has DOI" : "No DOI";
  const lv = db.levels[varName];
  const col = st[varName];
  return s => lv[col[s]];
}

export function compCounts(db, flt, xv, sv, mode) {
  const pct = mode === "pct";
  const stacked = !!(sv && sv !== xv);
  const counts = new Map();
  const add = (cat, stk) => {
    if (cat == null) return;
    if (!stacked) {
      counts.set(cat, (counts.get(cat) || 0) + 1);
    } else {
      if (stk == null) return;
      let m = counts.get(cat);
      if (!m) { m = new Map(); counts.set(cat, m); }
      m.set(stk, (m.get(stk) || 0) + 1);
    }
  };

  const gd = grpDim(db, xv);
  if (gd) {
    const stackOf = stacked ? studyCatGetter(db, sv) : null;
    const rows = gd.rows;
    for (let i = 0; i < rows.s.length; i++) {
      const s = rows.s[i];
      if (!flt.mask[s]) continue;
      add(gd.grps[rows.g[i]], stacked ? stackOf(s) : null);
    }
  } else {
    const catOf = studyCatGetter(db, xv);
    const stackOf = stacked ? studyCatGetter(db, sv) : null;
    for (const s of flt.studies) add(catOf(s), stacked ? stackOf(s) : null);
  }

  const cmpStr = (a, b) => a < b ? -1 : a > b ? 1 : 0;

  if (!stacked) {
    const rows = [...counts.entries()].map(([x, nn]) => ({ x, n: nn }));
    rows.sort((a, b) => cmpStr(a.x, b.x));
    const total = rows.reduce((a, r) => a + r.n, 0);
    for (const r of rows) r.v = pct ? (total > 0 ? 100 * r.n / total : 0) : r.n;
    rows.sort((a, b) => b.v - a.v);
    return { type: "simple", rows, total, pct };
  }

  const cats = [...counts.keys()].sort(cmpStr);
  const totals = new Map();
  for (const c of cats) {
    let t = 0;
    for (const v of counts.get(c).values()) t += v;
    totals.set(c, t);
  }
  const catOrder = cats.slice()
    .sort((a, b) => (totals.get(a) - totals.get(b)) || cmpStr(a, b))
    .reverse();
  const stackSet = new Set();
  for (const c of cats) for (const k of counts.get(c).keys()) stackSet.add(k);
  const stacks = [...stackSet].sort(cmpStr);
  const rawCounts = {};
  const values = {};
  for (const c of cats) {
    rawCounts[c] = Object.fromEntries(counts.get(c));
    values[c] = {};
    for (const [k, nn] of counts.get(c)) {
      values[c][k] = pct ? (totals.get(c) > 0 ? 100 * nn / totals.get(c) : 0) : nn;
    }
  }
  return { type: "stacked", catOrder, stacks, counts: rawCounts, values, totals: Object.fromEntries(totals), pct };
}

export function byCountryTop(db, flt, k = 10) {
  const rows = flt.byCountry.filter(r => r.studies > 0);
  rows.sort((a, b) => b.studies - a.studies);
  return rows.slice(0, k).map(r => ({
    iso3: r.iso3,
    studies: r.studies,
    per100k: r.per100k,
    per_bn: r.per_bn,
    per_million: r.per_million
  }));
}

export function scatterPoints(db, flt, xv, yv) {
  return flt.byCountry.filter(r =>
    r.studies > 0 &&
    r[xv] != null && r[xv] > 0 &&
    r[yv] != null && r[yv] > 0 &&
    r.income != null);
}

export function tableRows(db, flt, k = 25) {
  const rows = flt.byCountry.filter(r => r.studies > 0);
  rows.sort((a, b) => b.studies - a.studies);
  return rows.slice(0, k).map(r => ({
    Country: r.country,
    "Income group (current, FY2027)": r.income,
    "Region (WHO)": r.who_region == null ? "" : r.who_region,
    Studies: r.studies,
    "Per 100k DALYs": r.per100k == null ? null : rRound(r.per100k, 2),
    "Per US$1bn": r.per_bn == null ? null : rRound(r.per_bn, 2),
    "Per million": r.per_million == null ? null : rRound(r.per_million, 2)
  }));
}

const cmpStr = (a, b) => a < b ? -1 : a > b ? 1 : 0;

function profileSets(db, iso3) {
  const ci = db.countries.findIndex(r => r.iso3 === iso3);
  if (ci < 0) return null;
  const income = db.countries[ci].income;
  const g = db.geo;
  const cs = new Set(), ps = new Set();
  for (let i = 0; i < g.s.length; i++) {
    const c = g.c[i], s = g.s[i];
    if (c === ci) cs.add(s);
    if (db.incomeOf[c] === income) ps.add(s);
  }
  return { ci, income, cs, ps };
}

// Share of the country's and the peer group's studies in each level of `column`
// (study design by default; type of analysis for the profile's analysis chart).
function methodsMixSets(db, cs, ps, column = "study_design") {
  const lv = db.levels[column];
  const col = db.studies[column];
  const cn = new Map(), pn = new Map();
  for (const s of cs) { const t = lv[col[s]]; cn.set(t, (cn.get(t) || 0) + 1); }
  for (const s of ps) { const t = lv[col[s]]; pn.set(t, (pn.get(t) || 0) + 1); }
  const nc = cs.size, np = ps.size;
  const rows = [...new Set([...cn.keys(), ...pn.keys()])].map(t => ({
    type: t,
    country_share: nc > 0 ? 100 * (cn.get(t) || 0) / nc : null,
    peer_share: np > 0 ? 100 * (pn.get(t) || 0) / np : null
  }));
  const y_order = rows.slice()
    .sort((a, b) => ((b.peer_share == null ? 0 : b.peer_share) -
                     (a.peer_share == null ? 0 : a.peer_share)) || cmpStr(a.type, b.type))
    .map(r => r.type);
  rows.sort((a, b) => y_order.indexOf(a.type) - y_order.indexOf(b.type));
  return { rows, y_order };
}

export function methodsMix(db, iso3) {
  const sets = profileSets(db, iso3);
  return sets ? methodsMixSets(db, sets.cs, sets.ps) : null;
}

function signalCounts(db, set) {
  const st = db.studies;
  const qCode = db.codeOf.type_of_analysis.get("Quantitative");
  const adCode = db.codeOf.data_source.get("Administrative data");
  let q = 0, doi = 0, ad = 0;
  for (const s of set) {
    if (st.type_of_analysis[s] === qCode) q++;
    if (st.has_doi[s] === 1) doi++;
    if (st.data_source[s] === adCode) ad++;
  }
  return { n: set.size, q, doi, ad };
}

function signalsSets(db, cs, ps) {
  const c = signalCounts(db, cs), p = signalCounts(db, ps);
  const whole = (k, cc) => cc.n > 0 ? 100 * cc[k] / cc.n : null;
  const val = (metric, cc) => {
    if (metric === "Quantitative") return whole("q", cc);
    if (metric === "Has DOI") return whole("doi", cc);
    return whole("ad", cc);
  };
  const rows = db.registries.SIGNAL_METRICS.map(metric => ({
    metric, country_pct: val(metric, c), peer_pct: val(metric, p)
  }));
  return { rows };
}

export function signals(db, iso3) {
  const sets = profileSets(db, iso3);
  return sets ? signalsSets(db, sets.cs, sets.ps) : null;
}

export function benchmark(db, iso3) {
  const ci = db.countries.findIndex(r => r.iso3 === iso3);
  if (ci < 0) return null;
  const income = db.countries[ci].income;
  const rows = [];
  for (const r of db.countries) {
    if (r.income !== income) continue;
    const dalys = num(r.dalys), per100k = num(r.per100k_dalys);
    if (dalys == null || per100k == null || dalys <= 0 || per100k <= 0) continue;
    rows.push({ iso3: r.iso3, country: r.country, studies: r.studies, dalys, per100k });
  }
  rows.sort((a, b) => cmpStr(a.iso3, b.iso3));
  const v = rows.map(r => r.per100k).sort((a, b) => a - b);
  const mid = v.length >> 1;
  const median_per100k = !v.length ? null
    : (v.length % 2 ? v[mid] : (v[mid - 1] + v[mid]) / 2);
  const selected = rows.some(r => r.iso3 === iso3) ? iso3 : null;
  return { rows, median_per100k, n_points: rows.length, selected };
}

export function countryProfile(db, iso3) {
  const ci = db.countries.findIndex(r => r.iso3 === iso3);
  if (ci < 0) return null;
  const r = db.countries[ci];
  const peers = db.countries.filter(x => x.income === r.income);
  const n_peer = peers.length;
  const median = vals => {
    const v = vals.map(num).filter(x => x != null).sort((a, b) => a - b);
    if (!v.length) return null;
    const m = v.length >> 1;
    return v.length % 2 ? v[m] : (v[m - 1] + v[m]) / 2;
  };
  const medians = {
    m_daly: median(peers.map(x => x.per100k_dalys)),
    m_bn: median(peers.map(x => x.per_bn_usd)),
    m_mil: median(peers.map(x => x.per_million))
  };

  const g = db.geo;
  const cTrendCountry = new Map();
  const cTrendPeer = new Map();
  const mineSet = new Set();
  const peerSet = new Set();
  for (let i = 0; i < g.s.length; i++) {
    const c = g.c[i], y = g.y[i], s = g.s[i];
    if (c === ci) {
      cTrendCountry.set(y, (cTrendCountry.get(y) || 0) + 1);
      mineSet.add(s);
    }
    if (db.incomeOf[c] === r.income) {
      cTrendPeer.set(y, (cTrendPeer.get(y) || 0) + 1);
      peerSet.add(s);
    }
  }
  const peerTrend = {};
  for (const y of [...cTrendPeer.keys()].sort((a, b) => a - b)) {
    peerTrend[y] = cTrendPeer.get(y) / n_peer;
  }

  const mixC = {}, mixP = {};
  let totC = 0, totP = 0;
  const fn = db.function;
  for (let i = 0; i < fn.s.length; i++) {
    const s = fn.s[i];
    const grp = db.function_grps[fn.g[i]];
    if (mineSet.has(s)) { mixC[grp] = (mixC[grp] || 0) + 1; totC++; }
    if (peerSet.has(s)) { mixP[grp] = (mixP[grp] || 0) + 1; totP++; }
  }
  const shares = (o, t) => {
    const out = {};
    for (const k of Object.keys(o).sort()) out[k] = t > 0 ? 100 * o[k] / t : 0;
    return out;
  };

  const mm = methodsMixSets(db, mineSet, peerSet);
  const am = methodsMixSets(db, mineSet, peerSet, "type_of_analysis");
  const sg = signalsSets(db, mineSet, peerSet);
  const bm = benchmark(db, iso3);

  return {
    iso3: r.iso3,
    income: r.income,
    un_region: r.un_region,
    who_region: r.who_region,
    c_n: r.studies,
    c_daly: num(r.per100k_dalys),
    c_spend: num(r.per_bn_usd),
    c_percap: num(r.per_million),
    medians,
    n_peer,
    c_trend: { country: sortedYearObj(cTrendCountry), peer: peerTrend },
    c_mix: { country: shares(mixC, totC), peer: shares(mixP, totP) },
    c_methods: Object.assign(
      Object.fromEntries(mm.rows.map(x => [x.type,
        { country_share: x.country_share, peer_share: x.peer_share }])),
      { y_order: mm.y_order }),
    c_analysis: Object.fromEntries(am.rows.map(x => [x.type,
      { country_share: x.country_share, peer_share: x.peer_share }])),
    c_signals: Object.fromEntries(sg.rows.map(x => [x.metric,
      { country_pct: x.country_pct, peer_pct: x.peer_pct }])),
    c_benchmark: { median_per100k: bm.median_per100k, n_points: bm.n_points, rows: bm.rows }
  };
}

// One row per (study, financing-function tag) for studies geo-tagged to
// `iso3` and passing `mask` (Explorer's current filter result) — a study
// with several function tags appears once per tag, same convention as every
// other chart's function-group counts. Studies with no function tag at all
// still get one row, grouped under "Not classified", so they aren't silently
// dropped from the strip.
export function studiesStrip(db, iso3, mask) {
  const ci = db.countries.findIndex(r => r.iso3 === iso3);
  if (ci < 0) return [];
  const g = db.geo;
  const sSet = new Set();
  for (let i = 0; i < g.s.length; i++) {
    if (g.c[i] !== ci) continue;
    const s = g.s[i];
    if (mask && !mask[s]) continue;
    sSet.add(s);
  }
  const rows = [];
  const seen = new Set();
  const fn = db.function;
  for (let i = 0; i < fn.s.length; i++) {
    const s = fn.s[i];
    if (!sSet.has(s)) continue;
    const grp = db.function_grps[fn.g[i]];
    const key = s + "|" + grp;
    if (seen.has(key)) continue;
    seen.add(key);
    rows.push({ s, year: db.studies.year[s], func_grp: grp });
  }
  const tagged = new Set(rows.map(r => r.s));
  for (const s of sSet) {
    if (!tagged.has(s)) rows.push({ s, year: db.studies.year[s], func_grp: "Not classified" });
  }
  return rows;
}

// Financing-function and outcome-domain mix for one country, optionally
// restricted to a study mask (pass null for the whole dataset) — used by the
// Country landscape tab's click-through drill-down. A study can carry >1 tag
// of either kind, so shares needn't sum to 100%.
export function functionOutcomeMix(db, iso3, mask) {
  const ci = db.countries.findIndex(r => r.iso3 === iso3);
  if (ci < 0) return null;
  const g = db.geo;
  const sSet = new Set();
  for (let i = 0; i < g.s.length; i++) {
    if (g.c[i] !== ci) continue;
    const s = g.s[i];
    if (mask && !mask[s]) continue;
    sSet.add(s);
  }
  // study -> set of tags (excluding "Unclear"), for both the bar-chart tally
  // below and the function x outcome co-occurrence cross-tab.
  const tagsOf = (junction, grps) => {
    const m = new Map();
    for (let i = 0; i < junction.s.length; i++) {
      const s = junction.s[i];
      if (!sSet.has(s)) continue;
      const grp = grps[junction.g[i]];
      if (grp === "Unclear") continue;
      if (!m.has(s)) m.set(s, new Set());
      m.get(s).add(grp);
    }
    return m;
  };
  const tally = tagMap => {
    const counts = new Map();
    for (const tags of tagMap.values()) {
      for (const t of tags) counts.set(t, (counts.get(t) || 0) + 1);
    }
    const rows = [...counts.entries()]
      .map(([grp, n]) => ({ grp, n, pct: 100 * n / sSet.size }))
      .sort((a, b) => b.n - a.n);
    return { rows };
  };
  const funcTags = tagsOf(db.function, db.function_grps);
  const outTags = tagsOf(db.outcome, db.outcome_grps);
  const crossCounts = new Map();
  const crossStudies = new Map(); // "function|outcome" -> Set of study indices
  for (const [s, funcs] of funcTags) {
    const outs = outTags.get(s);
    if (!outs) continue;
    for (const fn of funcs) {
      for (const o of outs) {
        const key = fn + "|" + o;
        crossCounts.set(key, (crossCounts.get(key) || 0) + 1);
        if (!crossStudies.has(key)) crossStudies.set(key, new Set());
        crossStudies.get(key).add(s);
      }
    }
  }
  const functionMix = tally(funcTags);
  const outcomeMix = tally(outTags);
  const funcOrder = functionMix.rows.map(r => r.grp);
  const outOrder = outcomeMix.rows.map(r => r.grp);
  // Rows = outcome domain, columns = financing function; row-normalized by
  // each outcome's own total (share of this outcome's studies that also
  // carry each financing function).
  const outTotalOf = new Map(outcomeMix.rows.map(r => [r.grp, r.n]));
  const crossCountRow = o => funcOrder.map(fn => crossCounts.get(fn + "|" + o) || 0);
  const crossCounts2d = outOrder.map(crossCountRow);
  const crossGrid = outOrder.map((o, i) => {
    const total = outTotalOf.get(o) || 0;
    return crossCounts2d[i].map(n => total ? 100 * n / total : 0);
  });
  return {
    iso3, country: db.countries[ci].country, n_studies: sSet.size,
    function_mix: functionMix, outcome_mix: outcomeMix,
    cross_tab: {
      row_order: outOrder, col_order: funcOrder, grid: crossGrid, counts: crossCounts2d,
      studies: crossStudies // key: "<function>|<outcome>"
    }
  };
}

export function countryFacts(db, iso3) {
  const r = db.countries.find(x => x.iso3 === iso3);
  if (!r) return [];
  const pop = num(r.pop), dalys = num(r.dalys), spend = num(r.total_spend_bn);
  const pairs = [
    ["Income group (current, FY2027)", r.income],
    ["Region (WHO)", r.who_region == null ? "—"
      : r.who_region_source && r.who_region_source !== "WHO"
        ? r.who_region + " (no region in the WHO country list; assigned via its UN M49 sub-region, " + r.un_region + ")"
        : r.who_region]
  ];
  if (pop != null) pairs.push(["Population", fmtNum(rRound(pop / 1e6)) + " M"]);
  if (dalys != null) pairs.push(["Disease burden", fmtNum(rRound(dalys / 1e6)) + " M DALYs (2023)"]);
  if (spend != null) pairs.push(["Health spending", "US$ " + fmtNum(rRound(spend)) + " bn (PPP 2022)"]);
  pairs.push(["Studies per million", rRound(num(r.per_million), 2)]);
  return pairs;
}

// Registry constants (TREND_VARS / COMP_VARS / STACK_VARS / MAP_METRICS /
// SCAT_X / SCAT_Y / SIGNAL_METRICS) come from content.json registries —
// see buildRegistries() and db.registries.

const ACCENT = "#1f5fa8";
const GREY = "#adb5bd";
const LANDSCAPE_INCOME_COLORS = {
  "Low income": "#c96a4a",
  "Lower middle income": "#d2a84a",
  "Upper middle income": "#3b9b84",
  "High income": "#356fa8"
};
const PROFILE_BLUE = ["#c9ddef", "#9fc4df", "#70a7cf", "#4288bb", "#1f659f"];
// Default series colours for interactive charts (same family as the gallery figures).
const SOFT_COLORWAY = ["#1764C0", "#2F9B92", "#63B0BC", "#93A3D0", "#D2B06B", "#88B7A8",
  "#B79BCB", "#7E94B1", "#C98F7A", "#9FB7C8"];
// Light-to-strong blue-teal ramp used for single-series bars and maps.
const SOFT_RAMP = ["#dcecf3", "#bddbe7", "#8fc7cf", "#5eb2ba", "#2f8f9d", "#1f5fa8"];

function rampColor(t) {
  const stops = SOFT_RAMP.map(h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16)));
  const x = Math.min(1, Math.max(0, t)) * (stops.length - 1);
  const i = Math.min(stops.length - 2, Math.floor(x));
  const f = x - i;
  const c = stops[i].map((v, k) => Math.round(v + (stops[i + 1][k] - v) * f));
  return `rgb(${c[0]},${c[1]},${c[2]})`;
}

// Shorter display names for long category labels in interactive charts.
const SHORT_LABELS = {
  "Recurrent financing for the procurement and distribution of supply chain inputs": "Supply-chain financing",
  "Capital investment: other health system inputs": "Capital: other inputs",
  "Capital investment: infrastructure": "Capital: infrastructure",
  "Equitable distribution of health system resources": "Equitable distribution",
  "Improved level and distribution of health": "Health level & distribution",
  "Efficiency in the use of resources": "Efficiency",
  "Experimental and quasi-experimental impact evaluations": "Experimental & quasi-experimental",
  "Cross-sectional and correlational analyses": "Cross-sectional & correlational",
  "Qualitative and mixed-methods evaluations": "Qualitative & mixed-methods eval.",
  "National / international survey datasets": "National / international surveys",
  "Geospatial / remote-sensing data": "Geospatial / remote sensing"
};
const shortLabel = s => SHORT_LABELS[s] || s;

// Breaks a long axis label into lines of about `width` characters.
function wrapLabel(text, width = 24) {
  const words = String(text).split(" ");
  const lines = [];
  let line = "";
  for (const w of words) {
    if (line && (line + " " + w).length > width) {
      lines.push(line);
      line = w;
    } else {
      line = line ? line + " " + w : w;
    }
  }
  if (line) lines.push(line);
  return lines.join("<br>");
}
const PROFILE_TEAL = ["#d8ebe4", "#add6c7", "#79bda6", "#48a087", "#217b68"];
const PROFILE_LAVENDER = ["#e5ddec", "#cab9da", "#ad91c4", "#8c69aa", "#6d4d8e"];
const PROFILE_PEER = ["#edf1f4", "#dfe6eb", "#ced9e1", "#bdcbd5", "#aabcc8"];

if (typeof document !== "undefined") {

  const $ = id => document.getElementById(id);
  const PLOTLY_CFG = { responsive: true, displayModeBar: false };
  const BASE_FONT = { family: "Inter, sans-serif", size: 12, color: "#1c2733" };

  let db = null;
  let GALLERY = [];
  let FIG_INDEX = {};
  const state = {
    filt: null,
    result: null,
    country: "AFG",
    ts: {},
    textCache: {},
    stripAll: false  // country profile study grid: true = ignore Explorer filters
  };

  function debounce(fn, ms) {
    let t = null;
    return (...args) => {
      clearTimeout(t);
      t = setTimeout(() => fn(...args), ms);
    };
  }

  // TRUST BOUNDARY: el()'s `html` argument goes through innerHTML and must
  // ONLY receive developer-authored literals. Data-derived strings (anything
  // from data/*.json, user-influenced values, exception messages) must be set
  // with textContent, or escaped with esc() before being embedded in an HTML
  // string (Plotly hover text). content.json strings are developer-authored
  // (generated by our R build from R/app-content.R) and would be acceptable
  // here, but are rendered via textContent anyway.
  function el(tag, cls, html) {
    const e = document.createElement(tag);
    if (cls) e.className = cls;
    if (html != null) e.innerHTML = html;
    return e;
  }

  function fillSelect(sel, labels, selected) {
    sel.textContent = "";
    for (const lab of labels) {
      const o = document.createElement("option");
      o.value = lab;
      o.textContent = lab;
      if (selected && selected.includes(lab)) o.selected = true;
      sel.appendChild(o);
    }
  }

  let figureZoom = 1;

  function setFigureZoom(nextZoom) {
    figureZoom = Math.min(3, Math.max(0.5, nextZoom));
    $("fig-modal-img").style.width = (figureZoom * 100) + "%";
    $("fig-zoom-reset").textContent = Math.round(figureZoom * 100) + "%";
    $("fig-zoom-out").disabled = figureZoom <= 0.5;
    $("fig-zoom-in").disabled = figureZoom >= 3;
  }

  // ---- Figure download: the PNG plus a citation strip along the bottom ----
  const CITATION_URL = "https://3ieimpact.pages.dev/";

  function figureCitation(title) {
    const date = new Date().toLocaleDateString("en-GB", { day: "numeric", month: "long", year: "numeric" });
    return `Source: 3ie (2026). Health Systems Financing (HSF) Evidence Map: ${title}. ` +
      `${CITATION_URL}. Downloaded ${date}.`;
  }

  function wrapCanvasText(ctx, text, maxWidth) {
    const lines = [];
    let line = "";
    for (const word of text.split(" ")) {
      const test = line ? line + " " + word : word;
      if (line && ctx.measureText(test).width > maxWidth) {
        lines.push(line);
        line = word;
      } else {
        line = test;
      }
    }
    if (line) lines.push(line);
    return lines;
  }

  function figureFileName(title) {
    const slug = title.toLowerCase().replace(/&/g, "and").replace(/[^a-z0-9]+/g, "-").replace(/^-+|-+$/g, "");
    return (slug || "figure") + ".png";
  }

  async function downloadFigure(file, title) {
    await downloadImage("figures/" + file + "?v=" + BUILD, title);
  }

  // Saves src as a PNG with the citation strip; `heading` (optional) is drawn
  // above the image, for charts that have no title of their own.
  async function downloadImage(src, title, heading = null) {
    const img = new Image();
    img.src = src;
    await img.decode();
    const w = img.naturalWidth, h = img.naturalHeight;
    const fontSize = Math.max(14, Math.round(w * 0.0105));
    const pad = Math.round(fontSize * 1.1);
    const lineH = Math.round(fontSize * 1.4);
    const font = `${fontSize}px Inter, system-ui, -apple-system, sans-serif`;
    const headFont = `700 ${Math.round(fontSize * 1.7)}px Inter, system-ui, -apple-system, sans-serif`;
    const headH = heading ? Math.round(fontSize * 1.7 * 1.3) + pad * 2 : 0;
    const canvas = document.createElement("canvas");
    let ctx = canvas.getContext("2d");
    ctx.font = font;
    const lines = wrapCanvasText(ctx, figureCitation(title), w - 2 * pad);
    canvas.width = w;
    canvas.height = headH + h + pad * 2 + lines.length * lineH;
    ctx = canvas.getContext("2d");  // resizing resets the context state
    ctx.fillStyle = "#faf9f6";
    ctx.fillRect(0, 0, canvas.width, canvas.height);
    ctx.textBaseline = "top";
    if (heading) {
      ctx.font = headFont;
      ctx.fillStyle = "#10243e";
      ctx.fillText(heading, pad, pad);
    }
    ctx.drawImage(img, 0, headH);
    ctx.fillStyle = "#e7e3da";
    ctx.fillRect(pad, headH + h, w - 2 * pad, Math.max(1, Math.round(fontSize * 0.08)));
    ctx.font = font;
    ctx.fillStyle = "#5a6472";
    lines.forEach((line, i) => ctx.fillText(line, pad, headH + h + pad + i * lineH));
    const blob = await new Promise(resolve => canvas.toBlob(resolve, "image/png"));
    const link = document.createElement("a");
    link.href = URL.createObjectURL(blob);
    link.download = figureFileName(title);
    document.body.appendChild(link);
    link.click();
    link.remove();
    setTimeout(() => URL.revokeObjectURL(link.href), 2000);
  }

  function downloadButton(file, title) {
    const btn = el("button", "fig-download");
    btn.type = "button";
    btn.innerHTML = '<span aria-hidden="true">&#10515;</span> Download';
    btn.title = "Download this figure as a PNG with a citation";
    btn.setAttribute("aria-label", "Download figure: " + title);
    btn.addEventListener("click", async event => {
      event.stopPropagation();
      btn.disabled = true;
      try {
        await downloadFigure(file, title);
      } finally {
        btn.disabled = false;
      }
    });
    return btn;
  }

  // Keep interpretation and coverage limits visible; put calculation detail
  // in native disclosure controls that work by keyboard, click and touch.
  function figureNotes(f, includeCaption = false) {
    const wrap = el("div", "figure-explanation");
    if (includeCaption) {
      const caption = el("p", "fig-caption");
      caption.textContent = f.caption;
      wrap.appendChild(caption);
    }
    if (f.warning) {
      const warning = el("p", "figure-coverage-note");
      warning.textContent = f.warning;
      wrap.appendChild(warning);
    }
    if (f.technical_notes?.length) {
      const details = el("details", "figure-technical-notes");
      const summary = el("summary");
      summary.setAttribute("aria-label", "Technical notes for " + f.title);
      const icon = el("span", "technical-notes-icon");
      icon.textContent = "i";
      icon.setAttribute("aria-hidden", "true");
      summary.append(icon, document.createTextNode("Technical notes"));
      details.appendChild(summary);
      for (const note of f.technical_notes) {
        const p = el("p");
        p.textContent = note;
        details.appendChild(p);
      }
      wrap.appendChild(details);
    }
    return wrap;
  }

  let modalFigure = null;

  function openModal(file) {
    const f = FIG_INDEX[file];
    if (!f) return;
    $("fig-modal-title").textContent = f.title;
    modalFigure = f;
    const img = $("fig-modal-img");
    img.src = "figures/" + f.file + "?v=" + BUILD;
    img.alt = f.title;
    const footnote = OTHER_OUTCOME_NOTE_FIGURES.has(f.file)
      ? OUTCOME_CATEGORY_NOTE
      : UNCLEAR_FOOTNOTE_SECTIONS.has(f.sectionTitle) && !FIGURES_WITH_OWN_UNCLEAR_NOTE.has(f.file)
        ? UNCLEAR_FOOTNOTE : "";
    const modalCaption = $("fig-modal-caption");
    modalCaption.hidden = !footnote;
    modalCaption.textContent = footnote;
    $("fig-modal-specific-note").replaceChildren(figureNotes(f, true));
    setFigureZoom(1);
    $("fig-zoom-viewport").scrollTo(0, 0);
    $("fig-modal").classList.add("open");
  }

  function closeModal() {
    $("fig-modal").classList.remove("open");
    $("fig-modal-img").src = "";
    setFigureZoom(1);
  }

  // Study title/abstract modal — opens every study in one (country, function,
  // year) cell together, rather than one dot at a time. Title/year/function
  // are already known client-side; abstracts are lazy-fetched per country
  // (docs/data/texts/<ISO3>.json) and cached in state.textCache thereafter.
  async function openStudiesModal(iso3, funcGrp, year, sList) {
    const country = db.countries.find(r => r.iso3 === iso3);
    const countryName = country ? country.country : iso3;
    $("study-modal").classList.add("open");
    $("study-modal-title").textContent =
      funcGrp + " · " + year + " · " + countryName +
      " (" + fmtNum(sList.length) + (sList.length === 1 ? " study" : " studies") + ")";
    const list = $("study-modal-list");
    list.textContent = "";
    const loading = el("p", "study-abstract");
    loading.textContent = "Loading…";
    list.appendChild(loading);

    // DOIs/URLs come from study_meta.json (shared with the CSV download); if it fails to
    // load, the titles and abstracts still show, just without links.
    const metaPromise = loadStudyMeta().catch(err => { console.error(err); return null; });
    try {
      let shard = state.textCache[iso3];
      if (!shard) {
        const r = await fetch("data/texts/" + iso3 + ".json?v=" + BUILD);
        if (!r.ok) throw new Error("HTTP " + r.status);
        let raw = await r.json();
        // Shards over ~20 MB are split by build_texts_v2_2.py (GitHub Pages caps files at
        // 25 MiB): <ISO3>.json is then {"parts": n} and the data is in <ISO3>.1.json ... .n.json.
        if (raw.parts) {
          const parts = await Promise.all(Array.from({ length: raw.parts }, (_, i) =>
            fetch("data/texts/" + iso3 + "." + (i + 1) + ".json?v=" + BUILD).then(p => {
              if (!p.ok) throw new Error("HTTP " + p.status);
              return p.json();
            })));
          raw = {
            s: parts.flatMap(p => p.s),
            title: parts.flatMap(p => p.title),
            abstract: parts.flatMap(p => p.abstract),
          };
        }
        shard = { ...raw, posOf: new Map(raw.s.map((sv, i) => [sv, i])) };
        state.textCache[iso3] = shard;
      }
      const meta = await metaPromise;
      list.textContent = "";
      for (const s of sList) {
        const pos = shard.posOf.get(s);
        const title = pos != null ? shard.title[pos] : null;
        const abstract = pos != null ? shard.abstract[pos] : null;
        const entry = el("div", "study-entry");
        const h = el("h4", "study-entry-title");
        h.textContent = title || "(title unavailable)";
        entry.appendChild(h);
        const link = meta && studyLink(meta, s);
        if (link) {
          const line = el("p", "study-entry-link");
          const a = el("a");
          a.href = link.href;
          a.target = "_blank";
          a.rel = "noopener";
          a.textContent = link.text;
          line.append(link.doi ? "DOI: " : "Publication link: ", a);
          entry.appendChild(line);
        }
        const p = el("p", "study-entry-abstract");
        p.textContent = abstract || "No abstract available for this study.";
        entry.appendChild(p);
        list.appendChild(entry);
      }
    } catch (err) {
      list.textContent = "";
      // err.message may embed a data-derived HTTP status/URL — textContent only.
      const p = el("p", "study-abstract");
      p.textContent = "Failed to load: " + err.message;
      list.appendChild(p);
    }
  }

  function closeStudyModal() {
    $("study-modal").classList.remove("open");
  }

  // Financing-function / outcome-domain mix bar, reused by the Country
  // landscape tab below.
  function mixBarTrace(rows, colors) {
    const top = rows.slice(0, 10).slice().reverse();
    const palette = Array.isArray(colors) ? colors : [colors];
    const barColors = top.map((_, i) => palette[Math.min(
      palette.length - 1,
      Math.round(i * (palette.length - 1) / Math.max(1, top.length - 1))
    )]);
    return [{
      type: "bar", orientation: "h",
      y: top.map(r => r.grp), x: top.map(r => r.pct),
      marker: { color: barColors, line: { color: "rgba(255,255,255,.75)", width: 0.5 } },
      text: top.map(r => fmtNum(r.n)),
      textposition: "outside",
      hovertemplate: "%{y}: %{x:.1f}%<extra></extra>"
    }];
  }

  function mixLayout() {
    return {
      font: BASE_FONT,
      margin: { t: 10, b: 30, l: 190, r: 30 },
      xaxis: { title: "share of this country's studies (%)", gridcolor: "#eeebe3" },
      yaxis: { automargin: true },
      plot_bgcolor: "rgba(0,0,0,0)",
      paper_bgcolor: "rgba(0,0,0,0)"
    };
  }

  function crossTabTrace(ct) {
    return [{
      type: "heatmap",
      z: ct.grid, x: ct.col_order, y: ct.row_order,
      text: ct.counts.map(row => row.map(n => "n=" + n)),
      hovertemplate: "%{y} × %{x}: %{z:.0f}%<br>%{text}<extra></extra>",
      colorscale: [
        [0, "#f5f3ee"],
        [0.25, "#d7e8e5"],
        [0.55, "#78b7ad"],
        [0.78, "#347f86"],
        [1, "#163b5c"]
      ],
      showscale: true,
      colorbar: { title: "%", thickness: 12 }
    }];
  }

  function crossTabLayout() {
    return {
      font: BASE_FONT,
      margin: { t: 10, b: 110, l: 190, r: 20 },
      xaxis: { tickangle: -30, automargin: true },
      yaxis: { automargin: true },
      plot_bgcolor: "rgba(0,0,0,0)",
      paper_bgcolor: "rgba(0,0,0,0)"
    };
  }

  // Set on every showCountryMix() call, read fresh by the heatmap's click
  // handler (bound once) — same pattern as stripIndex/renderStudiesStrip.
  let landCrossIndex = null;

  // Country landscape tab: disease burden x health spending x income group,
  // bubble size = studies, unfiltered (whole dataset). Clicking a bubble
  // fills in that country's financing-function mix, outcome-domain mix, and
  // their cross-tab below — the "spread of financing function and outcomes"
  // alongside burden, spending and income in one place. Clicking a cell in
  // the cross-tab opens the title/abstract of every study behind it.
  function showCountryMix(iso3) {
    const mix = functionOutcomeMix(db, iso3, null);
    if (!mix) return;
    $("land-func-title").textContent = "Which financing functions are studied — " + mix.country +
      " (" + fmtNum(mix.n_studies) + (mix.n_studies === 1 ? " study" : " studies") + ")";
    $("land-outcome-title").textContent = "Which outcomes are studied: " + mix.country;
    $("land-cross-title").textContent = "Financing functions covered for each outcome studied: " + mix.country;
    window.Plotly.react("land-func-mix", mixBarTrace(mix.function_mix.rows,
      ["#c9ddef", "#a8c8e3", "#7faed3", "#568fc0", "#356fa8", "#1f5fa8"]), mixLayout(), PLOTLY_CFG);
    window.Plotly.react("land-outcome-mix", mixBarTrace(mix.outcome_mix.rows,
      ["#d8ebe4", "#b5d9ca", "#86c2ad", "#55a88f", "#2f8b73", "#176b58"]), mixLayout(), PLOTLY_CFG);
    window.Plotly.react("land-cross-heatmap", crossTabTrace(mix.cross_tab), crossTabLayout(), PLOTLY_CFG);
    landCrossIndex = { iso3: mix.iso3, cross_tab: mix.cross_tab };

    const crossDiv = $("land-cross-heatmap");
    if (!crossDiv._cellClickBound) {
      crossDiv.on("plotly_click", ev => {
        const pt = ev.points && ev.points[0];
        if (!pt || !landCrossIndex) return;
        const outcomeLabel = pt.y, functionLabel = pt.x;
        const set = landCrossIndex.cross_tab.studies.get(functionLabel + "|" + outcomeLabel);
        if (!set || !set.size) return;
        openStudiesModal(landCrossIndex.iso3, outcomeLabel, functionLabel,
          [...set].sort((a, b) => a - b));
      });
      crossDiv._cellClickBound = true;
    }
  }

  function renderLandscape() {
    const rows = db.countries
      .map(r => ({
        iso3: r.iso3, country: r.country, income: r.income,
        dalys: num(r.dalys), studies: r.studies,
        spend_per_capita: (num(r.total_spend_bn) != null && r.pop) ? (num(r.total_spend_bn) * 1e9) / r.pop : null
      }))
      .filter(r => r.studies > 0 && r.dalys != null && r.dalys > 0 &&
        r.spend_per_capita != null && r.spend_per_capita > 0 && r.income != null);
    const maxStudies = rows.reduce((m, r) => Math.max(m, r.studies), 1);
    const bubbleSize = n => 6 + 30 * Math.sqrt(n / maxStudies);
    const traces = db.incLv.map(inc => {
      const sub = rows.filter(r => r.income === inc);
      return {
        type: "scatter", mode: "markers", name: inc,
        x: sub.map(r => r.dalys), y: sub.map(r => r.spend_per_capita),
        customdata: sub.map(r => r.iso3),
        text: sub.map(r => esc(r.country) + "<br>" + fmtNum(r.studies) + " studies — click for mix"),
        hoverinfo: "text",
        marker: {
          color: LANDSCAPE_INCOME_COLORS[inc] || db.palInc[inc],
          size: sub.map(r => bubbleSize(r.studies)), opacity: 0.78,
          line: { color: "rgba(255,255,255,.9)", width: 0.8 }
        }
      };
    });
    window.Plotly.react("land-scatter", traces, {
      font: BASE_FONT,
      margin: { t: 20, b: 60, l: 80, r: 20 },
      legend: { ...hLegend(-0.18), title: { text: "Income group (current, FY2027):" } },
      xaxis: { type: "log", title: "disease burden, DALYs (log)", gridcolor: "#eeebe3" },
      yaxis: { type: "log", title: "health spending per person, US$ PPP (log)", gridcolor: "#eeebe3" },
      plot_bgcolor: "rgba(0,0,0,0)",
      paper_bgcolor: "rgba(0,0,0,0)"
    }, PLOTLY_CFG);

    const div = $("land-scatter");
    if (!div._mixClickBound) {
      div.on("plotly_click", ev => {
        const pt = ev.points && ev.points[0];
        if (!pt || pt.customdata == null) return;
        showCountryMix(pt.customdata);
      });
      div._mixClickBound = true;
    }
    // Seed the mix panels with the most-studied country so the tab never
    // opens looking empty.
    const seed = rows.slice().sort((a, b) => b.studies - a.studies)[0];
    if (seed) showCountryMix(seed.iso3);
  }

  function spreadPalette(colors, n) {
    return Array.from({ length: n }, (_, i) => colors[Math.min(
      colors.length - 1,
      Math.round(i * (colors.length - 1) / Math.max(1, n - 1))
    )]);
  }

  function updateCountryViewTabs(view) {
    for (const button of document.querySelectorAll("[data-country-view]")) {
      const active = button.dataset.countryView === view;
      button.classList.toggle("active", active);
      button.setAttribute("aria-selected", String(active));
    }
  }

  function showCountryLandscape() {
    closeThematicMenu();
    for (const button of document.querySelectorAll(".navbar .nav-link")) {
      button.classList.toggle("active", button.dataset.tab === "countries");
    }
    for (const pane of document.querySelectorAll(".tab-pane")) {
      pane.classList.toggle("active", pane.id === "pane-landscape");
    }
    updateCountryViewTabs("landscape");
    requestAnimationFrame(() => {
      for (const id of ["land-scatter", "land-func-mix", "land-outcome-mix", "land-cross-heatmap"]) {
        if (window.Plotly && $(id).data) window.Plotly.Plots.resize($(id));
      }
    });
  }

  function showCountryProfile() {
    closeThematicMenu();
    renderCountryAll();
    for (const button of document.querySelectorAll(".navbar .nav-link")) {
      button.classList.toggle("active", button.dataset.tab === "countries");
    }
    for (const pane of document.querySelectorAll(".tab-pane")) {
      pane.classList.toggle("active", pane.id === "pane-country");
    }
    updateCountryViewTabs("profile");
    requestAnimationFrame(() => {
      for (const id of ["c-trend", "c-mix", "c-methods", "c-analysis", "c-strip", "c-benchmark"]) {
        if (window.Plotly && $(id).data) window.Plotly.Plots.resize($(id));
      }
    });
  }

  function switchTab(name) {
    if ($("scope-back")) $("scope-back").hidden = true;
    if (name === "countries") {
      showCountryLandscape();
      return;
    }
    if (name !== "gallery") closeThematicMenu();
    for (const b of document.querySelectorAll(".navbar .nav-link")) {
      b.classList.toggle("active", b.dataset.tab === name);
    }
    for (const p of document.querySelectorAll(".tab-pane")) {
      p.classList.toggle("active", p.id === "pane-" + name);
    }
    if (name === "overview" && window.Plotly) {
      if ($("ov-trend").data) window.Plotly.Plots.resize($("ov-trend"));
    }
    if (name === "explorer" && state.result) {
      for (const id of ["x-trend", "x-map", "x-comp", "x-scatter"]) {
        if (window.Plotly && $(id).data) window.Plotly.Plots.resize($(id));
      }
    }
    if (name === "country" && window.Plotly) {
      for (const id of ["c-trend", "c-mix", "c-methods", "c-analysis", "c-strip", "c-benchmark"]) {
        if ($(id).data) window.Plotly.Plots.resize($(id));
      }
    }
    if (name === "landscape" && window.Plotly) {
      for (const id of ["land-scatter", "land-func-mix", "land-outcome-mix", "land-cross-heatmap"]) {
        if ($(id).data) window.Plotly.Plots.resize($(id));
      }
    }
  }

  // Open a sub-tab of the Scope page (e.g. "topics", "outcomes").
  function openScopePanel(name, fromSection = null) {
    $("functions-help-modal").classList.remove("open");
    $("outcomes-help-modal").classList.remove("open");
    switchTab("methods");
    switchMethodsPanel(name);
    const back = $("scope-back");
    if (back && fromSection === "overview") {
      back.hidden = false;
      back.innerHTML = "&larr; Back to Overview";
      back.onclick = () => {
        switchTab("overview");
        $("ov-tiles").scrollIntoView({ block: "center" });
      };
    } else if (back && fromSection) {
      back.hidden = false;
      back.innerHTML = "&larr; Back to " + fromSection;
      back.onclick = () => {
        const i = GALLERY.findIndex(x => x.title === fromSection);
        switchTab("gallery");
        if (i >= 0) showSection(i);
      };
    }
    $("pane-methods").scrollIntoView({ behavior: "smooth", block: "start" });
  }

  function switchMethodsPanel(name) {
    for (const button of document.querySelectorAll(".methods-tab")) {
      const active = button.dataset.methodsTab === name;
      button.classList.toggle("active", active);
      button.setAttribute("aria-selected", String(active));
    }
    for (const panel of document.querySelectorAll(".methods-panel")) {
      panel.classList.toggle("active", panel.dataset.methodsPanel === name);
    }
  }

  // Plain-language "how this was done" notes shown at the top of a section.
  const SECTION_METHOD_NOTES = {
    "Topic clusters": {
      summary: "How these topics were identified",
      paragraphs: [
        "<strong>Topic clusters</strong> were found from the studies themselves, not from a list of "
          + "categories decided in advance. A language model turned each study's abstract into a numerical "
          + "summary of its meaning, and studies with similar summaries were grouped together automatically "
          + "into 56 topic groups. Each group is named by the words that best set it apart (for example "
          + "\"insurance / medicaid / medicare\"), so the names describe content rather than official categories.",
        "<strong>Research fields</strong> come from a separate source: the OpenAlex topic taxonomy, which "
          + "assigns each publication to a broad field and subfield. These are external bibliographic "
          + "classifications, not outputs of this project's own analysis."
      ]
    },
    "Disease focus": {
      summary: "How disease areas were identified",
      paragraphs: [
        "Disease areas come from <strong>Medical Subject Headings (MeSH)</strong>: the standard subject "
          + "terms that indexers at the US National Library of Medicine attach to articles in PubMed. Each "
          + "study's MeSH terms were matched to 11 broad disease groups, such as infectious diseases, "
          + "cancers and cardiovascular disease.",
        "Only studies indexed in PubMed with MeSH terms can be classified this way, and about a third of "
          + "those matched a disease group (many MeSH terms describe methods or populations rather than "
          + "diseases). These figures therefore describe a subset of the evidence, not all studies in the map."
      ]
    }
  };

  // Overview tiles copied to the top of a Thematic analysis section.
  const SECTION_TILE_COPIES = {
    "Financing functions & outcomes": "Health financing functions covered",
    "Open access & author countries": "Studies with a publication link",
    "Research funding": "Who funds the evidence?"
  };

  // Sections that already link to the definitions, so their tile copy needs no "?" buttons.
  const SECTION_COPIES_WITHOUT_HELP = new Set(["Financing functions & outcomes"]);

  function cloneOverviewTile(label, withHelp = true) {
    const src = document.querySelector(`#ov-tiles [data-tile="${CSS.escape(label)}"]`);
    if (!src) return null;
    const box = src.cloneNode(true);
    box.classList.remove("overview-nav-card");
    box.classList.add("section-analysis-card", "section-tile-copy");
    for (const attr of ["tabindex", "role", "aria-label", "data-tile"]) box.removeAttribute(attr);
    const cs = getComputedStyle(src);
    box.style.setProperty("--tile-accent", cs.getPropertyValue("--tile-accent"));
    box.style.setProperty("--tile-bg", cs.getPropertyValue("--tile-bg"));
    for (const help of box.querySelectorAll("[data-modal]")) {
      if (withHelp) help.addEventListener("click", () => $(help.dataset.modal).classList.add("open"));
      else help.remove();
    }
    return box;
  }

  // Sections shown together under one card on the Thematic analysis index.
  const SECTION_GROUPS = [{
    title: "Health aid, spending and research",
    blurb: "How the research landscape compares with global health financing: aid, national spending, "
      + "where money and evidence diverge, and how research responds over time.",
    members: ["The financing backdrop", "Where financing and evidence diverge", "How research priorities differ",
      "How research responds over time", "USA sensitivity analysis"]
  }, {
    title: "Authors and free access",
    blurb: "Who writes health financing research about different settings, how authors collaborate "
      + "across income groups, and how much of their work is freely available.",
    members: ["Research ownership & collaboration", "Open access & author countries"]
  }, {
    title: "Research topics and disease areas",
    blurb: "The subjects studies deal with: topics found in the wording of their abstracts, and the "
      + "diseases they address. These are different from financing functions and outcomes, which classify "
      + "the part of health financing a study examines and the results it measures.",
    members: ["Topic clusters", "Disease focus"]
  }, {
    title: "Countries and research coverage",
    blurb: "Where health financing research is concentrated, whether it is distributed in "
      + "proportion to health needs, and how it covers fragile and conflict-affected settings.",
    members: ["Geographic coverage", "Geographic inequalities", "Fragile & conflict-affected settings"]
  }];

  function groupOf(sectionTitle) {
    return SECTION_GROUPS.find(g => g.members.includes(sectionTitle)) || null;
  }

  const SECTION_DISPLAY_TITLES = {
    "Financing functions & outcomes": "Financing functions and outcomes studied",
    "Research ownership & collaboration": "Author locations and collaboration",
    "How research responds over time": "Research and health aid over time",
    "USA sensitivity analysis": "Checking the influence of US studies",
    "Open access & author countries": "Free access and author locations"
  };
  const sectionDisplayTitle = sec => SECTION_DISPLAY_TITLES[sec.title] || sec.title;

  function openOverviewGroup(title) {
    const group = SECTION_GROUPS.find(g => g.title === title);
    if (!group) return;
    switchTab("gallery");
    showGroup(group, "overview");
  }

  // "?" explanations next to Explorer filter labels (shown inline under the label).
  const FILTER_HELP = {
    "x-function": '<p>A financing function is a part of how a health system raises, pools or spends money. A study may cover several functions and is counted in each one.</p>',
    "x-outcome": '<p>Choose what the studies examine, such as quality of care or protection from financial hardship. “Other” means an identifiable outcome outside the eight named groups. “Unclear” means the title and abstract did not provide enough information. A study may examine several outcomes.</p>',
    "x-income": '<p>Countries are grouped by the <a href="https://datahelpdesk.worldbank.org/knowledgebase/articles/906519-world-bank-country-and-lending-groups" target="_blank" rel="noopener">World Bank country and lending groups</a> classification: low, lower-middle, upper-middle and high income. Each country takes its group in the year the study was published, so a country can move between groups over time. A study counts in every income group of the countries it examines.</p>',
    "x-region": '<p>Regions are the six <a href="https://www.who.int/about/who-we-are/regional-offices" target="_blank" rel="noopener">WHO regions</a> (for example, the African Region or the Western Pacific Region), as listed by the WHO Global Health Observatory. Places that the WHO country list does not assign to a region (Taiwan, Hong Kong, Kosovo) are given the WHO region of the other countries in their <a href="https://unstats.un.org/unsd/methodology/m49/" target="_blank" rel="noopener">UN M49</a> sub-region. A study counts in every region of the countries it examines.</p>',
    "x-datatype": '<p>The kind of data a study analysed, as described in its title and abstract:</p><ul>'
      + '<li><strong>Cross-sectional:</strong> observations at a single point in time.</li>'
      + '<li><strong>Time-series / longitudinal:</strong> observations repeated over time.</li>'
      + '<li><strong>Panel:</strong> the same units (people, facilities, countries) followed over time.</li>'
      + '<li><strong>Qualitative:</strong> interviews, focus groups, documents or observation.</li>'
      + '<li><strong>Mixed data types:</strong> a combination of quantitative and qualitative data.</li>'
      + '<li><strong>Unclear:</strong> the record did not give enough information.</li></ul>',
    "x-datasource": '<p>Where a study\'s data came from, as described in its title and abstract:</p><ul>'
      + '<li><strong>Administrative:</strong> routine records such as claims, registries or budgets.</li>'
      + '<li><strong>Primary survey:</strong> data collected by the study team.</li>'
      + '<li><strong>National / international surveys:</strong> existing large surveys, such as household surveys.</li>'
      + '<li><strong>Financial / accounting:</strong> budgets, expenditure records or accounts.</li>'
      + '<li><strong>Programme / project:</strong> monitoring data from a programme or project.</li>'
      + '<li><strong>Clinical / patient records</strong>, <strong>price / market</strong>, <strong>web / digital</strong> and <strong>geospatial / remote-sensing</strong> data.</li>'
      + '<li><strong>Unclear:</strong> the record did not give enough information.</li></ul>',
    "x-scope": '<p>How many countries a study examines, based on the locations recorded for it:</p><ul>'
      + '<li><strong>Single country:</strong> one country identified.</li>'
      + '<li><strong>Multi-country:</strong> two or more countries identified.</li>'
      + '<li><strong>Region/global:</strong> a location is recorded, but it is a region or "global" rather than specific countries.</li>'
      + '<li><strong>No country stated:</strong> no study location is recorded.</li></ul>',
    "x-funder": '<p>As named in the publication record. Fewer than one in five studies report a funder, so choosing a funder shows only studies that name it. Numbers in brackets are studies.</p>',
    "x-language": '<p>From the publication record. Almost all included studies are in English, which reflects how studies were searched rather than the wider literature.</p>'
  };

  function setupFilterHelp() {
    for (const [id, html] of Object.entries(FILTER_HELP)) {
      const label = document.querySelector(`label.control-label[for="${id}"]`);
      if (!label || label.querySelector(".filter-help-button")) continue;
      const btn = el("button", "metric-help-button filter-help-button");
      btn.type = "button";
      btn.textContent = "?";
      btn.setAttribute("aria-expanded", "false");
      btn.setAttribute("aria-label", "About " + label.textContent.trim().toLowerCase());
      const box = el("div", "filter-help");
      box.hidden = true;
      box.innerHTML = html;
      btn.addEventListener("click", event => {
        event.preventDefault();
        event.stopPropagation();
        const open = box.hidden;
        box.hidden = !open;
        btn.setAttribute("aria-expanded", String(open));
      });
      label.appendChild(btn);
      label.insertAdjacentElement("afterend", box);
    }
  }

  function openOverviewTheme(title) {
    const index = GALLERY.findIndex(section => section.title === title);
    if (index < 0) return;
    switchTab("gallery");
    showSection(index, "overview");
  }

  function makeOverviewCardInteractive(box, label) {
    const actions = {
      "Studies captured in the map": () => showOverviewTrend("cumulative"),
      "Publication years covered": () => showOverviewTrend("cumulative"),
      "Countries covered by studies": () => openOverviewGroup("Countries and research coverage"),
      "Health financing functions covered": () => openOverviewTheme("Financing functions & outcomes"),
      "Studies using quantitative analysis": () => openOverviewTheme("Methods & data"),
      "Studies with a publication link": () => openOverviewTheme("Open access & author countries"),
      "Evidence available open access": () => openOverviewTheme("Open access & author countries"),
      "Who funds the evidence?": () => openOverviewTheme("Research funding"),
      "Studies focused on one country": () => openOverviewTheme("Geographic coverage")
    };
    const action = actions[label];
    if (!action) return;
    box.classList.add("overview-nav-card");
    box.tabIndex = 0;
    box.setAttribute("role", "link");
    box.setAttribute("aria-label", label + ": open related analysis");
    box.addEventListener("click", event => {
      if (event.target.closest("button")) return;
      action();
    });
    box.addEventListener("keydown", event => {
      if (event.target !== box) return;
      if (event.key === "Enter" || event.key === " ") {
        event.preventDefault();
        action();
      }
    });
  }

  function mostCommonCategory(junction, groups, excluded = new Set()) {
    const studiesByGroup = groups.map(() => new Set());
    for (let i = 0; i < junction.s.length; i++) {
      if (studiesByGroup[junction.g[i]]) studiesByGroup[junction.g[i]].add(junction.s[i]);
    }
    return groups
      .map((label, i) => ({ label, n: studiesByGroup[i].size }))
      .filter(row => !excluded.has(row.label))
      .sort((a, b) => b.n - a.n)[0]?.label || "Not available";
  }

  function leastCommonCategory(junction, groups, excluded = new Set()) {
    const studiesByGroup = groups.map(() => new Set());
    for (let i = 0; i < junction.s.length; i++) {
      if (studiesByGroup[junction.g[i]]) studiesByGroup[junction.g[i]].add(junction.s[i]);
    }
    return groups
      .map((label, i) => ({ label, n: studiesByGroup[i].size }))
      .filter(row => row.n > 0 && !excluded.has(row.label))
      .sort((a, b) => a.n - b.n)[0]?.label || "Not available";
  }

  // "Type of analysis used in studies" card: shared by the Overview tile and the
  // Methods & data section of Thematic analysis.
  // showBar = false (Explorer) shows only the three percentages, side by side.
  function fillAnalysisApproachCard(box, studyIdx = null, showBar = true) {
    box.classList.add("analysis-approach-card");
    box.classList.toggle("analysis-approach-plain", !showBar);
    const title = el("div", "value-box-title");
    title.textContent = "Type of analysis used in studies";
    box.appendChild(title);

    const levels = db.levels.type_of_analysis;
    const counts = Array(levels.length).fill(0);
    const codes = studyIdx
      ? Array.from(studyIdx, s => db.studies.type_of_analysis[s])
      : db.studies.type_of_analysis;
    for (const code of codes) {
      if (Number.isInteger(code) && code >= 0 && code < counts.length) counts[code]++;
    }
    const total = codes.length || 1;
    const approaches = ["Quantitative", "Qualitative", "Mixed methods"].map(label => {
      const i = levels.indexOf(label);
      return { label, pct: i < 0 ? 0 : 100 * counts[i] / total };
    });
    const bar = el("div", "analysis-approach-bar");
    const metrics = el("div", "analysis-approach-metrics");
    for (const approach of approaches) {
      const key = approach.label.toLowerCase().replace(" methods", "");
      const segment = el("div", "analysis-approach-segment analysis-" + key);
      segment.style.width = approach.pct + "%";
      if (approach.pct > 0) bar.appendChild(segment);
      const metric = el("div", "analysis-approach-metric");
      metric.classList.add("analysis-metric-" + key);
      // Grow in proportion to the share, but never narrower than the label text,
      // so a 0% or very small share doesn't overlap its neighbours.
      if (showBar) metric.style.flex = approach.pct + " 1 0";
      const pct = el("strong");
      pct.textContent = approach.pct.toFixed(1) + "%";
      const label = el("span");
      label.textContent = approach.label;
      metric.append(pct, label);
      metrics.appendChild(metric);
    }
    const unclearCode = levels.indexOf("Unclear");
    const unclearPct = unclearCode < 0 ? 0 : 100 * counts[unclearCode] / total;
    const note = el("div", "analysis-approach-note");
    note.textContent = unclearPct.toFixed(1) + "% could not be classified.";
    if (showBar) box.append(bar);
    box.append(metrics, note);
  }

  // "Geographic scope of studies" card: shared by the Overview tile and the
  // Geographic coverage section of Thematic analysis.
  function fillGeoScopeCard(box) {
    box.classList.add("geo-scope-card");
    const title = el("div", "value-box-title");
    title.textContent = "Geographic scope of studies";
    box.appendChild(title);

    const levels = db.levels.geo_scope;
    const singleCode = levels.indexOf("Single country");
    const scopes = db.studies.geo_scope;
    const singleN = scopes.filter(code => code === singleCode).length;
    const singlePct = 100 * singleN / Math.max(1, scopes.length);
    const otherPct = 100 - singlePct;

    const bar = el("div", "geo-scope-bar");
    const single = el("div", "geo-scope-segment geo-scope-single");
    single.style.width = singlePct + "%";
    single.textContent = Math.round(singlePct) + "%";
    const other = el("div", "geo-scope-segment geo-scope-other");
    other.style.width = otherPct + "%";
    other.textContent = Math.round(otherPct) + "%";
    bar.append(single, other);

    const labels = el("div", "geo-scope-labels");
    const singleLabel = el("div");
    singleLabel.innerHTML = "<strong>Single-country</strong><span>One country examined</span>";
    const otherLabel = el("div");
    const pctOf = names => (100 * scopes.filter(code => names.includes(levels[code])).length /
      Math.max(1, scopes.length)).toFixed(1) + "%";
    otherLabel.innerHTML = "<strong>Other geographic scope</strong><span>" +
      pctOf(["Multi-country", "Region/global"]) + " multi-country or regional/global; " +
      pctOf(["No country stated"]) + " no country stated</span>";
    labels.append(singleLabel, otherLabel);
    box.append(bar, labels);
  }

  // Unique studies per category of a geographic dimension ("income" in the
  // publication year, or "who_region"), over all studies. A multi-country study
  // counts once in every category its countries fall in.
  function geoStudyCounts(varName) {
    const counts = {};
    for (const byCat of Object.values(trendSeries(db, applyFilters(db, {}), varName))) {
      for (const [cat, n] of Object.entries(byCat)) counts[cat] = (counts[cat] || 0) + n;
    }
    return counts;
  }

  // "?" button that opens one of the explanation modals.
  function helpButton(modalId, label) {
    const help = el("button", "metric-help-button");
    help.type = "button";
    help.textContent = "?";
    help.title = `Learn about ${label}`;
    help.setAttribute("aria-label", `Explain ${label}`);
    help.dataset.modal = modalId;
    help.addEventListener("click", () => $(modalId).classList.add("open"));
    return help;
  }

  // Summary card: number of studies, publication years, financing functions and
  // outcome domains (replaces four separate tiles).
  function fillEvidenceScopeCard(box, nStudies, years, nFunctions) {
    box.classList.add("evidence-scope-card");
    const title = el("div", "value-box-title");
    title.textContent = "Studies captured in the map";
    const [y0, y1] = String(years).split(/[–-]/);
    const lead = el("div", "evidence-scope-lead");
    const big = el("div", "evidence-scope-number");
    big.textContent = nStudies;
    const sentence = el("p", "evidence-scope-sentence");
    sentence.innerHTML = `studies published <strong>${esc(y0)}–${esc(y1)}</strong>`;
    lead.append(big, sentence);

    const rows = el("div", "evidence-scope-rows");
    const nonCat = new Set(["Other", "Unclear"]);
    for (const [label, value, modalId, insight] of [
      ["Health financing functions", nFunctions, "functions-help-modal",
       "Most studied: " + mostCommonCategory(db.function, db.function_grps, nonCat) +
       " · Least studied: " + leastCommonCategory(db.function, db.function_grps, nonCat)],
      ["Outcome domains", "8", "outcomes-help-modal",
       "Most common named: " + mostCommonCategory(db.outcome, db.outcome_grps, nonCat)]
    ]) {
      const row = el("div", "evidence-scope-row");
      const head = el("div", "evidence-scope-row-head");
      const name = el("span");
      name.textContent = label;
      head.append(name, helpButton(modalId, label.toLowerCase()));
      const val = el("strong", "evidence-scope-row-value");
      val.textContent = value;
      const note = el("span", "evidence-scope-row-note");
      note.textContent = insight;
      row.append(head, val, note);
      rows.appendChild(row);
    }
    box.append(title, lead, rows);
  }

  // Studies by World Bank income group (publication year) as circles whose area is
  // proportional to the study count.
  function incomeBubbleChart() {
    const counts = geoStudyCounts("income");
    const groups = [["Low income", ["Low"]], ["Lower middle income", ["Lower", "middle"]],
                    ["Upper middle income", ["Upper", "middle"]], ["High income", ["High"]]];
    const max = Math.max(...groups.map(([k]) => counts[k] || 0), 1);
    // Each circle sits in its own slot (at least 68 units wide) so labels never overlap.
    const rMax = 48, slotMin = 68, gap = 10, labelH = 40, topPad = 22;
    const radii = groups.map(([k]) => Math.max(6, rMax * Math.sqrt((counts[k] || 0) / max)));
    const slots = radii.map(r => Math.max(2 * r, slotMin));
    const width = slots.reduce((a, w) => a + w, 0) + gap * (groups.length - 1);
    const height = topPad + 2 * rMax + labelH;
    const fills = ["#cfe9df", "#93cdb8", "#4fa98b", "#23795f"];
    const base = topPad + 2 * rMax;
    let x = 0;
    let svg = `<svg class="income-bubble-svg" viewBox="0 0 ${width.toFixed(1)} ${height}" role="img" ` +
      `aria-label="Studies by country income group">`;
    groups.forEach(([k, lines], i) => {
      const r = radii[i], cx = x + slots[i] / 2, cy = base - r;
      svg += `<circle cx="${cx.toFixed(1)}" cy="${cy.toFixed(1)}" r="${r.toFixed(1)}" fill="${fills[i]}"></circle>` +
        `<text class="ib-value" x="${cx.toFixed(1)}" y="${(cy - r - 6).toFixed(1)}">${fmtNum(counts[k] || 0)}</text>` +
        `<text class="ib-label" x="${cx.toFixed(1)}" y="${base + 15}">` +
        lines.map((line, j) => `<tspan x="${cx.toFixed(1)}" dy="${j ? 13 : 0}">${esc(line)}</tspan>`).join("") + "</text>";
      x += slots[i] + gap;
    });
    svg += "</svg>";
    const chart = el("div", "income-bubble-chart");
    chart.innerHTML = svg;
    return chart;
  }

  // Studies per WHO region as a lollipop chart.
  function regionLollipopChart() {
    const counts = geoStudyCounts("who_region");
    const short = {
      "Region of the Americas": "Americas", "European Region": "Europe",
      "Western Pacific Region": "Western Pacific", "African Region": "Africa",
      "South-East Asia Region": "South-East Asia", "Eastern Mediterranean Region": "Eastern Mediterranean"
    };
    const rows = Object.entries(counts).filter(([k]) => short[k]).sort((a, b) => b[1] - a[1]);
    const max = Math.max(...rows.map(r => r[1]), 1);
    const chart = el("div", "region-lollipop");
    for (const [region, n] of rows) {
      const row = el("div", "region-lollipop-row");
      row.title = `${region}: ${fmtNum(n)} studies`;
      const label = el("span", "region-lollipop-label");
      label.textContent = short[region];
      const track = el("div", "region-lollipop-track");
      const stem = el("span", "region-lollipop-stem");
      stem.style.width = (100 * n / max) + "%";
      track.appendChild(stem);
      const value = el("strong");
      value.textContent = fmtNum(n);
      row.append(label, track, value);
      chart.appendChild(row);
    }
    return chart;
  }

  // Share of studies by geographic scope: one stacked bar with a legend.
  function geoScopeStrip() {
    const levels = db.levels.geo_scope;
    const scopes = db.studies.geo_scope;
    const pct = names => 100 * scopes.filter(code => names.includes(levels[code])).length / Math.max(1, scopes.length);
    const parts = [
      ["Single country", pct(["Single country"]), "geo-strip-single"],
      ["Multi-country or regional/global", pct(["Multi-country", "Region/global"]), "geo-strip-multi"],
      ["No country stated", pct(["No country stated"]), "geo-strip-none"]
    ];
    const wrap = el("div", "geo-strip");
    const bar = el("div", "geo-strip-bar");
    const legend = el("div", "geo-strip-legend");
    for (const [label, share, cls] of parts) {
      const seg = el("span", "geo-strip-seg " + cls);
      seg.style.width = share + "%";
      seg.title = `${label}: ${share.toFixed(1)}%`;
      bar.appendChild(seg);
      const item = el("div", "geo-strip-item");
      item.innerHTML = `<span class="geo-strip-key ${cls}"></span><span>${esc(label)}</span><strong>${share.toFixed(1)}%</strong>`;
      legend.appendChild(item);
    }
    wrap.append(bar, legend);
    return wrap;
  }

  // One geography card: countries named and geographic scope, then studies by
  // income group and by WHO region, side by side.
  function fillGeographyCard(box, nCountries) {
    box.classList.add("geography-card");
    const title = el("div", "value-box-title");
    title.textContent = "Geographic coverage of studies";
    const cols = el("div", "geography-cols");
    const section = (heading, ...content) => {
      const col = el("div", "geography-col");
      const h = el("div", "geography-subtitle");
      h.textContent = heading;
      col.append(h, ...content);
      return col;
    };
    const countries = el("div", "geography-countries");
    countries.innerHTML = `<span class="geography-count">${esc(nCountries)}</span>` +
      "<span>countries named by at least one study</span>";
    const scopeHead = el("div", "geography-subtitle geography-subtitle-inner");
    scopeHead.textContent = "Geographic scope";
    cols.append(
      section("Countries", countries, scopeHead, geoScopeStrip()),
      section("By country income group (in publication year)", incomeBubbleChart()),
      section("By WHO region", regionLollipopChart())
    );
    const note = el("div", "geography-note");
    note.textContent = "A multi-country study counts in every income group and region of the countries it examines. " +
      "Income groups are World Bank groups in the publication year; circle area = studies.";
    box.append(title, cols, note);
  }

  function renderOverview() {
    const m = db.dict.meta;
    const built = $("nav-built");
    if (built) built.textContent = "Last update " + m.built;
    const updated = $("overview-updated");
    if (updated) updated.textContent = "Evidence map updated " + m.built;
    // Footer: same study count as "Studies captured in the map", and the data build date.
    const footN = $("footer-n");
    if (footN) footN.textContent = fmtNum(db.nStudies);
    const footDate = $("footer-date");
    if (footDate && m.built) {
      const d = new Date(m.built + "T00:00:00");
      if (!isNaN(d)) footDate.textContent = d.toLocaleDateString("en-GB", { day: "numeric", month: "long", year: "numeric" });
    }

    // Glance tiles: final formatted strings from content.json;
    // sub === null means no footer line.
    const wrap = $("ov-tiles");
    wrap.textContent = "";
    // "Years covered" and "Financing functions coded" are shown inside the
    // "Records analysed" card (one summary card); the WHO region card is added
    // after the countries card.
    const tileOrder = [
      "Records analysed",
      "Has a recovered DOI",
      "Countries studied",
      "Quantitative analysis"
    ];
    const tileRank = new Map(tileOrder.map((label, i) => [label, i]));
    tileRank.set("Studies with DOI/URL", tileRank.get("Has a recovered DOI"));
    const tileValue = label => (db.content.glance_tiles.find(t => t.label === label) || {}).value;
    const tiles = db.content.glance_tiles
      .filter(t => !["Years covered", "Financing functions coded", "Single-country studies"].includes(t.label))
      .sort((a, b) => (tileRank.get(a.label) ?? 99) - (tileRank.get(b.label) ?? 99));
    const oa = db.overviewMetrics.openAccess;
    const funders = db.overviewMetrics.funderTypes;
    tiles.push({ label: "Who funds the evidence?", value: "", theme: "secondary", sub: null });
    for (const t of tiles) {
      const display = OVERVIEW_TILE_COPY[t.label] || t;
      const box = el("div", "value-box bg-" + t.theme);
      box.dataset.tile = display.label;
      if (display.label === "Studies with a publication link") {
        box.classList.add("publication-access-card");
        const title = el("div", "value-box-title");
        title.textContent = "Publication access";
        const metrics = el("div", "publication-access-metrics");
        const linkN = db.studies.has_publication_link.reduce((a, v) => a + (v === 1 ? 1 : 0), 0);
        const allN = db.studies.has_publication_link.length;
        for (const [label, valueText, note] of [
          ["Publication link available", (100 * linkN / Math.max(1, allN)).toFixed(1) + "%",
           `${fmtNum(linkN)} of ${fmtNum(allN)} studies`],
          ["Free to read (open access)", oa.oa_share_pct_of_doi.toFixed(1) + "%",
           `Of ${fmtNum(oa.n_with_doi)} studies with a DOI`]
        ]) {
          const metric = el("div", "publication-access-metric");
          const metricLabel = el("span", "publication-access-label");
          metricLabel.textContent = label;
           if (label === "Free to read (open access)") {
            const help = el("button", "metric-help-button");
            help.type = "button";
            help.textContent = "?";
            help.title = "What does open access mean?";
            help.setAttribute("aria-label", "Explain what open access means");
            help.dataset.modal = "oa-help-modal";
            help.addEventListener("click", () => $("oa-help-modal").classList.add("open"));
            metricLabel.appendChild(help);
          }
          const metricValue = el("strong");
          metricValue.textContent = valueText;
          const metricNote = el("small");
          metricNote.textContent = note;
          metric.append(metricLabel, metricValue, metricNote);
          metrics.appendChild(metric);
        }
        box.append(title, metrics);
        makeOverviewCardInteractive(box, display.label);
        wrap.appendChild(box);
        continue;
      }
      if (display.label === "Who funds the evidence?") {
        box.classList.add("funding-overview-card");
        const title = el("div", "value-box-title");
        title.textContent = display.label;
        const chart = el("div", "funding-overview-chart");
        const groups = funders.overview_funder_groups;
        for (const label of ["Government and multilateral", "Academic and non-profit", "Private companies", "Unclassified"]) {
          const row = el("div", "funding-overview-row");
          const labelEl = el("span", "funding-overview-label");
          labelEl.textContent = label;
          const track = el("div", "funding-overview-track");
          const fill = el("span", "funding-overview-fill");
          fill.style.width = groups[label].share_of_funded_pct + "%";
          track.appendChild(fill);
          const value = el("strong");
          value.textContent = groups[label].share_of_funded_pct.toFixed(1) + "%";
          row.append(labelEl, track, value);
          chart.appendChild(row);
        }
        const note = el("div", "funding-overview-note");
        const fundedPct = (100 * funders.n_funded / Math.max(1, funders.n_studies || db.nStudies)).toFixed(1);
        note.textContent = `Among ${fmtNum(funders.n_funded)} studies reporting a funder (${fundedPct}% of all studies). Categories may overlap.`;
        box.append(title, chart, note);
        makeOverviewCardInteractive(box, display.label);
        wrap.appendChild(box);
        continue;
      }
      if (display.label === "Health financing functions covered") {
        box.classList.add("coverage-card");
        const metrics = el("div", "coverage-metrics");
        for (const [label, valueText, modalId] of [
          ["Health financing functions covered", t.value, "functions-help-modal"],
          ["Outcomes studied", "8", "outcomes-help-modal"]
        ]) {
          const metric = el("div", "coverage-metric");
          const titleRow = el("div", "coverage-metric-title");
          const metricTitle = el("div", "value-box-title");
          metricTitle.textContent = label;
          const help = el("button", "metric-help-button");
          help.type = "button";
          help.textContent = "?";
          help.title = `Learn about ${label.toLowerCase()}`;
          help.setAttribute("aria-label", `Explain ${label.toLowerCase()}`);
          help.dataset.modal = modalId;
          help.addEventListener("click", () => $(modalId).classList.add("open"));
          const metricValue = el("div", "value-box-value");
          metricValue.textContent = valueText;
          const insight = el("div", "coverage-metric-insight");
          if (label.startsWith("Health financing")) {
            insight.textContent = "Most studied: " + mostCommonCategory(db.function, db.function_grps, new Set(["Other", "Unclear"])) +
              " · Least studied: " + leastCommonCategory(db.function, db.function_grps, new Set(["Other", "Unclear"]));
          } else {
            insight.textContent = "Most common named: " + mostCommonCategory(db.outcome, db.outcome_grps, new Set(["Other", "Unclear"]));
          }
          titleRow.appendChild(metricTitle);
          titleRow.appendChild(help);
          metric.appendChild(titleRow);
          metric.appendChild(metricValue);
          metric.appendChild(insight);
          metrics.appendChild(metric);
        }
        box.appendChild(metrics);
        makeOverviewCardInteractive(box, display.label);
        wrap.appendChild(box);
        continue;
      }
      if (display.label === "Studies captured in the map") {
        fillEvidenceScopeCard(box, t.value, tileValue("Years covered"), tileValue("Financing functions coded"));
        makeOverviewCardInteractive(box, display.label);
        wrap.appendChild(box);
        continue;
      }
      if (display.label === "Countries covered by studies") {
        fillGeographyCard(box, t.value);
        makeOverviewCardInteractive(box, display.label);
        wrap.appendChild(box);
        continue;
      }
      if (display.label === "Studies using quantitative analysis") {
        fillAnalysisApproachCard(box);
        makeOverviewCardInteractive(box, display.label);
        wrap.appendChild(box);
        continue;
      }
      if (display.label === "Studies focused on one country") {
        fillGeoScopeCard(box);
        makeOverviewCardInteractive(box, display.label);
        wrap.appendChild(box);
        continue;
      }
      const title = el("div", "value-box-title");
      title.textContent = display.label;
      const value = el("div", "value-box-value");
      value.textContent = t.value;
      if (display.help) {
        const titleRow = el("div", "value-box-title-row");
        const help = el("button", "metric-help-button");
        help.type = "button";
        help.textContent = "?";
        help.title = "What is covered?";
        help.setAttribute("aria-label", "Explain the health financing functions covered");
        help.dataset.modal = "functions-help-modal";
        help.addEventListener("click", () => $("functions-help-modal").classList.add("open"));
        titleRow.appendChild(title);
        titleRow.appendChild(help);
        box.appendChild(titleRow);
      } else {
        box.appendChild(title);
      }
      box.appendChild(value);
      if (display.sub != null) {
        const sub = el("div", "value-box-sub");
        sub.textContent = display.sub;
        box.appendChild(sub);
      }
      makeOverviewCardInteractive(box, display.label);
      wrap.appendChild(box);
    }

  }

  // Overview publication trend for the unfiltered dataset, with a
  // "Per year | Cumulative" switch. The cumulative view keeps the key messages of
  // fig_growth.png (same definitions as build_figures_v5.py).
  let overviewTrendMode = "annual";

  // Scroll to the Overview publication-trend chart in the given view.
  function showOverviewTrend(mode) {
    switchTab("overview");
    setOverviewTrendMode(mode);
    document.querySelector(".overview-trend-card").scrollIntoView({ behavior: "smooth", block: "start" });
  }

  function setOverviewTrendMode(mode) {
    overviewTrendMode = mode;
    for (const b of document.querySelectorAll("[data-trend-mode]")) {
      const on = b.dataset.trendMode === mode;
      b.classList.toggle("active", on);
      b.setAttribute("aria-pressed", String(on));
    }
    renderOverviewCharts();
  }

  function renderOverviewCharts() {
    if (!$("ov-trend")) return;
    const flt = applyFilters(db, {});
    const ser = trendSeries(db, flt, "none");
    const years = Object.keys(ser).map(Number).sort((a, b) => a - b);
    const annual = years.map(year => ser[year]);
    // Gentle light-to-strong blue across the years for markers and fill.
    const lerp = (a, b, t) => Math.round(a + (b - a) * t);
    const span = Math.max(1, years[years.length - 1] - years[0]);
    const markerColors = years.map(year => {
      const t = (year - years[0]) / span;
      return `rgb(${lerp(126, 26, t)},${lerp(166, 78, t)},${lerp(212, 138, t)})`;
    });
    const partialIndex = years.indexOf(2026);
    const chips = $("ov-trend-chips");
    const note = $("ov-trend-note");

    if (overviewTrendMode === "cumulative") {
      renderCumulativeTrend(years, annual, markerColors, partialIndex, chips, note);
      return;
    }
    if (chips) chips.hidden = true;
    if (note) note.textContent = "Annual studies by publication year. 2026 is a partial year: the literature " +
      "searches were run in mid-2026, so only studies published before then are included.";

    const traces = [{
      x: years, y: annual,
      mode: "lines+markers", type: "scatter", showlegend: false,
      line: { color: ACCENT, width: 3, shape: "spline", smoothing: 0.45 },
      marker: { color: markerColors, size: 7, line: { color: "white", width: 1 } },
      fill: "tozeroy", fillcolor: "rgba(31,95,168,.12)",
      fillgradient: {
        type: "horizontal",
        colorscale: [[0, "rgba(31,95,168,.04)"], [1, "rgba(31,95,168,.22)"]]
      },
      hovertemplate: "%{x}: %{y:,} studies<extra></extra>"
    }];
    const annotations = [];
    if (partialIndex >= 0) {
      traces.push({
        x: [2026], y: [annual[partialIndex]],
        mode: "markers", type: "scatter", showlegend: false, cliponaxis: false,
        marker: { symbol: "triangle-up", color: "#b08d3e", size: 13, line: { color: "white", width: 1 } },
        hovertemplate: "2026: %{y:,} studies<br>Partial year: searches were run in mid-2026<extra></extra>"
      });
      // Label sits to the right of the last point, clear of the line.
      annotations.push({
        x: 2026, y: annual[partialIndex], xref: "x", yref: "y",
        text: "<b>2026: partial year</b><br>searches run mid-2026",
        showarrow: true, arrowhead: 0, arrowwidth: 1.2, arrowcolor: "#c9a85f",
        ax: 22, ay: 0, xanchor: "left", align: "left",
        font: { color: "#6f5420", size: 12.5 },
        bgcolor: "#fbf5e6", bordercolor: "#dcc48f", borderwidth: 1, borderpad: 5
      });
    }
    window.Plotly.react("ov-trend", traces, {
      font: BASE_FONT,
      margin: { t: 10, b: 40, l: 55, r: partialIndex >= 0 ? 175 : 20 },
      annotations,
      // Plot area ends just past the last year so gridlines stop there.
      xaxis: { showgrid: false, range: [years[0] - 0.4, years[years.length - 1] + 0.3], dtick: 2 },
      yaxis: { title: "studies", tickformat: ",d", dtick: 1000, gridcolor: "#eeebe3", zeroline: false, rangemode: "tozero" },
      plot_bgcolor: "rgba(0,0,0,0)",
      paper_bgcolor: "rgba(0,0,0,0)"
    }, PLOTLY_CFG);
  }

  function renderCumulativeTrend(years, annual, markerColors, partialIndex, chips, note) {
    const cum = [];
    let running = 0;
    for (const n of annual) cum.push(running += n);
    const total = cum[cum.length - 1];
    // Same definitions as fig_growth.png: the half-way year uses complete years
    // only; the reference continues the first three years' average annual output.
    const fullIdx = years.map((y, i) => i).filter(i => years[i] !== 2026);
    const lastFull = fullIdx[fullIdx.length - 1];
    const totalFull = cum[lastFull];
    const halfIdx = cum.findIndex(c => c >= totalFull / 2);
    const halfYear = years[halfIdx];
    const earlyRate = (annual[0] + annual[1] + annual[2]) / 3;
    const ref = years.map((y, i) => earlyRate * (i + 1));
    const growth = total / Math.max(1, cum[0]);
    const vsRef = totalFull / ref[lastFull];
    const earlySpan = `${years[0]}–${String(years[2]).slice(2)}`;

    if (chips) {
      chips.hidden = false;
      chips.textContent = "";
      for (const [value, text] of [
        [growth.toFixed(1) + "×", `growth in cumulative studies since ${years[0]}`],
        [String(halfYear), `half of all ${years[0]}–${String(years[lastFull]).slice(2)} studies were published in ${halfYear} or later`],
        [vsRef.toFixed(1) + "×", `more studies by ${years[lastFull]} than if output had stayed at its ${earlySpan} rate`]
      ]) {
        const chip = el("div", "trend-chip");
        const v = el("strong");
        v.textContent = value;
        const t = el("span");
        t.textContent = text;
        chip.append(v, t);
        chips.appendChild(chip);
      }
    }
    if (note) note.textContent = "Running total of studies by publication year. Dashed line: where the total " +
      `would be if yearly output had stayed at its ${earlySpan} average. 2026 is a partial year ` +
      "(searches were run in mid-2026).";

    const pctOfAll = cum.map(c => 100 * c / total);
    const traces = [
      {
        x: years, y: ref,
        mode: "lines", type: "scatter", showlegend: false,
        line: { color: "#8a93a0", width: 1.6, dash: "dash" },
        hovertemplate: `If output had stayed at the ${earlySpan} rate: %{y:,.0f}<extra></extra>`
      },
      {
        x: years, y: cum,
        mode: "lines+markers", type: "scatter", showlegend: false,
        line: { color: ACCENT, width: 3, shape: "spline", smoothing: 0.45 },
        marker: { color: markerColors, size: 7, line: { color: "white", width: 1 } },
        fill: "tozeroy", fillcolor: "rgba(31,95,168,.12)",
        fillgradient: {
          type: "horizontal",
          colorscale: [[0, "rgba(31,95,168,.04)"], [1, "rgba(31,95,168,.22)"]]
        },
        customdata: pctOfAll,
        hovertemplate: "By %{x}: %{y:,} studies<br>%{customdata:.0f}% of all studies in the map<extra></extra>"
      }
    ];
    const refLabelIdx = Math.round(years.length * 0.62);
    const annotations = [
      {
        x: years[refLabelIdx], y: ref[refLabelIdx], xref: "x", yref: "y",
        text: `if output had stayed at its ${earlySpan} rate`,
        showarrow: false, yanchor: "bottom", yshift: 4, font: { color: "#6b7280", size: 11.5 }
      },
      {
        x: halfYear, y: cum[halfIdx], xref: "x", yref: "y",
        text: `<b>Half of all studies</b><br>published ${halfYear} or later`,
        showarrow: true, arrowhead: 0, arrowwidth: 1.2, arrowcolor: "#1f5fa8",
        ax: -95, ay: -38, align: "left",
        font: { color: "#1a4e8a", size: 12 },
        bgcolor: "#f0f6fc", bordercolor: "#b9d0ea", borderwidth: 1, borderpad: 5
      }
    ];
    const shapes = [{
      type: "line", xref: "x", yref: "y", x0: halfYear, x1: halfYear, y0: 0, y1: cum[halfIdx],
      line: { color: "#1f5fa8", width: 1, dash: "dot" }
    }];
    if (partialIndex >= 0) {
      traces.push({
        x: [2026], y: [cum[partialIndex]],
        mode: "markers", type: "scatter", showlegend: false, cliponaxis: false,
        marker: { symbol: "triangle-up", color: "#b08d3e", size: 13, line: { color: "white", width: 1 } },
        hovertemplate: "By 2026: %{y:,} studies<br>Partial year: searches were run in mid-2026<extra></extra>"
      });
      annotations.push({
        x: 2026, y: cum[partialIndex], xref: "x", yref: "y",
        text: "<b>2026: partial year</b><br>searches run mid-2026",
        showarrow: true, arrowhead: 0, arrowwidth: 1.2, arrowcolor: "#c9a85f",
        ax: 22, ay: 0, xanchor: "left", align: "left",
        font: { color: "#6f5420", size: 12.5 },
        bgcolor: "#fbf5e6", bordercolor: "#dcc48f", borderwidth: 1, borderpad: 5
      });
    }
    window.Plotly.react("ov-trend", traces, {
      font: BASE_FONT,
      margin: { t: 10, b: 40, l: 60, r: partialIndex >= 0 ? 175 : 20 },
      annotations,
      shapes,
      xaxis: { showgrid: false, range: [years[0] - 0.4, years[years.length - 1] + 0.3], dtick: 2 },
      yaxis: { title: "cumulative studies", tickformat: ",d", dtick: 10000, gridcolor: "#eeebe3", zeroline: false, rangemode: "tozero" },
      plot_bgcolor: "rgba(0,0,0,0)",
      paper_bgcolor: "rgba(0,0,0,0)"
    }, PLOTLY_CFG);
  }

  // A theme card (image, title, count, short description) for the index or a group view.
  function thematicCard(titleText, blurb, imageFile, countText, onClick) {
    const card = el("button", "thematic-card");
    card.type = "button";
    const img = el("img", "thematic-card-image");
    img.src = "figures/" + imageFile + "?v=" + BUILD;
    img.alt = "";
    img.loading = "lazy";
    const body = el("div", "thematic-card-body");
    const title = el("h2", "thematic-card-title");
    title.textContent = titleText;
    const count = el("div", "thematic-card-count");
    count.textContent = countText;
    const description = el("p", "thematic-card-description");
    const fullBlurb = blurb.replace(/\s+/g, " ").trim();
    description.textContent = fullBlurb.length > 155 ? fullBlurb.slice(0, 152) + "..." : fullBlurb;
    const arrow = el("span", "thematic-card-arrow");
    arrow.textContent = "→";
    arrow.setAttribute("aria-hidden", "true");
    body.append(title, count, description, arrow);
    card.append(img, body);
    card.addEventListener("click", onClick);
    return card;
  }

  // Group view: the group's sections as theme cards.
  function showGroup(group, returnTo = null) {
    $("gal-index").style.display = "none";
    $("gal-section").style.display = "block";
    sectionReturnTo = returnTo;
    $("gal-back").innerHTML = returnTo === "overview" ? "&larr; Back to Overview" : "&larr; All themes";
    $("gal-sec-title").textContent = group.title;
    $("gal-sec-blurb").textContent = group.blurb;
    $("gal-sec-extra").textContent = "";
    const grid = $("gal-sec-grid");
    grid.textContent = "";
    grid.classList.remove("fig-grid-single");
    grid.classList.add("group-grid");
    for (const title of group.members) {
      const i = GALLERY.findIndex(x => x.title === title);
      if (i < 0) continue;
      const sec = GALLERY[i];
      grid.appendChild(thematicCard(sectionDisplayTitle(sec), sec.blurb, thumbnailOf(sec), sec.figs.length + " figures",
        () => showSection(i, { group })));
    }
    window.scrollTo(0, 0);
  }

  function renderGalleryIndex() {
    const idx = $("gal-section-index");
    const menu = $("thematic-menu");
    idx.textContent = "";
    menu.textContent = "";
    const shownGroups = new Set();
    GALLERY.forEach((sec, i) => {
      const group = groupOf(sec.title);
      if (group) {
        if (shownGroups.has(group)) return;
        shownGroups.add(group);
        const members = group.members.map(t => GALLERY.find(x => x.title === t)).filter(Boolean);
        idx.appendChild(thematicCard(group.title, group.blurb, thumbnailOf(sec),
          members.reduce((n, m) => n + m.figs.length, 0) + " figures in " + members.length + " sections",
          () => showGroup(group)));
        const item = el("button", "nav-theme-link");
        item.type = "button";
        item.setAttribute("role", "menuitem");
        item.textContent = group.title;
        item.addEventListener("click", () => {
          closeThematicMenu();
          switchTab("gallery");
          showGroup(group);
        });
        menu.appendChild(item);
        return;
      }
      const card = el("button", "thematic-card");
      card.type = "button";
      const img = el("img", "thematic-card-image");
      img.src = "figures/" + thumbnailOf(sec) + "?v=" + BUILD;
      img.alt = "";
      img.loading = "lazy";
      const body = el("div", "thematic-card-body");
      const title = el("h2", "thematic-card-title");
      title.textContent = sectionDisplayTitle(sec);
      const count = el("div", "thematic-card-count");
      count.textContent = sec.figs.length + " figures";
      const description = el("p", "thematic-card-description");
      const fullBlurb = sec.blurb.replace(/\s+/g, " ").trim();
      description.textContent = fullBlurb.length > 155 ? fullBlurb.slice(0, 152) + "..." : fullBlurb;
      const arrow = el("span", "thematic-card-arrow");
      arrow.textContent = "→";
      arrow.setAttribute("aria-hidden", "true");
      body.appendChild(title);
      body.appendChild(count);
      body.appendChild(description);
      body.appendChild(arrow);
      card.appendChild(img);
      card.appendChild(body);
      card.addEventListener("click", () => showSection(i));
      idx.appendChild(card);

      const item = el("button", "nav-theme-link");
      item.type = "button";
      item.setAttribute("role", "menuitem");
      item.textContent = sectionDisplayTitle(sec);
      item.addEventListener("click", () => {
        closeThematicMenu();
        switchTab("gallery");
        showSection(i);
      });
      menu.appendChild(item);
    });
  }

  // Where the section's back link leads: null = theme index, "overview" =
  // back to the Overview card the user clicked.
  let sectionReturnTo = null;

  function showSection(i, returnTo = null) {
    const sec = GALLERY[i];
    sectionReturnTo = returnTo;
    $("gal-back").innerHTML = returnTo === "overview" ? "&larr; Back to Overview"
      : returnTo && returnTo.group ? "&larr; " + returnTo.group.title
      : "&larr; All themes";
    $("gal-sec-grid").classList.remove("group-grid");
    $("gal-index").style.display = "none";
    $("gal-section").style.display = "block";
    $("gal-sec-title").textContent = sectionDisplayTitle(sec);
    $("gal-sec-blurb").textContent = sec.blurb.replace(/\s+/g, " ").trim();
    const extra = $("gal-sec-extra");
    extra.textContent = "";
    if (sec.title === "Methods & data") {
      const box = el("div", "value-box section-analysis-card");
      fillAnalysisApproachCard(box);
      extra.appendChild(box);
    }
    if (sec.title === "Geographic coverage") {
      const box = el("div", "value-box section-analysis-card geo-scope-card");
      fillGeoScopeCard(box);
      extra.appendChild(box);
    }
    const methodNote = SECTION_METHOD_NOTES[sec.title];
    if (methodNote) {
      const box = el("details", "method-note");
      const summary = el("summary");
      summary.textContent = methodNote.summary;
      box.appendChild(summary);
      for (const html of methodNote.paragraphs) {
        const para = el("p");
        para.innerHTML = html;
        box.appendChild(para);
      }
      extra.appendChild(box);
    }
    if (SECTION_TILE_COPIES[sec.title]) {
      const copy = cloneOverviewTile(SECTION_TILE_COPIES[sec.title], !SECTION_COPIES_WITHOUT_HELP.has(sec.title));
      if (copy) extra.appendChild(copy);
    }
    if (sec.title === "Financing functions & outcomes") {
      const links = el("div", "scope-links");
      const label = el("span", "scope-links-label");
      label.textContent = "How these categories are defined:";
      links.appendChild(label);
      for (const [text, panel] of [
        ["Financing function definitions", "topics"],
        ["Definitions of outcomes studied", "outcomes"]
      ]) {
        const link = el("button", "scope-link");
        link.type = "button";
        link.innerHTML = text + ' <span aria-hidden="true">&rarr;</span>';
        link.addEventListener("click", () => openScopePanel(panel, sec.title));
        links.appendChild(link);
      }
      extra.appendChild(links);
    }
    renderFigureGrid(sec, $("gal-sec-grid"));
    window.scrollTo(0, 0);
  }

  // Figures drawn at least this many pixels wide are treated as dense, wide figures.
  const WIDE_FIGURE_MIN_PX = 2300;

  // Interactive figures are whole HTML pages (e.g. fig_glance_regions.html): shown
  // full width in an iframe, never as a thumbnail.
  const isPageFigure = file => file.endsWith(".html");
  const thumbnailOf = sec => (sec.figs.find(f => !isPageFigure(f.file)) || sec.figs[0]).file;

  function renderPageFigureCard(f, grid) {
    const card = el("div", "fig-card fig-card-wide");
    card.style.gridColumn = "1 / -1";
    const frame = el("iframe");
    frame.src = "figures/" + f.file + "?v=" + BUILD;
    frame.title = f.title;
    frame.loading = "lazy";
    frame.style.cssText = "display:block;width:100%;height:1900px;border:0;background:#f7f3ec;";
    // Grow the frame to its page's height (same origin when served; keeps the fallback otherwise).
    const fit = () => {
      try { frame.style.height = frame.contentDocument.documentElement.scrollHeight + "px"; } catch (e) { /* cross-origin */ }
    };
    frame.addEventListener("load", () => { fit(); setTimeout(fit, 1500); });
    window.addEventListener("resize", fit);
    const body = el("div", "fig-body");
    const ft = el("div", "fig-title");
    ft.textContent = f.title;
    const fc = el("div", "fig-caption");
    fc.textContent = f.caption.replace(/\s+/g, " ").trim();
    const open = el("a", "fig-download");
    open.href = frame.src;
    open.target = "_blank";
    open.rel = "noopener";
    open.innerHTML = '<span aria-hidden="true">&#8599;</span> Open full page';
    body.append(ft, fc, figureNotes(f), open);
    card.append(frame, body);
    grid.appendChild(card);
  }

  // Figures shown together as one card with mini-tabs (in this order).
  const FIGURE_TAB_GROUPS = [{
    files: ["fig_worldmap.png", "fig_map_growth.png", "fig_map_method.png"],
    tabs: ["Countries studied", "How recent the research is", "Most common analysis approach"]
  }, {
    files: ["fig_function_time_lines.png", "fig_method_stream.png"],
    tabs: ["Share of studies", "Number of studies"]


  }, {
    files: ["fig_topicmap.png", "fig_topicmap_income.png"],
    tabs: ["All topics", "Country income groups studied"]
  }, {
    files: ["fig_topic_landscape.png", "fig_topic_landscape_treemap.png"],
    tabs: ["Circular view", "Treemap view"]
  }, {
    files: ["fig_disease_method.png", "fig_funder_opportunity.png"],
    tabs: ["Financing functions studied", "More or less research attention"]
  }, {
    files: ["fig_transition.png", "fig_funder_trajectory.png", "fig_map_disease.png"],
    tabs: ["Changes in disease areas", "Compare publication periods", "Countries studied"]
  }, {
    // Same top funders and the same heatmap layout, so switching changes content only.
    files: ["fig_funder_function_heatmap.png", "fig_funder_outcome_heatmap.png"],
    tabs: ["Financing functions", "Outcomes studied"]
  }];

  function renderTabbedFigureCard(group, figs, grid) {
    const card = el("div", "fig-card fig-card-tabbed");
    const tabs = el("div", "fig-tabs");
    tabs.setAttribute("role", "tablist");
    const img = el("img");
    img.loading = "lazy";
    const body = el("div", "fig-body");
    const ft = el("div", "fig-title");
    const fc = el("div", "fig-caption");
    const notes = el("div");
    let current = figs[0];
    const dl = el("button", "fig-download");
    dl.type = "button";
    dl.innerHTML = '<span aria-hidden="true">&#10515;</span> Download';
    dl.title = "Download this figure as a PNG with a citation";
    dl.addEventListener("click", async event => {
      event.stopPropagation();
      dl.disabled = true;
      try { await downloadFigure(current.file, current.title); } finally { dl.disabled = false; }
    });
    const show = f => {
      current = f;
      img.src = "figures/" + f.file + "?v=" + BUILD;
      img.alt = f.title;
      ft.textContent = f.title;
      fc.textContent = f.caption.replace(/\s+/g, " ").trim();
      notes.replaceChildren(figureNotes(f));
      for (const b of tabs.querySelectorAll(".fig-tab")) {
        const on = b.dataset.file === f.file;
        b.classList.toggle("active", on);
        b.setAttribute("aria-selected", String(on));
      }
    };
    // A visible "N views" label so readers can tell the tabs switch the figure.
    const label = el("span", "fig-tabs-label");
    label.innerHTML = '<span aria-hidden="true">&#8644;</span> ' + figs.length + " views";
    tabs.appendChild(label);
    figs.forEach((f, i) => {
      const b = el("button", "fig-tab");
      b.type = "button";
      b.dataset.file = f.file;
      b.setAttribute("role", "tab");
      b.title = "Show this view";
      b.textContent = group.tabs[group.files.indexOf(f.file)] || f.title;
      b.addEventListener("click", () => show(f));
      // Left/right arrow keys move between views.
      b.addEventListener("keydown", event => {
        if (event.key !== "ArrowRight" && event.key !== "ArrowLeft") return;
        event.preventDefault();
        const next = (i + (event.key === "ArrowRight" ? 1 : figs.length - 1)) % figs.length;
        show(figs[next]);
        tabs.querySelectorAll(".fig-tab")[next].focus();
      });
      tabs.appendChild(b);
    });
    img.addEventListener("click", () => openModal(current.file));
    img.addEventListener("load", () => {
      card.classList.toggle("fig-card-wide", img.naturalWidth >= WIDE_FIGURE_MIN_PX);
    });
    body.append(ft, fc, notes, dl);
    card.append(tabs, img, body);
    grid.appendChild(card);
    show(figs[0]);
  }

  // Original figures shown side by side in one full-width card: each row lists the
  // figures that sit next to each other.
  const FIGURE_PANEL_GROUPS = [{
    title: "Financing functions and outcomes studied",
    // One figure shows the outcome domains with "Other" unpacked into its themes, with a
    // "why Other" button above it that opens the plain-language note.
    rows: [["fig_function_bar.png", "fig_function_second_opinion_v2_2.png"], ["fig_outcome_combined.png"],
      ["fig_function_outcome_themes.png"]],
    rowIntros: { 1: () => otherOutcomeExplainer() }
  }];

  function otherOutcomeExplainer() {
    const x = OTHER_OUTCOME_EXPLAINER;
    const wrap = el("div", "other-explainer-wrap");
    const toggle = el("button", "other-explainer-toggle");
    toggle.type = "button";
    toggle.setAttribute("aria-expanded", "false");
    toggle.innerHTML = '<span class="other-explainer-icon" aria-hidden="true">?</span>';
    toggle.append(x.title);
    const box = el("div", "other-explainer");
    box.id = "other-explainer-details";
    box.hidden = true;
    toggle.setAttribute("aria-controls", box.id);
    toggle.addEventListener("click", () => {
      box.hidden = !box.hidden;
      toggle.setAttribute("aria-expanded", String(!box.hidden));
    });
    const intro = el("p");
    intro.textContent = x.intro;
    const list = el("dl", "other-explainer-list");
    for (const item of x.items) {
      const dt = el("dt");
      dt.textContent = item.theme + " (" + item.n + ")";
      const near = el("span", "other-explainer-near");
      near.textContent = "Sounds like: " + item.near;
      dt.appendChild(near);
      const dd = el("dd");
      dd.textContent = item.why;
      list.append(dt, dd);
    }
    const outro = el("p", "other-explainer-outro");
    outro.textContent = x.outro + " ";
    const link = el("button", "other-explainer-link");
    link.type = "button";
    link.textContent = "Read the full definitions of outcomes studied";
    link.addEventListener("click", () => openScopePanel("outcomes", "Financing functions & outcomes"));
    outro.appendChild(link);
    box.append(intro, list, outro);
    wrap.append(toggle, box);
    return wrap;
  }

  function renderPanelFigureCard(group, figsByFile, sec, grid) {
    const card = el("div", "fig-card fig-card-panels");
    const head = el("div", "fig-panels-head");
    const title = el("div", "fig-title");
    title.textContent = group.title;
    head.appendChild(title);
    card.appendChild(head);
    group.rows.forEach((row, rowIndex) => {
      if (group.rowIntros && group.rowIntros[rowIndex]) card.appendChild(group.rowIntros[rowIndex]());
      const rowEl = el("div", "fig-panels-row");
      // Technical-only figures collapse into a full-width strip under the row, not a side panel.
      const technical = [];
      for (const file of row) {
        const f = figsByFile[file];
        if (!f) continue;
        const panel = el("div", "fig-panel");
        const img = el("img");
        img.src = "figures/" + f.file + "?v=" + BUILD;
        img.alt = f.title;
        img.loading = "lazy";
        img.title = "Click to enlarge";
        img.addEventListener("click", () => openModal(f.file));
        const foot = el("div", "fig-panel-foot");
        const name = el("span", "fig-panel-name");
        name.textContent = f.title;
        const dl = downloadButton(f.file, f.title);
        dl.classList.add("fig-download-small");
        foot.append(name, dl);
        panel.append(img, foot, figureNotes(f, true));
        if (f.technical_only) {
          const details = el("details", "figure-technical-notes");
          const summary = el("summary");
          summary.textContent = "Classification check (technical notes)";
          details.appendChild(summary);
          while (panel.firstChild) details.appendChild(panel.firstChild);
          panel.appendChild(details);
          panel.classList.add("fig-panel-technical");
          technical.push(panel);
          continue;
        }
        rowEl.appendChild(panel);
      }
      // A lone figure is capped and centred instead of stretching across the card.
      rowEl.classList.toggle("fig-panels-row-single", rowEl.children.length === 1);
      card.appendChild(rowEl);
      for (const panel of technical) card.appendChild(panel);
    });
    if (UNCLEAR_FOOTNOTE_SECTIONS.has(sec.title)) {
      const body = el("div", "fig-body");
      const note = el("div", "fig-footnote");
      note.textContent = OUTCOME_CATEGORY_NOTE;
      body.append(note);
      card.appendChild(body);
    }
    grid.appendChild(card);
  }

  const STACKED_SECTIONS = new Set(["Financing functions & outcomes"]);

  function renderFigureGrid(sec, grid) {
    grid.textContent = "";
    // A lone figure (e.g. the combined Methods & data figure) gets the full width.
    grid.classList.toggle("fig-grid-single", sec.figs.length === 1);
    // Sections whose cards are stacked one per row at the same width.
    grid.classList.toggle("fig-grid-stack", STACKED_SECTIONS.has(sec.title));
    const doneGroups = new Set();
    for (const f of sec.figs) {
      if (isPageFigure(f.file)) {
        renderPageFigureCard(f, grid);
        continue;
      }
      const panelGroup = FIGURE_PANEL_GROUPS.find(g => g.rows.some(r => r.includes(f.file)));
      if (panelGroup) {
        if (doneGroups.has(panelGroup)) continue;
        doneGroups.add(panelGroup);
        const figsByFile = Object.fromEntries(sec.figs.map(x => [x.file, x]));
        renderPanelFigureCard(panelGroup, figsByFile, sec, grid);
        continue;
      }
      const group = FIGURE_TAB_GROUPS.find(g => g.files.includes(f.file));
      if (group) {
        if (doneGroups.has(group)) continue;
        doneGroups.add(group);
        const members = group.files
          .map(file => sec.figs.find(x => x.file === file))
          .filter(Boolean);
        if (members.length > 1) {
          renderTabbedFigureCard(group, members, grid);
          continue;
        }
      }
      const card = el("div", "fig-card");
      const img = el("img");
      img.src = "figures/" + f.file + "?v=" + BUILD;
      img.alt = f.title;
      img.loading = "lazy";
      img.addEventListener("click", () => openModal(f.file));
      // Dense, wide figures span two columns so they don't shrink to a thumbnail.
      // content.json can force it with layout: "wide" or "normal".
      if (f.layout === "wide") card.classList.add("fig-card-wide");
      else if (f.layout !== "normal") {
        img.addEventListener("load", () => {
          card.classList.toggle("fig-card-wide", img.naturalWidth >= WIDE_FIGURE_MIN_PX);
        }, { once: true });
      }
      card.appendChild(img);
      const body = el("div", "fig-body");
      const ft = el("div", "fig-title");
      ft.textContent = f.title;
      const fc = el("div", "fig-caption");
      fc.textContent = f.caption.replace(/\s+/g, " ").trim();
      body.appendChild(ft);
      body.appendChild(fc);
      body.appendChild(figureNotes(f));
      if (UNCLEAR_FOOTNOTE_SECTIONS.has(f.sourceSectionTitle || sec.title)
          && !FIGURES_WITH_OWN_UNCLEAR_NOTE.has(f.file)) {
        const note = el("div", "fig-footnote");
        note.textContent = OTHER_OUTCOME_NOTE_FIGURES.has(f.file)
          ? OUTCOME_CATEGORY_NOTE
          : UNCLEAR_FOOTNOTE;
        body.appendChild(note);
      }
      if (OTHER_OUTCOME_NOTE_FIGURES.has(f.file) && !FIGURES_WITH_OTHER_THEMES.has(f.file)) {
        const note = el("div", "fig-footnote other-outcome-note");
        note.textContent = OTHER_OUTCOME_NOTE;
        body.appendChild(note);
      }
      body.appendChild(downloadButton(f.file, f.title));
      card.appendChild(body);
      grid.appendChild(card);
    }
  }

  function hideSection() {
    $("gal-section").style.display = "none";
    $("gal-index").style.display = "block";
    sectionReturnTo = null;
    $("gal-back").innerHTML = "&larr; All themes";
  }

  function goBackFromSection() {
    const toOverview = sectionReturnTo === "overview";
    const toGroup = sectionReturnTo && sectionReturnTo.group;
    if (toGroup) {
      showGroup(toGroup);
      return;
    }
    hideSection();
    if (toOverview) {
      switchTab("overview");
      $("ov-tiles").scrollIntoView({ block: "center" });
    } else {
      window.scrollTo(0, 0);
    }
  }

  function closeThematicMenu() {
    $("thematic-nav").classList.remove("open");
    $("thematic-toggle").setAttribute("aria-expanded", "false");
    $("thematic-menu").hidden = true;
  }

  // Methods selection funnel: rows from content.json. `records`
  // strings arrive final-formatted (incl. Unicode minus U+2212); the strong
  // flag renders label and records in <strong> elements (textContent only).
  function renderFunnel() {
    const tb = $("methods-funnel");
    tb.textContent = "";
    for (const row of db.content.funnel) {
      const tr = document.createElement("tr");
      for (const text of [row.label, row.records]) {
        const td = document.createElement("td");
        if (row.strong) {
          const s = document.createElement("strong");
          s.textContent = text;
          td.appendChild(s);
        } else {
          td.textContent = text;
        }
        tr.appendChild(td);
      }
      tb.appendChild(tr);
    }
  }

  function makeRadios(containerId, name, choices) {
    const c = $(containerId);
    c.textContent = "";
    choices.forEach((ch, i) => {
      const lab = el("label");
      const inp = el("input");
      inp.type = "radio";
      inp.name = name;
      inp.value = ch;
      inp.checked = i === 0;
      inp.addEventListener("change", () => {
        state.filt[name.slice(2)] = ch;
        refreshExplorer();
      });
      lab.appendChild(inp);
      lab.appendChild(document.createTextNode(ch));
      c.appendChild(lab);
    });
  }

  // counts (optional) adds "(n)" after each option, e.g. studies per funder.
  function makeMultiSelect(id, options, placeholder, key, counts) {
    const sel = $(id);
    options.forEach((o, i) => {
      const opt = document.createElement("option");
      opt.value = o;
      opt.textContent = counts ? `${o} (${fmtNum(counts[i])})` : o;
      sel.appendChild(opt);
    });
    state.ts[key] = new window.TomSelect(sel, {
      plugins: ["remove_button"],
      placeholder: placeholder,
      allowEmptyOption: false,
      // Keep the data order (most studies first), also among search matches.
      sortField: [{ field: "$order" }, { field: "$score" }],
      onChange: vals => {
        state.filt[key] = Array.isArray(vals) ? vals.slice() : (vals ? [vals] : []);
        refreshExplorer();
      }
    });
  }

  function setupExplorerControls() {
    const m = db.dict.meta;
    state.filt = {
      years: db.years.slice(),
      income: [], region: [], function: [], outcome: [], design: [], funder: [], language: [],
      analysis: "All", datatype: "All", datasource: "All", scope: "All"
    };

    const slider = $("x-years");
    window.noUiSlider.create(slider, {
      start: db.years,
      connect: true,
      step: 1,
      range: { min: db.years[0], max: db.years[1] }
    });
    const readout = $("x-years-readout");
    const setReadout = () => {
      readout.textContent = state.filt.years[0] + " – " + state.filt.years[1];
    };
    setReadout();
    const debouncedYears = debounce(() => refreshExplorer(), 250);
    slider.noUiSlider.on("update", (values) => {
      state.filt.years = [Math.round(+values[0]), Math.round(+values[1])];
      setReadout();
      debouncedYears();
    });

    makeMultiSelect("x-income", db.incOrder, "All groups", "income");
    makeMultiSelect("x-region", db.dict.REGIONS, "All regions", "region");
    makeMultiSelect("x-function", db.function_grps, "All functions", "function");
    makeMultiSelect("x-outcome", db.outcome_grps, "All domains", "outcome");
    makeMultiSelect("x-design", db.levels.study_design, "All designs", "design");
    const sf = db.studyFilters;
    makeMultiSelect("x-funder", sf.funders, "All studies", "funder", sf.funder_n);
    makeMultiSelect("x-language", sf.languages, "All languages", "language", sf.language_n);

    makeRadios("x-analysis", "x_analysis", ["All", "Quantitative", "Qualitative", "Mixed methods"]);

    const datatype = $("x-datatype");
    fillSelect(datatype, ["All"].concat(db.levels.data_type));
    datatype.addEventListener("change", () => {
      state.filt.datatype = datatype.value;
      refreshExplorer();
    });

    const datasource = $("x-datasource");
    fillSelect(datasource, ["All"].concat(db.levels.data_source));
    datasource.addEventListener("change", () => {
      state.filt.datasource = datasource.value;
      refreshExplorer();
    });

    const scope = $("x-scope");
    fillSelect(scope, ["All"].concat(db.levels.geo_scope));
    scope.addEventListener("change", () => {
      state.filt.scope = scope.value;
      refreshExplorer();
    });

    $("x-reset").addEventListener("click", () => {
      slider.noUiSlider.set(db.years);
      for (const k of ["income", "region", "function", "outcome", "design", "funder", "language"]) state.ts[k].clear();
      const first = $("x-analysis").querySelector("input");
      first.checked = true;
      state.filt.analysis = "All";
      datatype.value = "All";
      state.filt.datatype = "All";
      datasource.value = "All";
      state.filt.datasource = "All";
      scope.value = "All";
      state.filt.scope = "All";
      state.filt.years = db.years.slice();
      setReadout();
      refreshExplorer();
    });

    const REG = db.registries;
    fillSelect($("x-trend-by"), [...REG.TREND_VARS.keys()], ["Income group (in publication year)"]);
    fillSelect($("x-map-metric"), [...REG.MAP_METRICS.keys()], ["Studies"]);
    fillSelect($("x-comp-var"), [...REG.COMP_VARS.keys()], ["Financing function"]);
    fillSelect($("x-comp-stack"), [...REG.STACK_VARS.keys()], ["None"]);
    const compMode = $("x-comp-mode");
    compMode.textContent = "";
    for (const [lab, val] of [["Count", "n"], ["Share (%)", "pct"]]) {
      const o = document.createElement("option");
      o.value = val;
      o.textContent = lab;
      compMode.appendChild(o);
    }
    fillSelect($("x-scatter-x"), [...REG.SCAT_X.keys()], ["Total DALYs (GBD 2023)"]);
    fillSelect($("x-scatter-y"), [...REG.SCAT_Y.keys()], ["Studies per 100k DALYs"]);

    $("x-download").addEventListener("click", downloadFilteredStudies);
    $("x-trend-by").addEventListener("change", renderTrend);
    $("x-map-metric").addEventListener("change", renderMap);
    $("x-comp-var").addEventListener("change", renderComp);
    $("x-comp-stack").addEventListener("change", renderComp);
    $("x-comp-mode").addEventListener("change", renderComp);
    $("x-scatter-x").addEventListener("change", renderScatter);
    $("x-scatter-y").addEventListener("change", renderScatter);
  }

  // "Download filtered studies (CSV)": one row per study matching the Explorer filters.
  // Authors/journals/DOIs live in data/study_meta.json; titles and abstracts of every study
  // in data/text/ (chunks of 2,000 studies, from scripts/build_study_text.py). Both are
  // fetched only on click, and only the text chunks the selected studies fall in.
  let studyMetaPromise = null;
  let studyTextIndexPromise = null;
  const studyTextChunks = new Map();

  // onBytes (optional) is called with the size of each piece as it arrives, for the
  // download progress display.
  function fetchJson(path, onBytes = null) {
    return fetch(path + "?v=" + BUILD).then(async r => {
      if (!r.ok) throw new Error("failed to load " + path + ": " + r.status);
      if (!onBytes || !r.body) return r.json();
      const reader = r.body.getReader();
      const parts = [];
      for (;;) {
        const { done, value } = await reader.read();
        if (done) break;
        parts.push(value);
        onBytes(value.length);
      }
      return JSON.parse(await new Blob(parts).text());
    });
  }

  // study_meta.json, loaded once and shared by the CSV download and the study list in
  // country profiles. A failed load is forgotten so the next click tries again.
  function loadStudyMeta(onBytes = null) {
    if (!studyMetaPromise) {
      studyMetaPromise = fetchJson("data/study_meta.json", onBytes);
      studyMetaPromise.catch(() => { studyMetaPromise = null; });
    }
    return studyMetaPromise;
  }

  // Publication link for study s: the DOI if there is one, else the recorded URL.
  function studyLink(meta, s) {
    const doi = meta.doi[s];
    if (doi) return { doi: true, href: "https://doi.org/" + doi, text: doi };
    const url = meta.url[s];
    if (url && /^https?:\/\//i.test(url)) return { doi: false, href: url, text: url };
    return null;
  }

  // Progress of the files a CSV download needs: files done out of files needed, and MB
  // received. Files already loaded by an earlier download count as done straight away.
  function downloadProgress(bar, label) {
    let total = 0, done = 0, bytes = 0;
    const show = () => {
      bar.max = Math.max(1, total);
      bar.value = done;
      label.textContent = "Loading study details: " + done + " of " + total + " files ("
        + (bytes / 1e6).toFixed(1) + " MB)";
    };
    return {
      track(p) {
        total++;
        show();
        p.then(() => { done++; show(); }, () => {});
        return p;
      },
      bytes(n) { bytes += n; show(); }
    };
  }

  // Returns { title(s), abstract(s) } lookups by study index s for the given studies.
  async function loadStudyText(studies, progress) {
    if (!studyTextIndexPromise) studyTextIndexPromise = fetchJson("data/text/index.json");
    let index;
    try {
      index = await studyTextIndexPromise;
    } catch (err) {
      studyTextIndexPromise = null;
      throw err;
    }
    const needed = [...new Set(studies.map(s => Math.floor(s / index.chunk)))];
    for (const k of needed) {
      if (!studyTextChunks.has(k)) {
        const p = fetchJson("data/text/" + index.files[k], progress.bytes);
        studyTextChunks.set(k, p);
        p.catch(() => studyTextChunks.delete(k));
      }
      progress.track(studyTextChunks.get(k));
    }
    const chunks = new Map();
    await Promise.all(needed.map(async k => chunks.set(k, await studyTextChunks.get(k))));
    const pick = (s, field) => {
      const c = chunks.get(Math.floor(s / index.chunk));
      return c ? c[field][s - c.start] || "" : "";
    };
    return { title: s => pick(s, "t"), abstract: s => pick(s, "a") };
  }

  function csvCell(v) {
    const t = v == null ? "" : String(v);
    return /[",\r\n]/.test(t) ? '"' + t.replace(/"/g, '""') + '"' : t;
  }

  function studyTagLists(table, groups) {
    const out = new Map();
    for (let i = 0; i < table.s.length; i++) {
      const s = table.s[i];
      if (!out.has(s)) out.set(s, []);
      const name = groups[table.g[i]];
      if (!out.get(s).includes(name)) out.get(s).push(name);
    }
    return out;
  }

  async function downloadFilteredStudies() {
    const btn = $("x-download");
    const status = $("x-download-status");
    const rows = state.result.studies;
    if (!rows.length) {
      status.textContent = "No studies match the current filters.";
      return;
    }
    const progressBox = $("x-download-progress");
    const progressBar = progressBox.querySelector("progress");
    const progressLabel = progressBox.querySelector("span");
    btn.disabled = true;
    status.textContent = "Preparing " + fmtNum(rows.length) + " studies with titles and abstracts…";
    progressBox.hidden = false;
    const progress = downloadProgress(progressBar, progressLabel);
    try {
      progress.track(loadStudyMeta(progress.bytes));
      const [meta, text] = await Promise.all([loadStudyMeta(), loadStudyText(rows, progress)]);
      progressBar.removeAttribute("value");  // indeterminate while the file is built
      progressLabel.textContent = "Building the CSV file…";
      await new Promise(resolve => setTimeout(resolve, 30));  // let the label show first
      const st = db.studies;
      const lv = db.levels;
      const functions = studyTagLists(db.function, db.function_grps);
      const outcomes = studyTagLists(db.outcome, db.outcome_grps);
      // study -> geo rows, so each country keeps its income group in the publication year
      const geoRowsOf = new Map();
      for (let i = 0; i < db.geo.s.length; i++) {
        const s = db.geo.s[i];
        if (!geoRowsOf.has(s)) geoRowsOf.set(s, new Map());
        if (!geoRowsOf.get(s).has(db.geo.c[i])) geoRowsOf.get(s).set(db.geo.c[i], i);  // a country named twice counts once
      }
      const header = ["record_id", "year", "title", "authors", "journal", "doi", "link",
        "financing_functions", "outcome_domains", "study_design", "type_of_analysis", "data_type",
        "data_source", "unit_of_observation", "geographic_scope", "countries",
        "country_income_groups_in_publication_year", "country_who_regions", "abstract"];
      const lines = [header.join(",")];
      for (const s of rows) {
        const gi = [...(geoRowsOf.get(s) || new Map()).values()];
        const doi = meta.doi[s];
        lines.push([
          st.id[s], st.year[s], text.title(s), meta.authors[s], meta.journal[s], doi,
          doi ? "https://doi.org/" + doi : meta.url[s],
          (functions.get(s) || []).join("; "), (outcomes.get(s) || []).join("; "),
          lv.study_design[st.study_design[s]], lv.type_of_analysis[st.type_of_analysis[s]],
          lv.data_type[st.data_type[s]], lv.data_source[st.data_source[s]],
          lv.unit_of_observation[st.unit_of_observation[s]], lv.geo_scope[st.geo_scope[s]],
          gi.map(i => db.countries[db.geo.c[i]].country).join("; "),
          gi.map(i => (db.geoIncome ? db.geoIncome[i] : db.incomeOf[db.geo.c[i]]) || "unknown").join("; "),
          gi.map(i => db.regionOf[db.geo.c[i]] || "unknown").join("; "),
          text.abstract(s)
        ].map(csvCell).join(","));
      }
      // BOM so Excel opens the UTF-8 file with accents intact.
      const blob = new Blob(["\ufeff" + lines.join("\r\n")], { type: "text/csv;charset=utf-8" });
      const link = document.createElement("a");
      link.href = URL.createObjectURL(blob);
      link.download = "hff_studies_filtered_" + new Date().toISOString().slice(0, 10) + ".csv";
      document.body.appendChild(link);
      link.click();
      link.remove();
      setTimeout(() => URL.revokeObjectURL(link.href), 2000);
      status.textContent = "Downloaded " + fmtNum(rows.length) + " studies.";
    } catch (err) {
      console.error(err);
      status.textContent = "Download failed. Please try again.";
    } finally {
      btn.disabled = false;
      progressBox.hidden = true;
    }
  }

  function updateDownloadLabel() {
    const n = state.result ? state.result.studies.length : 0;
    $("x-download").title = "Download the " + fmtNum(n) + " studies matching the current filters as a CSV file";
    $("x-download-status").textContent = fmtNum(n) + " studies match the current filters.";
  }

  function refreshExplorer() {
    state.result = applyFilters(db, state.filt);
    renderValueBoxes();
    renderTrend();
    renderMap();
    renderComp();
    renderScatter();
    renderTable();
    renderStudiesStrip();
    updateDownloadLabel();
  }

  function renderValueBoxes() {
    const v = valueBoxes(db, state.result);
    $("v-studies").textContent = fmtNum(v.v_studies);
    $("v-countries").textContent = fmtNum(v.v_countries);
    $("v-link").textContent = v.v_link_pct == null ? "—" : v.v_link_pct + "%";
    const analysisBox = $("v-analysis");
    analysisBox.textContent = "";
    if (state.result.studies.length) {
      fillAnalysisApproachCard(analysisBox, state.result.studies, false);
    } else {
      const title = el("div", "value-box-title");
      title.textContent = "Type of analysis used in studies";
      const empty = el("div", "value-box-value");
      empty.textContent = "—";
      analysisBox.append(title, empty);
    }
  }

  function hLegend(y) {
    return { orientation: "h", y: y, x: 0 };
  }

  function renderTrend() {
    const label = $("x-trend-by").value;
    const v = db.registries.TREND_VARS.get(label);
    const ser = trendSeries(db, state.result, v);
    const years = Object.keys(ser).map(Number);
    let traces;
    if (v === "none") {
      const span = Math.max(1, years[years.length - 1] - years[0]);
      traces = [{
        x: years, y: years.map(y => ser[y]),
        mode: "lines+markers", type: "scatter",
        line: { color: ACCENT, width: 3, shape: "spline", smoothing: 0.45 },
        marker: { color: years.map(y => rampColor(0.3 + 0.7 * (y - years[0]) / span)), size: 7,
          line: { color: "white", width: 1 } },
        fill: "tozeroy", fillcolor: "rgba(31,95,168,.12)",
        fillgradient: { type: "horizontal", colorscale: [[0, "rgba(31,95,168,.04)"], [1, "rgba(31,95,168,.22)"]] },
        name: "studies", hovertemplate: "%{x}: %{y} studies<extra></extra>"
      }];
    } else {
      let cats;
      let colorMap = null;
      if (v === "income") {
        cats = db.incLv.slice();
        colorMap = db.palInc;
      } else {
        cats = [...new Set(years.flatMap(y => Object.keys(ser[y])))].sort();
      }
      traces = cats.map(cat => ({
        x: years,
        y: years.map(y => (ser[y] && ser[y][cat] != null) ? ser[y][cat] : null),
        mode: "lines+markers", type: "scatter",
        name: shortLabel(cat),
        connectgaps: false,
        line: { width: 2.4, shape: "spline", smoothing: 0.4, color: colorMap ? colorMap[cat] : undefined },
        marker: { size: 5, line: { color: "white", width: 1 } },
        // cat comes from dict levels (developer-curated); escaped anyway —
        // Plotly renders hovertemplate output as HTML.
        hovertemplate: "%{x} · " + esc(cat) + ": %{y} studies<extra></extra>"
      }));
    }
    window.Plotly.react("x-trend", traces, {
      font: BASE_FONT,
      margin: { t: 20, b: 60, l: 60, r: 20 },
      legend: hLegend(-0.18),
      xaxis: { title: null, showgrid: false },
      yaxis: { title: "studies", gridcolor: "#eeebe3", zeroline: false, rangemode: "tozero" },
      plot_bgcolor: "rgba(0,0,0,0)",
      paper_bgcolor: "rgba(0,0,0,0)"
    }, PLOTLY_CFG);
  }

  function renderMap() {
    const label = $("x-map-metric").value;
    const m = db.registries.MAP_METRICS.get(label);
    const rows = state.result.byCountry;
    const isCounts = m === "studies";
    const z = rows.map(r => isCounts ? Math.log10(r.studies + 1) : r[m]);
    // Plotly renders hover text as HTML — country names are data-derived and
    // must be escaped before concatenation.
    const text = rows.map(r => isCounts
      ? esc(r.country) + "<br>" + fmtNum(r.studies) + " studies"
      : esc(r.country) + "<br>" + fmtNum(r.studies) + " studies<br>" +
        (r[m] == null ? "NA" : rRound(r[m], 2)) + " " + esc(label.toLowerCase()));
    const colorscale = isCounts
      ? [[0, "#f1f3f5"], [0.0001, SOFT_RAMP[0]]].concat(SOFT_RAMP.slice(1).map((c, i) => [(i + 1) / (SOFT_RAMP.length - 1), c]))
      : SOFT_RAMP.map((c, i) => [i / (SOFT_RAMP.length - 1), c]);
    const colorbar = isCounts
      ? {
          title: "studies<br>(log)",
          tickvals: [0, 1, 10, 100, 1000].map(x => Math.log10(x + 1)),
          ticktext: ["0", "1", "10", "100", "1000"],
          thickness: 12, len: 0.8
        }
      : { title: label.split(" ").join("<br>"), thickness: 12, len: 0.8 };
    window.Plotly.react("x-map", [{
      type: "choropleth",
      locations: rows.map(r => r.iso3),
      z: z,
      text: text,
      hoverinfo: "text",
      colorscale: colorscale,
      marker: { line: { color: "#ffffff", width: 0.3 } },
      colorbar: colorbar
    }], {
      font: BASE_FONT,
      geo: {
        projection: { type: "robinson" },
        showframe: false,
        showcoastlines: false,
        bgcolor: "rgba(0,0,0,0)"
      },
      margin: { t: 0, b: 0, l: 0, r: 0 }
    }, PLOTLY_CFG);
  }

  function renderComp() {
    const label = $("x-comp-var").value;
    const xv = db.registries.COMP_VARS.get(label);
    const sv = db.registries.STACK_VARS.get($("x-comp-stack").value);
    const mode = $("x-comp-mode").value;
    const res = compCounts(db, state.result, xv, sv, mode);
    const note = (xv === "func_grp" || xv === "outcome_grp") ? " · a study can sit in several groups" : "";
    const annotation = {
      text: label + note, xref: "paper", yref: "paper",
      x: 0, y: 1.06, xanchor: "left", showarrow: false,
      font: { size: 11, color: "#6b7280" }
    };
    let traces, layout;
    if (res.type === "simple") {
      const desc = res.rows;
      const bottomUp = desc.slice().reverse();
      const maxV = Math.max(1, ...desc.map(r => r.v));
      traces = [{
        type: "bar", orientation: "h",
        y: desc.map(r => wrapLabel(shortLabel(r.x), 28)),
        x: desc.map(r => r.v),
        customdata: desc.map(r => r.x),
        marker: { color: desc.map(r => rampColor(0.15 + 0.85 * Math.sqrt(r.v / maxV))) },
        hovertemplate: "%{customdata}: %{x}<extra></extra>"
      }];
      layout = {
        yaxis: {
          categoryorder: "array",
          categoryarray: bottomUp.map(r => wrapLabel(shortLabel(r.x), 28)),
          automargin: true
        },
        xaxis: {
          title: res.pct ? "share of selected studies (%)" : "studies",
          gridcolor: "#eeebe3",
          ticksuffix: res.pct ? "%" : ""
        }
      };
    } else {
      const bottomUp = res.catOrder.slice().reverse();
      traces = res.stacks.map(k => ({
        type: "bar", orientation: "h",
        name: k,
        y: res.catOrder.map(c => wrapLabel(shortLabel(c), 28)),
        x: res.catOrder.map(c => res.values[c][k] != null ? res.values[c][k] : 0),
        // k comes from dict levels (developer-curated); escaped anyway —
        // Plotly renders hovertemplate output as HTML.
        hovertemplate: "%{y} · " + esc(k) + ": %{x}<extra></extra>"
      }));
      layout = {
        barmode: "stack",
        yaxis: {
          categoryorder: "array",
          categoryarray: bottomUp.map(c => wrapLabel(shortLabel(c), 28)),
          automargin: true
        },
        xaxis: {
          title: res.pct ? "share within category (%)" : "studies",
          gridcolor: "#eeebe3",
          range: res.pct ? [0, 100] : undefined,
          ticksuffix: res.pct ? "%" : ""
        }
      };
    }
    // Give every category enough room for its (possibly two-line) label.
    const nCats = res.type === "simple" ? res.rows.length : res.catOrder.length;
    $("x-comp").style.height = Math.max(340, 70 + nCats * 34) + "px";
    window.Plotly.react("x-comp", traces, Object.assign({
      font: BASE_FONT,
      margin: { t: 30, b: 70, l: 20, r: 20 },
      legend: hLegend(-0.22),
      plot_bgcolor: "rgba(0,0,0,0)",
      paper_bgcolor: "rgba(0,0,0,0)",
      annotations: [annotation]
    }, layout), PLOTLY_CFG);
  }

  function renderScatter() {
    const xLabel = $("x-scatter-x").value;
    const yLabel = $("x-scatter-y").value;
    const xv = db.registries.SCAT_X.get(xLabel);
    const yv = db.registries.SCAT_Y.get(yLabel);
    const pts = scatterPoints(db, state.result, xv, yv);
    // Bubble area (not radius) scales with study count, so twice the studies
    // reads as roughly twice the visual weight, not 4x.
    const maxStudies = pts.reduce((m, r) => Math.max(m, r.studies), 1);
    const bubbleSize = n => 6 + 26 * Math.sqrt(n / maxStudies);
    const traces = db.incLv.map(inc => {
      const rows = pts.filter(r => r.income === inc);
      return {
        type: "scatter", mode: "markers",
        name: inc,
        x: rows.map(r => r[xv]),
        y: rows.map(r => r[yv]),
        // country names are data-derived; Plotly renders hover text as HTML.
        text: rows.map(r => esc(r.country) + "<br>" + fmtNum(r.studies) + " studies"),
        hoverinfo: "text",
        marker: {
          color: db.palInc[inc], size: rows.map(r => bubbleSize(r.studies)), opacity: 0.75,
          line: { color: "white", width: 0.5 }
        }
      };
    });
    window.Plotly.react("x-scatter", traces, {
      font: BASE_FONT,
      margin: { t: 20, b: 70, l: 70, r: 20 },
      legend: { ...hLegend(-0.2), title: { text: "Income group (current, FY2027):" } },
      xaxis: { type: "log", title: xLabel + " (log)", gridcolor: "#eeebe3" },
      yaxis: { type: "log", title: yLabel + " (log)", gridcolor: "#eeebe3" },
      plot_bgcolor: "rgba(0,0,0,0)",
      paper_bgcolor: "rgba(0,0,0,0)"
    }, PLOTLY_CFG);
  }

  function renderTable() {
    const rows = tableRows(db, state.result, 25);
    const cols = ["Country", "Income group (current, FY2027)", "Region (WHO)", "Studies", "Per 100k DALYs", "Per US$1bn", "Per million"];
    const numCols = new Set(["Studies", "Per 100k DALYs", "Per US$1bn", "Per million"]);
    // Country/Income/Region cells are data-derived strings: build the table
    // with createElement + textContent — never innerHTML string concat.
    const tbl = $("x-table");
    tbl.textContent = "";
    const thead = document.createElement("thead");
    const htr = document.createElement("tr");
    for (const c of cols) {
      const th = document.createElement("th");
      if (numCols.has(c)) th.className = "num";
      th.textContent = c;
      htr.appendChild(th);
    }
    thead.appendChild(htr);
    tbl.appendChild(thead);
    const tbody = document.createElement("tbody");
    for (const r of rows) {
      const tr = document.createElement("tr");
      for (const c of cols) {
        const v = r[c];
        const td = document.createElement("td");
        if (numCols.has(c)) td.className = "num";
        td.textContent = v == null ? "" : (c === "Studies" ? fmtNum(v) : String(v));
        tr.appendChild(td);
      }
      tbody.appendChild(tr);
    }
    tbl.appendChild(tbody);
  }

  // Set by renderStudiesStrip on every render; read fresh (not captured) by
  // the heatmap's click handler, which is bound once — so a click always
  // resolves against the current country/filters, not whatever was active
  // when the listener was first attached.
  let stripIndex = null;

  // Function x year grid of study counts for the selected country,
  // restricted to whatever Explorer filters are currently active
  // (state.result.mask). Clicking a cell opens every study in that
  // (country, function, year) group together — grouping first avoids the
  // clutter of one dot per study, which piles up wherever a country has many
  // studies for the same function/year.
  function renderStudiesStrip() {
    if (!state.result) return;
    const iso3 = state.country;
    // The rest of the profile shows all studies, so say when Explorer filters narrow
    // this grid, and offer to show all of the country's studies.
    const filtersOn = state.result.studies.length < db.nStudies;
    const useFilters = filtersOn && !state.stripAll;
    const rows = studiesStrip(db, iso3, useFilters ? state.result.mask : null);
    const shown = new Set(rows.map(r => r.s)).size;
    const country = db.countries.find(r => r.iso3 === iso3);
    const total = country ? country.studies : shown;
    const note = $("c-strip-filter");
    note.hidden = !filtersOn;
    if (filtersOn) {
      const btn = el("button", "c-strip-toggle");
      btn.type = "button";
      if (useFilters) {
        note.textContent = (shown ? "Showing " + fmtNum(shown) + " of " : "None of ")
          + "this country's " + fmtNum(total) + " studies "
          + (shown ? "because Explorer filters are on. " : "match the current Explorer filters. ");
        btn.textContent = "Show all " + fmtNum(total) + " studies";
      } else {
        note.textContent = "Showing all " + fmtNum(total) + " of this country's studies; Explorer filters are ignored here. ";
        btn.textContent = "Apply Explorer filters";
      }
      btn.addEventListener("click", () => { state.stripAll = !state.stripAll; renderStudiesStrip(); });
      note.appendChild(btn);
    }
    const cats = db.function_grps.concat(["Not classified"]);
    const catIndexOf = new Map(cats.map((c, i) => [c, i]));
    const years = [...new Set(rows.map(r => r.year))].sort((a, b) => a - b);
    const div = $("c-strip");

    if (!years.length) {
      stripIndex = null;
      window.Plotly.react(div, [], {
        font: BASE_FONT,
        margin: { t: 10, b: 10, l: 10, r: 10 },
        xaxis: { visible: false }, yaxis: { visible: false },
        annotations: [{
          text: useFilters ? "No studies match the current Explorer filters" : "No studies for this country",
          xref: "paper", yref: "paper",
          x: 0.5, y: 0.5, showarrow: false, font: { size: 13, color: "#6b7280" }
        }],
        plot_bgcolor: "rgba(0,0,0,0)", paper_bgcolor: "rgba(0,0,0,0)"
      }, PLOTLY_CFG);
      return;
    }

    const yearIndexOf = new Map(years.map((y, i) => [y, i]));
    const z = cats.map(() => years.map(() => 0));
    const cellStudies = new Map();
    for (const r of rows) {
      const fi = catIndexOf.get(r.func_grp);
      const yi = yearIndexOf.get(r.year);
      z[fi][yi]++;
      const key = fi + "|" + yi;
      let set = cellStudies.get(key);
      if (!set) { set = new Set(); cellStudies.set(key, set); }
      set.add(r.s);
    }
    stripIndex = { iso3, cats, years, cellStudies };

    const xLabels = years.map(String);
    const nStudy = n => n === 1 ? " study" : " studies";
    // cats/years are dict-level labels (developer-curated), escaped anyway
    // since Plotly renders hover text as HTML.
    const text = cats.map((c, fi) => years.map((y, yi) =>
      z[fi][yi] > 0
        ? esc(c) + " · " + y + "<br>" + z[fi][yi] + nStudy(z[fi][yi]) + " — click to read"
        : ""));

    window.Plotly.react(div, [{
      type: "heatmap",
      x: xLabels, y: cats, z,
      text, hoverinfo: "text",
      colorscale: [[0, "#f5f3ee"], [0.001, "#dce9f3"], [0.35, "#9fc4df"], [0.7, "#4d91bf"], [1, "#163b5c"]],
      hoverongaps: false,
      showscale: true,
      colorbar: { title: "studies", thickness: 12, len: 0.8 }
    }], {
      font: BASE_FONT,
      margin: { t: 10, b: 40, l: 190, r: 60 },
      xaxis: { title: "year", type: "category", gridcolor: "#eeebe3" },
      yaxis: { autorange: "reversed", automargin: true },
      plot_bgcolor: "rgba(0,0,0,0)",
      paper_bgcolor: "rgba(0,0,0,0)"
    }, PLOTLY_CFG);

    if (!div._studyClickBound) {
      div.on("plotly_click", ev => {
        const pt = ev.points && ev.points[0];
        if (!pt || !stripIndex) return;
        const fi = stripIndex.cats.indexOf(pt.y);
        const yi = stripIndex.years.indexOf(Number(pt.x));
        const set = stripIndex.cellStudies.get(fi + "|" + yi);
        if (!set || !set.size) return;
        openStudiesModal(stripIndex.iso3, pt.y, pt.x, [...set].sort((a, b) => a - b));
      });
      div._studyClickBound = true;
    }
  }

  function setupCountryPane() {
    const sel = $("c-picker");
    const byName = db.countries.slice()
      .sort((a, b) => a.country.localeCompare(b.country, "en", { sensitivity: "base" }));
    for (const r of byName) {
      const o = document.createElement("option");
      o.value = r.iso3;
      o.textContent = r.country;
      if (r.iso3 === "AFG") o.selected = true;
      sel.appendChild(o);
    }
    new window.TomSelect(sel, {
      placeholder: "Pick a country…",
      // Tom Select caps the dropdown at 50 options by default; list them all.
      maxOptions: null,
      sortField: [{ field: "$order" }],
      onChange: val => {
        if (!val) return;
        state.country = val;
        renderCountryAll();
      }
    });
    renderCountryAll();
  }

  function renderCountryAll() {
    const iso3 = state.country;
    const prof = countryProfile(db, iso3);
    if (!prof) return;

    const facts = $("c-facts");
    facts.textContent = "";
    // Fact keys/values are data-derived (country names, region names,
    // formatted numbers) — textContent only, never el()'s innerHTML path.
    for (const [k, v] of countryFacts(db, iso3)) {
      const dt = el("dt");
      dt.textContent = k;
      const dd = el("dd");
      dd.textContent = String(v);
      facts.appendChild(dt);
      facts.appendChild(dd);
    }

    $("c-n").textContent = fmtNum(prof.c_n);
    $("c-daly").textContent = prof.c_daly == null ? "no burden data"
      : rRound(prof.c_daly, 2) + "  (median " + rRound(prof.medians.m_daly, 2) + ")";
    $("c-spend").textContent = prof.c_spend == null ? "no spending data"
      : rRound(prof.c_spend, 2) + "  (median " + rRound(prof.medians.m_bn, 2) + ")";
    $("c-percap").textContent = rRound(prof.c_percap, 2) + "  (median " + rRound(prof.medians.m_mil, 2) + ")";

    const ct = prof.c_trend;
    const cYears = Object.keys(ct.country).map(Number);
    const pYears = Object.keys(ct.peer).map(Number);
    window.Plotly.react("c-trend", [
      {
        x: cYears, y: cYears.map(y => ct.country[y]),
        mode: "lines", type: "scatter", name: "country",
        line: { color: "#1f659f", width: 3 },
        hovertemplate: "%{x}: %{y} studies<extra>country</extra>"
      },
      {
        x: pYears, y: pYears.map(y => ct.peer[y]),
        mode: "lines", type: "scatter", name: "income-group mean",
        line: { color: "#88a6b8", width: 2.5, dash: "dash" },
        hovertemplate: "%{x}: %{y:.2f} per country<extra>income-group mean</extra>"
      }
    ], {
      font: BASE_FONT,
      margin: { t: 20, b: 60, l: 60, r: 20 },
      legend: hLegend(-0.18),
      xaxis: { gridcolor: "#eeebe3" },
      yaxis: { title: "studies per year", gridcolor: "#eeebe3" },
      plot_bgcolor: "rgba(0,0,0,0)",
      paper_bgcolor: "rgba(0,0,0,0)"
    }, PLOTLY_CFG);

    const mix = prof.c_mix;
    const grps = [...new Set([...Object.keys(mix.country), ...Object.keys(mix.peer)])];
    const meanShare = g => {
      const vals = [];
      if (mix.country[g] != null) vals.push(mix.country[g]);
      if (mix.peer[g] != null) vals.push(mix.peer[g]);
      return vals.length ? vals.reduce((a, b) => a + b, 0) / vals.length : 0;
    };
    grps.sort((a, b) => meanShare(a) - meanShare(b));
    window.Plotly.react("c-mix", [
      {
        type: "bar", orientation: "h", name: "country",
        y: grps, x: grps.map(g => mix.country[g] != null ? mix.country[g] : null),
        marker: { color: spreadPalette(PROFILE_BLUE, grps.length) },
        hovertemplate: "%{y}: %{x:.1f}%<extra>country</extra>"
      },
      {
        type: "bar", orientation: "h", name: "income group",
        y: grps, x: grps.map(g => mix.peer[g] != null ? mix.peer[g] : null),
        marker: { color: spreadPalette(PROFILE_PEER, grps.length) },
        hovertemplate: "%{y}: %{x:.1f}%<extra>income group</extra>"
      }
    ], {
      barmode: "group",
      font: BASE_FONT,
      margin: { t: 10, b: 70, l: 170, r: 20 },
      legend: hLegend(-0.22),
      xaxis: { title: "share of function-coded studies (%)", gridcolor: "#eeebe3" },
      // Long function names wrap so they don't squeeze the bars; hover keeps the full name.
      yaxis: { categoryorder: "array", categoryarray: grps, automargin: true,
        tickvals: grps, ticktext: grps.map(g => wrapLabel(g, 40)) },
      plot_bgcolor: "rgba(0,0,0,0)",
      paper_bgcolor: "rgba(0,0,0,0)"
    }, PLOTLY_CFG);

    // Study design mix. y_order = peer-share desc (ties alphabetical asc).
    // Plotly's categoryarray places its FIRST entry at the BOTTOM of a
    // horizontal-bar y axis, so categoryarray = y_order AS-IS means the chart
    // reads top→bottom as REVERSE y_order (peer share ascending).
    const meth = prof.c_methods;
    const yOrder = meth.y_order;
    const methVal = (side, t) => meth[t] && meth[t][side] != null ? meth[t][side] : null;
    window.Plotly.react("c-methods", [
      {
        type: "bar", orientation: "h", name: "country",
        y: yOrder, x: yOrder.map(t => methVal("country_share", t)),
        marker: { color: spreadPalette(PROFILE_TEAL, yOrder.length) },
        hovertemplate: "%{y}: %{x:.1f}%<extra>country</extra>"
      },
      {
        type: "bar", orientation: "h", name: "income group",
        y: yOrder, x: yOrder.map(t => methVal("peer_share", t)),
        marker: { color: spreadPalette(PROFILE_PEER, yOrder.length) },
        hovertemplate: "%{y}: %{x:.1f}%<extra>income group</extra>"
      }
    ], {
      barmode: "group",
      font: BASE_FONT,
      margin: { t: 10, b: 70, l: 170, r: 20 },
      legend: hLegend(-0.22),
      xaxis: { title: "share of studies (%)", gridcolor: "#eeebe3" },
      yaxis: { categoryorder: "array", categoryarray: yOrder, automargin: true },
      plot_bgcolor: "rgba(0,0,0,0)",
      paper_bgcolor: "rgba(0,0,0,0)"
    }, PLOTLY_CFG);

    // Type of analysis: the four levels in a fixed order, Quantitative on top
    // (reversed because Plotly's categoryarray puts its first entry at the bottom).
    const ana = prof.c_analysis;
    const anaCats = ["Quantitative", "Qualitative", "Mixed methods", "Unclear"].reverse();
    const anaVal = (side, t) => ana[t] && ana[t][side] != null ? ana[t][side] : 0;
    window.Plotly.react("c-analysis", [
      {
        type: "bar", orientation: "h", name: "country",
        y: anaCats, x: anaCats.map(t => anaVal("country_share", t)),
        marker: { color: spreadPalette(PROFILE_LAVENDER, anaCats.length) },
        hovertemplate: "%{y}: %{x:.1f}%<extra>country</extra>"
      },
      {
        type: "bar", orientation: "h", name: "income group",
        y: anaCats, x: anaCats.map(t => anaVal("peer_share", t)),
        marker: { color: spreadPalette(PROFILE_PEER, anaCats.length) },
        hovertemplate: "%{y}: %{x:.1f}%<extra>income group</extra>"
      }
    ], {
      barmode: "group",
      font: BASE_FONT,
      margin: { t: 10, b: 70, l: 170, r: 20 },
      legend: hLegend(-0.22),
      xaxis: { title: "share of studies (%)", gridcolor: "#eeebe3" },
      yaxis: { categoryorder: "array", categoryarray: anaCats, automargin: true },
      plot_bgcolor: "rgba(0,0,0,0)",
      paper_bgcolor: "rgba(0,0,0,0)"
    }, PLOTLY_CFG);
    // Whether a study can be found is a separate question, so it is a sentence, not a bar.
    const doiShare = prof.c_signals["Has DOI"] || {};
    $("c-link-note").textContent = doiShare.country_pct == null ? "" :
      Math.round(doiShare.country_pct) + "% of this country's studies have a DOI (similar-income countries: "
      + Math.round(doiShare.peer_pct) + "%).";

    // Peer benchmark: log10×log10 scatter of the filtered income-group
    // rows; peers grey-blue, selected country gold, dashed type-7 median line with
    // a muted annotation. Rows without usable burden are visibly absent.
    const bm = prof.c_benchmark;
    // country names are data-derived; Plotly renders hover text as HTML.
    const hoverOf = x => esc(x.country) + " — " + fmtNum(x.studies) + " studies — " +
      rRound(x.per100k, 2) + " per 100k DALYs";
    const bmPeers = bm.rows.filter(x => x.iso3 !== prof.iso3);
    const bmSel = bm.rows.filter(x => x.iso3 === prof.iso3);
    const bmLayout = {
      font: BASE_FONT,
      margin: { t: 20, b: 60, l: 70, r: 20 },
      xaxis: { type: "log", title: "Total disease burden (DALYs, 2023, log)", gridcolor: "#eeebe3" },
      yaxis: { type: "log", title: "Studies per 100k DALYs (log)", gridcolor: "#eeebe3" },
      plot_bgcolor: "rgba(0,0,0,0)",
      paper_bgcolor: "rgba(0,0,0,0)"
    };
    if (bm.median_per100k != null) {
      bmLayout.shapes = [{
        type: "line", xref: "paper", x0: 0, x1: 1,
        yref: "y", y0: bm.median_per100k, y1: bm.median_per100k,
        line: { color: "#b08d3e", width: 1.25, dash: "dash" }
      }];
      bmLayout.annotations = [{
        text: "income-group median", xref: "paper", x: 0.99, xanchor: "right",
        yref: "y", y: bm.median_per100k, yanchor: "bottom", showarrow: false,
        font: { size: 10, color: "#8f702d" }
      }];
    }
    window.Plotly.react("c-benchmark", [
      {
        type: "scatter", mode: "markers", name: "income group", showlegend: false,
        x: bmPeers.map(x => x.dalys), y: bmPeers.map(x => x.per100k),
        text: bmPeers.map(hoverOf), hoverinfo: "text",
        marker: { color: "#9fb7c8", size: 9, opacity: 0.72, line: { color: "white", width: 0.5 } }
      },
      {
        type: "scatter", mode: "markers", name: "country", showlegend: false,
        x: bmSel.map(x => x.dalys), y: bmSel.map(x => x.per100k),
        text: bmSel.map(hoverOf), hoverinfo: "text",
        marker: { color: "#2f9b92", size: 15, line: { color: "#ffffff", width: 1.2 } }
      }
    ], bmLayout, PLOTLY_CFG);

    renderStudiesStrip();
  }

  async function boot() {
    for (const b of document.querySelectorAll(".navbar .nav-link")) {
      if (b.id === "thematic-toggle") continue;
      b.addEventListener("click", () => switchTab(b.dataset.tab));
    }
    for (const button of document.querySelectorAll("[data-country-view]")) {
      button.addEventListener("click", () => {
        if (button.dataset.countryView === "profile") showCountryProfile();
        else showCountryLandscape();
      });
    }
    for (const button of document.querySelectorAll(".methods-tab")) {
      button.setAttribute("role", "tab");
      button.addEventListener("click", () => switchMethodsPanel(button.dataset.methodsTab));
    }
    // Help pop-up links to Scope remember where the reader came from (for the back link).
    for (const button of document.querySelectorAll("[data-methods-view]")) {
      button.addEventListener("click", () => {
        const from = $("pane-overview").classList.contains("active") ? "overview"
          : $("pane-gallery").classList.contains("active") && $("gal-section").style.display === "block"
            ? $("gal-sec-title").textContent : null;
        openScopePanel(button.dataset.methodsView, from);
      });
    }
    $("thematic-toggle").addEventListener("click", e => {
      e.stopPropagation();
      const wasThematic = $("pane-gallery").classList.contains("active");
      const shouldOpen = !$("thematic-nav").classList.contains("open");
      if (!wasThematic) {
        switchTab("gallery");
        hideSection();
      }
      $("thematic-nav").classList.toggle("open", shouldOpen);
      $("thematic-toggle").setAttribute("aria-expanded", String(shouldOpen));
      $("thematic-menu").hidden = !shouldOpen;
    });
    document.addEventListener("click", e => {
      if (!$("thematic-nav").contains(e.target)) closeThematicMenu();
    });
    $("fig-modal-close").addEventListener("click", closeModal);
    $("fig-modal").addEventListener("click", e => { if (e.target === $("fig-modal")) closeModal(); });
    $("fig-zoom-out").addEventListener("click", () => setFigureZoom(figureZoom - 0.25));
    $("fig-zoom-reset").addEventListener("click", () => setFigureZoom(1));
    $("fig-zoom-in").addEventListener("click", () => setFigureZoom(figureZoom + 0.25));
    // Overview figure cards are optional in the HTML; skip any that are absent.
    for (const [id, file] of [
      ["ov-worldmap-open", "fig_worldmap.png"],
      ["ov-growth-open", "fig_growth.png"],
      ["ov-function-open", "fig_function_bar.png"],
      ["ov-funders-open", "fig_funder_funders_treemap.png"],
      ["ov-disease-method-open", "fig_disease_method.png"],
      ["ov-wellcome-open", "fig_wellcome_priorities.png"]
    ]) {
      $(id)?.addEventListener("click", () => openModal(file));
    }
    $("study-modal-close").addEventListener("click", closeStudyModal);
    $("study-modal").addEventListener("click", e => { if (e.target === $("study-modal")) closeStudyModal(); });
    $("functions-help-close").addEventListener("click", () => $("functions-help-modal").classList.remove("open"));
    $("functions-help-modal").addEventListener("click", e => {
      if (e.target === $("functions-help-modal")) $("functions-help-modal").classList.remove("open");
    });
    $("outcomes-help-close").addEventListener("click", () => $("outcomes-help-modal").classList.remove("open"));
    $("oa-help-close").addEventListener("click", () => $("oa-help-modal").classList.remove("open"));
    $("oa-help-modal").addEventListener("click", e => {
      if (e.target === $("oa-help-modal")) $("oa-help-modal").classList.remove("open");
    });
    $("outcomes-help-modal").addEventListener("click", e => {
      if (e.target === $("outcomes-help-modal")) $("outcomes-help-modal").classList.remove("open");
    });
    document.addEventListener("keydown", e => {
      if (e.key === "Escape") {
        closeModal();
        closeStudyModal();
        closeThematicMenu();
        $("functions-help-modal").classList.remove("open");
        $("outcomes-help-modal").classList.remove("open");
        $("oa-help-modal").classList.remove("open");
      }
    });
    $("gal-back").addEventListener("click", goBackFromSection);
    setupFilterHelp();
    // Overview figure cards: "More on ..." links to the matching Thematic analysis theme.
    for (const b of document.querySelectorAll("[data-open-section]")) {
      b.addEventListener("click", () => openOverviewTheme(b.dataset.openSection));
    }
    for (const b of document.querySelectorAll("[data-open-group]")) {
      b.addEventListener("click", () => openOverviewGroup(b.dataset.openGroup));
    }
    $("fig-download").addEventListener("click", async () => {
      if (!modalFigure) return;
      $("fig-download").disabled = true;
      try {
        await downloadFigure(modalFigure.file, modalFigure.title);
      } finally {
        $("fig-download").disabled = false;
      }
    });
    for (const b of document.querySelectorAll("[data-trend-mode]")) {
      b.addEventListener("click", () => setOverviewTrendMode(b.dataset.trendMode));
    }
    $("ov-trend-download").addEventListener("click", async () => {
      const btn = $("ov-trend-download");
      const title = overviewTrendMode === "cumulative"
        ? "Publication trends: cumulative studies"
        : "Publication trends: studies per year";
      btn.disabled = true;
      try {
        const url = await window.Plotly.toImage($("ov-trend"), { format: "png", width: 1400, height: 520, scale: 2 });
        await downloadImage(url, title, title);
      } finally {
        btn.disabled = false;
      }
    });
    $("land-author-link").addEventListener("click", () => openModal("fig_map_authorship.png"));

    if (window.Plotly && !window.Plotly.__softColorway) {
      const react = window.Plotly.react;
      window.Plotly.react = (gd, data, layout = {}, cfg) =>
        react.call(window.Plotly, gd, data, Object.assign({ colorway: SOFT_COLORWAY }, layout), cfg);
      window.Plotly.__softColorway = true;
    }
    const get = async name => {
      // ?v=BUILD cache-buster; BUILD is stamped at publish time (see top).
      const r = await fetch("data/" + name + ".json?v=" + BUILD);
      if (!r.ok) throw new Error("failed to load data/" + name + ".json: " + r.status);
      return r.json();
    };
    const [dict, studies, geo, func, outcome, countries, content, openAccess, funderTypes, studyFilters] = await Promise.all(
      ["dict", "studies", "geo", "function", "outcome", "countries", "content",
       "open_access_v5", "funder_types_v5", "study_filters"].map(get));
    db = loadData({ dict, studies, geo, func, outcome, countries, content });
    db.studyFilters = studyFilters;
    db.overviewMetrics = { openAccess, funderTypes };

    // Sections listed here stay in content.json (and their figures stay built)
    // but are hidden from the Thematic analysis tab.
    // The "Health aid, spending and research" group card is hidden with all five of its sections.
    const HIDDEN_SECTIONS = new Set(["Pipeline", "The financing backdrop", "Where financing and evidence diverge",
      "How research priorities differ", "How research responds over time", "USA sensitivity analysis"]);
    // fig_outcome_combined.png replaces the outcome lollipop + "Other" themes pair.
    const HIDDEN_FIGS = new Set(["fig_wellcome_priorities.png", "fig_outcome_lollipop.png",
      "fig_outcome_other_themes_v5.png",
      // Hidden after review: function shares over time and outcome trends.
      "fig_function_time_lines.png", "fig_outcome_trend_v5.png", "fig_alluvial.png",
      // Hidden after review: country recency and analysis-approach maps (Geographic coverage).
      "fig_map_growth.png", "fig_map_method.png",
      // fig_function_outcome_themes.png replaces it, with "Other" split into themes.
      "fig_function_outcome_heatmap.png"]);
    GALLERY = (db.content.gallery || [])
      .filter(sec => !HIDDEN_SECTIONS.has(sec.title))
      .map(sec => ({ ...sec, figs: sec.figs.filter(f => !HIDDEN_FIGS.has(f.file)) }))
      .filter(sec => sec.figs.length);
    FIG_INDEX = {};
    for (const sec of GALLERY) {
      for (const f of sec.figs) FIG_INDEX[f.file] = { ...f, sectionTitle: sec.title };
    }

    renderOverview();
    renderOverviewCharts();
    renderGalleryIndex();
    renderFunnel();
    setupExplorerControls();
    refreshExplorer();
    setupCountryPane();
    renderLandscape();
  }

  // err.message can embed data-derived text (URLs, server responses) —
  // textContent only, never el()'s innerHTML path.
  function showBootError(err) {
    const box = el("div", "loading-wrap");
    box.textContent = "Failed to start: " + err.message;
    document.querySelector("main").prepend(box);
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", () => boot().catch(showBootError));
  } else {
    boot().catch(showBootError);
  }
}
