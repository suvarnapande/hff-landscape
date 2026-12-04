# make_fig_system_profile_functions_soft_v2.R -- v2 (4 December 2026): as make_fig_system_profile_functions_soft.R,
# with one change: the caption's "Local author" sentence now states how many publications have affiliation data
# (the denominator) per type, with the US as a worked example. Writes soft_palette/fig_system_profile_functions_v2.*.
#
# make_fig_system_profile_functions_soft.R -- the system profile (make_fig_system_profile_soft.R) with HF paper
# Figure 5B ("share of each type's publications" by financing function) added as panel B, in the soft palette
# (4 December 2026). Panel A is the profile unchanged; panel B's six columns sit under the six type columns, so
# one column reads down as one health-system type. Neither source script nor its figure is changed.
#
# Panel B is recomputed here from the dataset with the definitions of hf_manuscript_figures_dec1_clean_20261203_v2.R
# (functions_v55, single-country publications with a WeSIS type; base 41,279, the same base as panel A's n), and
# checked against the values printed in fig5_functions_system.png.
#
# Run prep_system_profile.py first (system_profile.csv, system_profile_kpis.csv). Then, from this folder:
#   Rscript make_fig_system_profile_functions_soft.R
# Writes soft_palette/fig_system_profile_functions.png and .pdf (refuses to overwrite); no other file. No API calls.

for (lib in c("_rlib", "../manuscript figures Dec 3/_rlib", "../1 main figures - Oct 19 set redrawn/_rlib")) if (dir.exists(lib)) .libPaths(c(lib, .libPaths()))
source("theme_hee_soft.R")
theme_set(theme_hee())
suppressPackageStartupMessages(library(patchwork))

OUT <- "soft_palette"
NAME_OUT <- "fig_system_profile_functions_v2"
if (file.exists(file.path(OUT, paste0(NAME_OUT, ".png")))) stop("refusing to overwrite ", NAME_OUT)
check <- function(x, expected, what) if (!isTRUE(all.equal(x, expected))) stop(what, ": got ", x, ", expected ", expected)

p <- read.csv("system_profile.csv")
kp <- read.csv("system_profile_kpis.csv", colClasses = "character")
K <- setNames(kp$value, kp$key)
Kn <- function(k) as.numeric(K[[k]])

num <- function(x) format(round(x), big.mark = ",", trim = TRUE)
pct <- function(x) ifelse(x < 0.01 & x > 0, paste0(formatC(100 * x, format = "f", digits = 1), "%"), paste0(round(100 * x), "%"))
times <- function(x) paste0(formatC(x, format = "f", digits = ifelse(x < 10, 2, 1)), "×")
wrap <- function(x, w) vapply(x, function(s) paste(strwrap(s, w), collapse = "\n"), "")

SYS <- c("Private health system (United States)" = "US", "National health service or insurance" = "NHS",
         "Etatist social health insurance" = "ESHI", "Social health insurance" = "SHI",
         "Out-of-pocket financed" = "OOP", "Donor financed" = "DON")
NAME <- setNames(names(SYS), SYS)
p$code <- SYS[p$health_system]
p <- p[match(names(NAME), p$code), ]
FEW <- "OOP"

# ---- panel B data: functions by type (as hf_manuscript_figures_dec1_clean_20261203_v2.R, Figure 5B) -------------
FUNC <- c(F4 = "Benefits decisions", F3 = "Purchasing", F2 = "Pooling", F1 = "Revenue raising",
          F8 = "Supply-chain financing", CTV = "Cash transfers and vouchers", F5 = "Public financial management",
          F6 = "Capital investment: infrastructure", F7 = "Capital investment: other inputs")  # Figure 5's row order
# the folder now sits one level deeper ("manuscript figures Dec 3 all/..."), so look two levels up as well
SRC <- Filter(file.exists, file.path(c("..", "../.."), "docs/dex_hff/3DecCleandatasetHFF/HFF_dec1_clean.csv"))[1]
if (is.na(SRC)) stop("HFF_dec1_clean.csv not found")
d <- read.csv(SRC, colClasses = "character", na.strings = NULL,
              encoding = "UTF-8")[, c("record_id", "n_countries", "health_system", "functions_v55")]
check(nrow(d), 50101L, "HFF Dec 1 clean rows")
sc <- d[d$n_countries == "1" & d$health_system %in% names(SYS), ]
check(nrow(sc), Kn("n_single_typed"), "single-country typed publications (panel A base)")
sp <- strsplit(sc$functions_v55, ";", fixed = TRUE)
fl <- data.frame(id = rep(sc$record_id, lengths(sp)), code = unname(SYS[rep(sc$health_system, lengths(sp))]),
                 f = trimws(unlist(sp)))
