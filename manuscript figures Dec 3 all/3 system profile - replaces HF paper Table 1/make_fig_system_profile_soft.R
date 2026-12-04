# make_fig_system_profile_soft.R -- make_fig_system_profile.R in the hee-landscape SOFT palette
# (theme_hee_soft.R). Versioned copy (3 December 2026): same data and layout; colours only. Writes
# soft_palette/fig_system_profile.png and .pdf; the original figure is kept.
#
# Original header:
# make_fig_system_profile.R -- "Profile of research by health-system type", a figure to replace Table 1 of the
# HF paper (tbl-hf-systems in docs/manuscript_qmd/hf_paper_newmap.qmd, hsf repo). Drawn in the style of
# fig_glance_2_profile_by_region ("manuscript figures Dec 3", hff-landscape repo): one column per type, one band
# per question, grey-track bars, orange marker = all types.
#
# It answers the comments that shaped Table 1: per country as well as per person (TD-M226, TD-M285), research
# share against health-spending share (JK-M42, JK-M124), growth in levels (SL-M41, JK-M284).
#
# Run prep_system_profile.py first (writes system_profile.csv and system_profile_kpis.csv). Then, from this folder:
#   Rscript make_fig_system_profile.R
# Writes fig_system_profile.png (300 dpi) and fig_system_profile.pdf, 183 mm wide.

# ggtext needs litedown; "manuscript figures Dec 3" keeps it in a git-ignored _rlib (here, next door, or from hsf)
for (lib in c("_rlib", "../manuscript figures Dec 3/_rlib",
              "../../../../../hff-landscape/hff-landscape/manuscript figures Dec 3/_rlib"))
  if (dir.exists(lib)) .libPaths(c(lib, .libPaths()))
source("theme_hee_soft.R")  # hee-landscape soft palette
theme_set(theme_hee())  # wrapped patchwork panels take the default theme: paper background, not white
suppressPackageStartupMessages(library(patchwork))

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
NAME <- c(US = "Private health system (United States)", NHS = "National health service or insurance",
          ESHI = "Etatist social health insurance", SHI = "Social health insurance",
          OOP = "Out-of-pocket financed", DON = "Donor financed")
p$code <- SYS[p$health_system]
p <- p[match(names(NAME), p$code), ]
FEW <- "OOP"  # rests on few publications: drawn in a lighter blue, with a note

# ---- scales (fixed per row; the United States runs off the end of two rows, marked with an arrow) -------------
SHARE_MAX <- ceiling(max(p$share) * 10) / 10                      # 0-40%
PER10M_MAX <- ceiling(max(p$per10m[p$code != "US"]) / 20) * 20   # others fit; US is clipped
MED_MAX <- ceiling(max(p$median_per_country[p$code != "US"]) / 20) * 20
GROW_MAX <- ceiling(max(p$growth, Kn("all_growth")) * 2) / 2
LOG_LO <- -2; LOG_HI <- 4                                         # ratios on a log2 axis, 0.25x to 16x
lx <- function(r) (pmin(pmax(log2(r), LOG_LO), LOG_HI) - LOG_LO) / (LOG_HI - LOG_LO)

# ---- layout (canvas units: x 0-1 per column, y 0-100 downwards, as the Dec 3 profile figure) -------------------
BAR_W <- 0.6
Y <- list(code = 0, name = 5.8, n = 14.2,
          size = 21.5, share = 27.5, per10m = 32.5, median = 37.5,
          ratio = 44, spend = 50, pop = 55,
          grow = 62, growth = 68,
          who = 75, local = 81, oa = 86, funder = 91)
txt <- function(x, y, label, ...) annotate("text", x = x, y = y, label = label, vjust = 1, ...)
canvas <- function(g, right = 10) {
  g + scale_x_continuous(limits = c(0, 1), expand = c(0, 0)) +
    scale_y_reverse(limits = c(100, -1), expand = c(0, 0)) +
    coord_cartesian(clip = "off") + theme_void() + theme(plot.margin = margin(0, right, 0, 0))
}
band <- function(y, title, note) list(
  txt(0, y, title, hjust = 0, fontface = "bold", size = 2.4, colour = hee_ink$primary),
  txt(0, y + 2.6, note, hjust = 0, size = 1.95, colour = hee_ink$muted))
row_lab <- function(y, label) txt(0, y - 0.4, label, hjust = 0, size = 2.15, colour = hee_ink$secondary, lineheight = 0.9)

label_column <- canvas(ggplot() +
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

# a grey track with a blue bar (0..max), the value at the right, an optional orange reference marker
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
# a log2 track with a parity tick at 1x and a dot for the ratio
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

# ---- headline numbers -----------------------------------------------------------------------------------------
kpi_strip <- function(vals, labs) {
  d <- data.frame(x = (seq_along(vals) - 1) / length(vals), v = vals, l = labs)
  ggplot(d) +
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
cols <- wrap_plots(c(list(label_column), lapply(p$code, sys_column)), nrow = 1, widths = widths)
fig <- k / cols + plot_layout(heights = c(0.75, 5.2)) +
  plot_annotation(
    title = "Profile of health financing research by health-system type of the country studied",
    caption = paste0(
      "Health-system type: WeSIS classification of the country's current health system (2022). ",
      "n and shares: the ", num(Kn("n_single_typed")), " single-country publications whose country has a type. ",
      "Countries, per 10 million people, median per country and the two ratios: publication-country counts (a ",
      "publication naming several countries counts once for each) over the ", Kn("n_countries"), " countries with ",
      "a type and at least one million people (", num(Kn("n_pairs")), " counts). Per 10 million people: 0-", PER10M_MAX,
      " scale; median per country: 0-", MED_MAX, " scale; the United States (one country) runs off both scales (▸, ",
      "value printed). Share of research ÷ share of health spending: the type's share of publication-country ",
      "counts divided by its share of current health expenditure (World Bank, WHO Global Health Expenditure ",
      "Database); filled dot. Hollow dot: the same against population. Log scale from 0.25× to 16×; the ",
      "vertical tick marks parity (1×), bold values are above it. Growth: publications in 2021-25 divided by ",
      "those in 2010-14 (0-", GROW_MAX, "× scale). Local author: at least one author based in the country studied, ",
      "among publications with affiliation data. Open access: among publications with a known status (OpenAlex). ",
      "Orange markers: all types together. The out-of-pocket financed type rests on few publications. ",
      K[["dataset"]], ", ", num(Kn("n_studies")), " publications; countries and population from the hff-landscape ",
      "country reference."),
    theme = theme_hee())

W_IN <- 7.2  # full journal page width (183 mm)
H_IN <- 6.6
OUT <- "soft_palette"
dir.create(OUT, showWarnings = FALSE)
ggsave(file.path(OUT, "fig_system_profile.png"), fig, width = W_IN, height = H_IN, dpi = 300, device = ragg::agg_png,
       bg = hee_ink$surface)
ggsave(file.path(OUT, "fig_system_profile.pdf"), fig, width = W_IN, height = H_IN, device = cairo_pdf, bg = hee_ink$surface)
cat("saved soft_palette/fig_system_profile\n")