fl <- unique(fl[fl$f %in% names(FUNC), ])   # a publication counts once per function
N_sys <- table(SYS[sc$health_system])
fs <- expand.grid(code = names(NAME), f = names(FUNC), stringsAsFactors = FALSE)
fs$n <- mapply(function(cd, f) sum(fl$code == cd & fl$f == f), fs$code, fs$f)
fs$share <- fs$n / as.numeric(N_sys[fs$code])
# values printed in fig5_functions_system.png (panel B), rounded
chk <- function(cd, f, v) check(round(100 * fs$share[fs$code == cd & fs$f == f]), v, paste(cd, f))
chk("US", "F4", 39); chk("NHS", "F4", 44); chk("US", "F2", 40); chk("DON", "F2", 28); chk("US", "F1", 9)
chk("DON", "F8", 18); chk("DON", "CTV", 7); chk("OOP", "F7", 0); chk("SHI", "F3", 38); chk("ESHI", "F5", 3)
SHARE_TOP <- ceiling(max(fs$share) * 20) / 20   # 0-45%

# ---- scales and layout of panel A (as make_fig_system_profile_soft.R) --------------------------------------------
SHARE_MAX <- ceiling(max(p$share) * 10) / 10
PER10M_MAX <- ceiling(max(p$per10m[p$code != "US"]) / 20) * 20
MED_MAX <- ceiling(max(p$median_per_country[p$code != "US"]) / 20) * 20
GROW_MAX <- ceiling(max(p$growth, Kn("all_growth")) * 2) / 2
LOG_LO <- -2; LOG_HI <- 4
lx <- function(r) (pmin(pmax(log2(r), LOG_LO), LOG_HI) - LOG_LO) / (LOG_HI - LOG_LO)

BAR_W <- 0.6
Y <- list(code = 0, name = 5.8, n = 14.2,
          size = 21.5, share = 27.5, per10m = 32.5, median = 37.5,
          ratio = 44, spend = 50, pop = 55,
          grow = 62, growth = 68,
          who = 75, local = 81, oa = 86, funder = 91)
txt <- function(x, y, label, ...) annotate("text", x = x, y = y, label = label, vjust = 1, ...)
A_YMAX <- 95  # the profile's canvas ends at 100; 95 drops the empty space under its last row
canvas <- function(g, right = 10, ylim = c(A_YMAX, -1)) {
  g + scale_x_continuous(limits = c(0, 1), expand = c(0, 0)) +
    scale_y_reverse(limits = ylim, expand = c(0, 0)) +
    coord_cartesian(clip = "off") + theme_void() + theme(plot.margin = margin(0, right, 0, 0))
}
band <- function(y, title, note, dy = 2.6) list(
  txt(0, y, title, hjust = 0, fontface = "bold", size = 2.4, colour = hee_ink$primary),
  txt(0, y + dy, note, hjust = 0, size = 1.95, colour = hee_ink$muted))
row_lab <- function(y, label) txt(0, y - 0.4, label, hjust = 0, size = 2.15, colour = hee_ink$secondary, lineheight = 0.9)
panel_tag <- function(y, tag) txt(0, y, tag, hjust = 0, fontface = "bold", size = 3.6, colour = hee_ink$primary)

label_column <- canvas(ggplot() +
  panel_tag(Y$code, "A") +
  band(Y$size, "Size", "Shares: single-country publications") +
  row_lab(Y$share, "Share of publications") +
  row_lab(Y$per10m, "Per 10 million people") +
  row_lab(Y$median, "Median per country") +
  band(Y$ratio, "Share of research ÷", "Parity line at 1×; log scale") +
  row_lab(Y$spend, "share of health spending") +
  row_lab(Y$pop, "share of population") +
  band(Y$grow, "Growth", "Orange: all types") +
  row_lab(Y$growth, "2021-25 ÷ 2010-14") +
  band(Y$who, "Authors and access", "Orange: all types") +
  row_lab(Y$local, "Local author") +
  row_lab(Y$oa, "Open access") +
  row_lab(Y$funder, "Funder recorded"), right = 6)

bar_row <- function(y, v, max, label, col, ref = NULL, clipped = FALSE) {
  w <- pmin(v, max) / max * BAR_W
  out <- list(
    annotate("rect", xmin = 0, xmax = BAR_W, ymin = y - 0.2, ymax = y + 2.2, fill = hee_ink$grid),
    annotate("rect", xmin = 0, xmax = w, ymin = y - 0.2, ymax = y + 2.2, fill = col),
    txt(1, y - 0.6, label, hjust = 1, size = 2.15, colour = hee_ink$primary, fontface = if (clipped) "bold" else "plain"))
  if (clipped) out <- c(out, list(txt(BAR_W + 0.005, y + 0.15, "▸", hjust = 0, size = 2.6, colour = col)))
  if (!is.null(ref)) out <- c(out, list(
    annotate("segment", x = pmin(ref, max) / max * BAR_W, xend = pmin(ref, max) / max * BAR_W, y = y - 0.9, yend = y + 2.9,
             colour = hee_cat[["orange"]], linewidth = 0.6)))
  out
}
ratio_row <- function(y, r, col, hollow = FALSE) {
  x1 <- lx(1) * BAR_W
  list(
    annotate("segment", x = 0, xend = BAR_W, y = y + 1, yend = y + 1, colour = hee_ink$grid, linewidth = 1.6),
    annotate("segment", x = x1, xend = x1, y = y - 0.9, yend = y + 2.9, colour = hee_ink$secondary, linewidth = 0.35),
    annotate("point", x = lx(r) * BAR_W, y = y + 1, shape = if (hollow) 21 else 19, size = 1.9, colour = col,
             fill = hee_ink$surface, stroke = 0.7),
    txt(1, y - 0.6, times(r), hjust = 1, size = 2.15, colour = hee_ink$primary, fontface = if (r > 1) "bold" else "plain"))
}
sys_column <- function(code) {
  r <- p[p$code == code, ]
  col <- if (code == FEW) hee_seq[5] else hee_cat[["blue"]]
  n_line <- paste0("n = ", num(r$n), "\n", r$countries, if (r$countries == 1) " country" else " countries")
  canvas(ggplot() +
    txt(0, Y$code, code, hjust = 0, fontface = "bold", size = 3.6, colour = hee_ink$primary) +
    txt(0, Y$name, wrap(NAME[[code]], 17), hjust = 0, size = 2.2, colour = hee_ink$secondary, lineheight = 0.95) +
    txt(0, Y$n, n_line, hjust = 0, size = 2.1, colour = hee_ink$primary, lineheight = 0.95) +
    (if (code == FEW) txt(0, Y$name + 5.3, "few publications", hjust = 0, size = 1.95, colour = hee_cat[["orange"]],
                          fontface = "italic") else NULL) +
    bar_row(Y$share, r$share, SHARE_MAX, pct(r$share), col) +
    bar_row(Y$per10m, r$per10m, PER10M_MAX, num(r$per10m), col, ref = Kn("all_per10m"), clipped = r$per10m > PER10M_MAX) +
    bar_row(Y$median, r$median_per_country, MED_MAX, num(r$median_per_country), col,
            clipped = r$median_per_country > MED_MAX) +
    ratio_row(Y$spend, r$research_to_spending, col) +
    ratio_row(Y$pop, r$research_to_pop, col, hollow = TRUE) +
    bar_row(Y$growth, r$growth, GROW_MAX, times(r$growth), col, ref = Kn("all_growth")) +
    bar_row(Y$local, r$local_author, 1, pct(r$local_author), col, ref = Kn("all_local_author")) +
    bar_row(Y$oa, r$open_access, 1, pct(r$open_access), col, ref = Kn("all_open_access")) +
    bar_row(Y$funder, r$funder, 1, pct(r$funder), col, ref = Kn("all_funder")))
}

# ---- panel B: one tile per function and type, in the same columns ----------------------------------------------
HB_CODE <- 4.4; HB_NAME <- 6.3          # column headings: type code and full name, as Figure 5B
HB_TOP <- 11.2; ROW_H <- 2.9; HB_MAX <- HB_TOP + length(FUNC) * ROW_H
yb <- function(f) HB_TOP + (match(f, names(FUNC)) - 1) * ROW_H
tile_fill <- scales::gradient_n_pal(hee_seq[1:8])   # palest to the profile's bar blue
heat_label_column <- canvas(ggplot() +
  panel_tag(0, "B") +
  txt(0.16, 0.25, "Functions studied", hjust = 0, fontface = "bold", size = 2.4, colour = hee_ink$primary) +
  txt(0.16, 2.05, "Share of each type's publications", hjust = 0, size = 1.95, colour = hee_ink$muted) +
  lapply(names(FUNC), function(f) annotate("text", x = 0, y = yb(f) + ROW_H * 0.45, label = wrap(FUNC[[f]], 22),
                                           hjust = 0, vjust = 0.5, size = 2.15, colour = hee_ink$secondary,
                                           lineheight = 0.9)),
  right = 6, ylim = c(HB_MAX, -0.6))
heat_column <- function(code) {
  r <- fs[fs$code == code, ]
  y0 <- yb(r$f)
  canvas(ggplot() +
    txt(0, HB_CODE, code, hjust = 0, fontface = "bold", size = 2.6, colour = hee_ink$primary) +
    txt(0, HB_NAME, wrap(NAME[[code]], 20), hjust = 0, size = 2.0, colour = hee_ink$secondary, lineheight = 0.95) +
    annotate("rect", xmin = 0, xmax = 1, ymin = y0, ymax = y0 + ROW_H * 0.9,
             fill = tile_fill(pmin(r$share, SHARE_TOP) / SHARE_TOP)) +
    annotate("text", x = 0.5, y = y0 + ROW_H * 0.45, label = paste0(round(100 * r$share), "%"), vjust = 0.5,
             size = 2.15, colour = hee_ink$primary),
    ylim = c(HB_MAX, -0.6))
}

# ---- headline numbers and assembly ------------------------------------------------------------------------------
kpi_strip <- function(vals, labs) {
  dd <- data.frame(x = (seq_along(vals) - 1) / length(vals), v = vals, l = labs)
  ggplot(dd) +
    geom_text(aes(x, 1, label = v), hjust = 0, vjust = 1, fontface = "bold", size = 6.2, colour = hee_ink$primary) +
    geom_text(aes(x, 0.5, label = l), hjust = 0, vjust = 1, size = 2.5, colour = hee_ink$secondary, lineheight = 1.05) +
    scale_x_continuous(limits = c(0, 1), expand = c(0, 0)) +
    scale_y_continuous(limits = c(-0.1, 1.02), expand = c(0, 0)) +
    theme_void() + theme(plot.margin = margin(6, 0, 0, 0))
}
us <- p[p$code == "US", ]; don <- p[p$code == "DON", ]
k <- kpi_strip(
  c(pct(us$share), times(us$research_to_spending), times(don$research_to_spending)),
  c("of single-country publications study\nthe United States",
    "the US share of research against its\nshare of health spending: close to parity",
    paste0("the same ratio for donor-financed\ncountries (", times(don$research_to_pop), " against population)")))

widths <- c(1.35, rep(1, nrow(p)))
cols_a <- wrap_plots(c(list(label_column), lapply(p$code, sys_column)), nrow = 1, widths = widths)
cols_b <- wrap_plots(c(list(heat_label_column), lapply(p$code, heat_column)), nrow = 1, widths = widths)
fig <- k / cols_a / cols_b + plot_layout(heights = c(0.75, 5.2 * (A_YMAX + 1) / 101, 2.6 * HB_MAX / 32.1)) +
  plot_annotation(
    title = "Profile of health financing research by health-system type of the country studied",
    caption = paste0(
      "Health-system type: WeSIS classification of the country's current health system (2022). ",
      "n and shares: the ", num(Kn("n_single_typed")), " single-country publications whose country has a type. ",
      "A. Countries, per 10 million people, median per country and the two ratios: publication-country counts (a ",
      "publication naming several countries counts once for each) over the ", Kn("n_countries"), " countries with ",
      "a type and at least one million people (", num(Kn("n_pairs")), " counts). Per 10 million people: 0-", PER10M_MAX,
      " scale; median per country: 0-", MED_MAX, " scale; the United States (one country) runs off both scales (▸, ",
      "value printed). Share of research ÷ share of health spending: the type's share of publication-country ",
      "counts divided by its share of current health expenditure (World Bank, WHO Global Health Expenditure ",
      "Database); filled dot. Hollow dot: the same against population. Log scale from 0.25× to 16×; the ",
      "vertical tick marks parity (1×), bold values are above it. Growth: publications in 2021-25 divided by ",
      "those in 2010-14 (0-", GROW_MAX, "× scale). Local author: share of publications with at least one author ",
      "based in the country studied, counting only publications with affiliation data (OpenAlex). Affiliation data ",
      "exist for ", paste0(pct(p$aff_known / p$n), " of ", p$code, collapse = ", "), " publications; for example, ",
      num(us$aff_known), " of the ", num(us$n), " US publications have them, and ", pct(us$local_author),
      " of these ", num(us$aff_known), " have a US-based author. Open access: among publications with a known status (OpenAlex). ",
      "Orange markers: all types together. B. Share of the type's publications that examine each financing ",
      "function (darker: larger share, 0-", round(100 * SHARE_TOP), "%); a publication can examine several functions, ",
      "so a column does not sum to 100%. Cash transfers and vouchers are a separate category outside the eight ",
      "functions. The out-of-pocket financed type rests on few publications. ",
      K[["dataset"]], ", ", num(Kn("n_studies")), " publications; countries and population from the hff-landscape ",
      "country reference."),
    theme = theme_hee())

W_IN <- 7.2  # full journal page width (183 mm)
H_IN <- 9.7  # within a journal page's height (247 mm)
dir.create(OUT, showWarnings = FALSE)
ggsave(file.path(OUT, paste0(NAME_OUT, ".png")), fig, width = W_IN, height = H_IN, dpi = 300, device = ragg::agg_png,
       bg = hee_ink$surface)
ggsave(file.path(OUT, paste0(NAME_OUT, ".pdf")), fig, width = W_IN, height = H_IN, device = cairo_pdf, bg = hee_ink$surface)
cat("saved", file.path(OUT, NAME_OUT), "\n")
