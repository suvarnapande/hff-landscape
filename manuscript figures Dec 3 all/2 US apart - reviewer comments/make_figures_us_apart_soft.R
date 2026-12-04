# make_figures_us_apart_soft.R — make_figures_us_apart.R in the hee-landscape SOFT palette (theme_hee_soft.R).
# Versioned copy (3 December 2026): same data and layout; colours only. Writes to soft_palette/. Income groups
# take HEE's income colours (low terracotta, lower middle ochre, upper middle teal, high soft blue); the
# United States is a dark blue next to the other high-income countries. Labels on coloured fills are navy
# (white only on the dark US segment); neutral fills use the HEE grey; backgrounds use the HEE paper colour.
#
# Original header:
# make_figures_us_apart.R — five Dec 3 figures redrawn with the United States apart (3 December 2026).
#
# Versioned copy of the relevant parts of "manuscript figures Dec 3/make_figures_dec3.R" (hff-landscape),
# same theme_hee print style. That folder is not changed.
#   - fig2: functions by income group, now one stacked bar of counts per function with totals (T. Drake,
#     TD-M167, TD-M168), segmented United States / other high income / upper middle / lower middle / low.
#   - fig3, profile by WHO region: United States apart from the rest of the Americas (J. Kutzin, JK-M170, M172).
#   - fig7, open access: United States apart from other high-income countries (JK-M154, M163, M165, A144, A145).
#
# Run prep_us_apart.py first. Then, from this folder:
#   Rscript make_figures_us_apart_soft.R            all five figures
#   Rscript make_figures_us_apart_soft.R fig2       only figures whose file name contains these strings

for (p in c("_rlib", "../manuscript figures Dec 3/_rlib",
            "../../../../../hff-landscape/hff-landscape/manuscript figures Dec 3/_rlib"))
  if (dir.exists(p)) .libPaths(c(normalizePath(p), .libPaths()))
source("theme_hee_soft.R")  # hee-landscape soft palette
theme_set(theme_hee())  # wrapped patchwork panels take the default theme: paper background, not white
suppressPackageStartupMessages(library(patchwork))

ONLY <- commandArgs(trailingOnly = TRUE)
W_IN <- 7.2  # full journal page width (183 mm)
OUT <- "soft_palette"
dir.create(OUT, showWarnings = FALSE)
save_fig <- function(p, name, h) {
  if (length(ONLY) && !any(vapply(ONLY, grepl, TRUE, x = name, fixed = TRUE))) return(invisible())
  ggsave(file.path(OUT, paste0(name, ".png")), p, width = W_IN, height = h, dpi = 300, device = ragg::agg_png,
         bg = hee_ink$surface)
  ggsave(file.path(OUT, paste0(name, ".pdf")), p, width = W_IN, height = h, device = cairo_pdf, bg = hee_ink$surface)
  cat("saved", name, "\n")
}
num <- function(x) format(round(x), big.mark = ",", trim = TRUE)
pct <- function(x) paste0(round(x), "%")
wrap <- function(x, w) vapply(x, function(s) paste(strwrap(s, w), collapse = "\n"), "")

kp <- read.csv("kpis.csv", colClasses = "character")
K <- setNames(kp$value, kp$key)
Kn <- function(k) as.numeric(K[[k]])
DATASET <- "HFF dataset of 1 December 2026"
FN_NOTE <- paste0(num(Kn("n_fn_tagged")), " studies with a financing function; the ", num(Kn("n_no_function")),
                  " benefit incidence analyses, which are not assigned one, are left out")
INCOME_NOTE <- paste0("Income: World Bank income group of the country studied in the study's publication year; the ",
                      "United States (high income throughout) is shown apart from the other high-income countries.")
REGION_NOTE <- paste0("WHO regions, with the United States shown apart from the rest of the Region of the Americas ",
                      "(it is ", pct(Kn("us_pct_of_amr_single")), " of the region's single-country studies); Taiwan and ",
                      "Hong Kong (Western Pacific) and Kosovo (European), which WHO does not assign, take the WHO region ",
                      "of their UN M49 sub-region.")
FN_SHORT <- c("Revenue Raising" = "Revenue raising",
              "Recurrent financing for the procurement and distribution of supply chain inputs" = "Supply-chain financing",
              "Capital investment: other health system inputs" = "Capital investment: other inputs")
short_fn <- function(x) unname(ifelse(x %in% names(FN_SHORT), FN_SHORT[x], x))
INC5 <- c("United States", "Other high income", "Upper middle income", "Lower middle income", "Low income")
pal_inc5 <- setNames(c(hee_seq[12], hee_income[["High income"]], hee_income[["Upper middle income"]],
                       hee_income[["Lower middle income"]], hee_income[["Low income"]]), INC5)
REG_SHORT <- c("African Region" = "African", "United States" = "United States",
               "Americas without the United States" = "Americas without the US",
               "South-East Asia Region" = "South-East Asia", "European Region" = "European",
               "Eastern Mediterranean Region" = "Eastern Mediterranean", "Western Pacific Region" = "Western Pacific")
panel_title <- theme(plot.title = element_text(face = "bold", size = rel(1.0), colour = hee_ink$primary,
                                               margin = margin(b = 4)))
kpi_strip <- function(vals, labs) {
  d <- data.frame(x = (seq_along(vals) - 1) / length(vals), v = vals, l = labs)
  ggplot(d) +
    geom_text(aes(x, 1, label = v), hjust = 0, vjust = 1, fontface = "bold", size = 6.2, colour = hee_ink$primary) +
    geom_text(aes(x, 0.5, label = l), hjust = 0, vjust = 1, size = 2.5, colour = hee_ink$secondary, lineheight = 1.05) +
    scale_x_continuous(limits = c(0, 1), expand = c(0, 0)) +
    scale_y_continuous(limits = c(-0.1, 1.02), expand = c(0, 0)) +
    theme_void() + theme(plot.margin = margin(6, 0, 0, 0))
}

# =========================================================================================
# Figure 2: financing functions by income group, stacked counts with totals
# =========================================================================================
f2 <- read.csv("fig2_functions_by_income_stacked.csv")
ord2 <- unique(f2[, c("function.", "n_function")])
f2$fn <- factor(short_fn(f2$function.), levels = short_fn(ord2$function.[order(ord2$n_function)]))
f2$group <- factor(f2$group, levels = rev(INC5))  # rev: ggplot stacks the last level at the baseline
f2$seg_share <- 100 * f2$n / f2$n_function
tot2 <- aggregate(n ~ fn, f2, sum)
lmic2 <- aggregate(n ~ fn, f2[f2$group %in% INC5[3:5], ], sum)
tot2$lmic <- 100 * lmic2$n[match(tot2$fn, lmic2$fn)] / tot2$n
xmax2 <- max(tot2$n) * 1.24
n_grp2 <- unique(f2[, c("group", "n_group")])
p2 <- ggplot(f2, aes(n, fn, fill = group)) +
  geom_col(width = 0.72) +
  geom_text(aes(label = ifelse(n >= 0.045 * max(tot2$n) & seg_share >= 9, pct(seg_share), "")),
            position = position_stack(vjust = 0.5), size = 2.2,
            colour = ifelse(f2$group %in% c("United States"), "white", hee_ink$primary)) +
  geom_text(data = tot2, aes(n, fn, label = paste0(num(n), "  ·  LMIC ", pct(lmic))), inherit.aes = FALSE,
            hjust = -0.06, size = 2.4, colour = hee_ink$secondary) +
  scale_fill_manual(values = pal_inc5, breaks = INC5, name = NULL,
                    labels = paste0(INC5, " (", num(n_grp2$n_group[match(INC5, n_grp2$group)]), ")")) +
  scale_x_continuous(labels = label_comma(), limits = c(0, xmax2), expand = c(0, 0)) +
  labs(title = "Financing functions studied, by income group of the country studied",
       x = "Single-country studies", y = NULL,
       caption = paste0("Base: ", num(Kn("n_fig2_base")), " single-country studies with a World Bank income group and a ",
                        "financing function (number per group in the legend). Bar length: studies addressing the function; ",
                        "segments: the income group of the country studied, with the share of the function's studies ",
                        "printed where the segment is wide enough. LMIC: share of the function's studies on a low- or ",
                        "middle-income country. ", INCOME_NOTE, " A study can address several functions, so the bars sum ",
                        "to more than the base. ", DATASET, ".")) +
  theme_hee(grid = "none") +
  theme(legend.location = "plot", legend.position = "top") +
  guides(fill = guide_legend(nrow = 2, byrow = TRUE))
save_fig(p2, "fig2_functions_by_income_stacked", 4.4)

# =========================================================================================
# Figure 3: financing functions by WHO region, United States apart
# =========================================================================================
f3 <- read.csv("fig3_functions_by_region.csv")
f3$fn <- factor(short_fn(f3$function.), levels = rev(short_fn(unique(f3$function.))))
reg3 <- unique(f3[, c("region", "n")])
reg3$lab <- paste0(wrap(REG_SHORT[reg3$region], 11), "\n(n = ", num(reg3$n), ")")
f3$col <- factor(reg3$lab[match(f3$region, reg3$region)], levels = reg3$lab)
max3 <- max(f3$share)
p3 <- ggplot(f3, aes(col, fn, fill = share)) +
  geom_tile(colour = hee_ink$surface, linewidth = 0.8) +
  geom_text(aes(label = pct(share), colour = share > 0.7 * max3), size = 2.5) +
  scale_fill_gradientn(colours = hee_seq, limits = c(0, max3), labels = function(x) paste0(x, "%"),
                       guide = guide_colourbar(barwidth = unit(6, "pt"), barheight = unit(60, "pt"))) +
  scale_colour_manual(values = c(`TRUE` = "white", `FALSE` = hee_ink$primary), guide = "none") +
  labs(title = "Financing functions studied, by WHO region of the country studied", x = NULL, y = NULL,
       caption = paste0("Share of each column's single-country studies with a financing function that address each ",
                        "function (n under each column). ", REGION_NOTE, " A study can address several functions, ",
                        "so columns sum to more than 100%. ", FN_NOTE, ". ", DATASET, ".")) +
  theme_hee(grid = "none") +
  theme(legend.position = "right", axis.text.x = element_text(lineheight = 1.05, size = rel(0.85)))
save_fig(p3, "fig3_functions_by_who_region", 4.6)

# =========================================================================================
# Figure 7: where authors are based, by income group
# =========================================================================================
f7 <- read.csv("fig7_author_location_by_income.csv")
LOC <- c("Authors based only in the country studied", "Authors based in and outside the country",
         "No author based in the country")
f7$location <- factor(f7$location, levels = rev(LOC))
lab7 <- unique(f7[, c("income", "n")])
lab7$lab <- paste0(lab7$income, " (", num(lab7$n), ")")
f7$inc <- factor(lab7$lab[match(f7$income, lab7$income)], levels = rev(lab7$lab[match(INC5, lab7$income)]))
p7 <- ggplot(f7, aes(share, inc, fill = location)) +
  geom_col(width = 0.7) +
  geom_text(aes(label = ifelse(share >= 5, pct(share), "")), position = position_stack(vjust = 0.5),
            size = 2.6, colour = hee_ink$primary) +
  scale_fill_manual(values = setNames(c(hee_cat[["blue"]], hee_neutral, hee_cat[["orange"]]), LOC), breaks = LOC) +
  scale_x_continuous(labels = function(x) paste0(x, "%"), expand = c(0, 0)) +
  labs(title = "Where the authors of studies about each income group are based",
       x = "Share of single-country studies", y = NULL,
       caption = paste0(num(sum(f7$studies)), " single-country studies with at least one author affiliation ",
                        "country (OpenAlex); n per group in brackets. ", INCOME_NOTE,
                        " Author locations do not show who led the research. ", DATASET, ".")) +
  theme_hee(grid = "none") +
  theme(legend.location = "plot")
save_fig(p7, "fig7_author_location_by_income", 3.5)

# =========================================================================================
# Open access by income group
# =========================================================================================
tab <- read.csv("oa_by_income.csv")
tab$share <- 100 * tab$n_oa / tab$n
tab$label <- c("All studies with a DOI", "Studies on low- and\nmiddle-income countries",
               "Studies on other\nhigh-income countries", "Studies on the\nUnited States",
               "Studies on several groups", "No country income group")
tab$label <- factor(tab$label, rev(tab$label))
tab$minor <- tab$group %in% c("Several groups", "No income group")
long <- rbind(data.frame(tab, status = "Open access", value = tab$share),
              data.frame(tab, status = "Not open access", value = 100 - tab$share))
long$fill <- ifelse(long$status == "Not open access", "Not open access",
                    ifelse(long$minor, "Open access (other groups)", "Open access"))
pal_oa <- c("Open access" = hee_cat[["blue"]], "Open access (other groups)" = hee_seq[5], "Not open access" = hee_ink$grid)
p_oa <- ggplot(long, aes(value, label, fill = fill)) +
  geom_col(width = 0.66) +
  geom_text(data = tab, aes(x = 2, y = label, label = pct(share), colour = ifelse(minor, "minor", "major")),
            inherit.aes = FALSE, hjust = 0, size = 3, fontface = "bold") +
  geom_text(data = tab, aes(x = 101.5, y = label, label = paste0("n = ", num(n))),
            inherit.aes = FALSE, hjust = 0, size = 2.5, colour = hee_ink$secondary) +
  geom_vline(xintercept = tab$share[1], linewidth = 0.3, linetype = "22", colour = hee_ink$secondary) +
  annotate("text", x = tab$share[1] + 0.8, y = nrow(tab) + 0.5, label = paste0("all studies: ", pct(tab$share[1])),
           hjust = 0, vjust = 0, size = 2.3, colour = hee_ink$secondary) +
  scale_fill_manual(values = pal_oa, breaks = c("Open access", "Not open access")) +
  scale_colour_manual(values = c(major = hee_ink$primary, minor = hee_ink$primary), guide = "none") +
  scale_x_continuous(labels = function(x) paste0(x, "%"), breaks = seq(0, 100, 25), limits = c(0, 112), expand = c(0, 0)) +
  scale_y_discrete(expand = expansion(add = c(0.6, 1))) +
  labs(title = if (tab$share[tab$group == "United States"] < tab$share[1])
                 "Most health financing studies are open access, fewer of those on the United States"
               else "Most health financing studies are open access", x ="Share of studies with a DOI", y = NULL,
       caption = paste0("n = ", num(tab$n[1]), " studies with a DOI and a known open-access status (OpenAlex). ",
                        "Income group: World Bank income group of each country studied in the study's publication year. ",
                        "Each row holds studies naming only countries of that group; studies on the United States name ",
                        "only the United States. Studies naming countries of several groups (including the United States ",
                        "with another country) and studies naming no country with an income group are shown for ",
                        "completeness. ", DATASET, ".")) +
  theme_hee(grid = "none") +
  theme(panel.grid.major.x = element_blank(), axis.text.y = element_text(lineheight = 1.05))
save_fig(p_oa, "fig_open_access_by_income", 3.6)

# =========================================================================================
# Profile of studies by WHO region (single-country studies), United States apart
# =========================================================================================
REGIONS <- c(AFR = "African Region", US = "United States", AMR = "Americas without the United States",
             SEAR = "South-East Asia Region", EUR = "European Region", EMR = "Eastern Mediterranean Region",
             WPR = "Western Pacific Region")
REG_NAME <- c(AFR = "African Region", US = "United States", AMR = "Americas without the United States",
              SEAR = "South-East Asia Region", EUR = "European Region", EMR = "Eastern Mediterranean Region",
              WPR = "Western Pacific Region")
rf <- f3
rf$fn <- short_fn(rf$function.)
fn_order <- short_fn(unique(f3$function.))
fp <- read.csv("region_fp.csv")
tr <- read.csv("region_trend.csv")
all_tr <- tr[tr$region == "All regions", ]
k2 <- kpi_strip(
  c(pct(Kn("top_fn_pct")), pct(Kn("fp_pct")), pct(Kn("us_pct_of_amr_single"))),
  c(paste0("of studies address ", tolower(K[["top_fn"]]), ",\nthe most studied function"),
    "of studies measure\nfinancial protection",
    "of single-country studies in the Americas\nare on the United States"))
FN_Y <- setNames(25 + (seq_along(fn_order) - 1) * 5.6, fn_order)
FN_MAX <- ceiling(max(rf$share) / 10) * 10
FP_MAX <- max(10, ceiling(max(fp$fp_share_single, fp$all_fp_share) / 5) * 5)
BAR_W <- 0.66
txt <- function(x, y, label, ...) annotate("text", x = x, y = y, label = label, vjust = 1, ...)
canvas <- function(p, right = 8) {
  p + scale_x_continuous(limits = c(0, 1), expand = c(0, 0)) +
    scale_y_reverse(limits = c(100, -1), expand = c(0, 0)) +
    coord_cartesian(clip = "off") + theme_void() + theme(plot.margin = margin(0, right, 0, 0))
}
label_column <- canvas(ggplot() +
  txt(0, 15.5, "Financing functions", hjust = 0, fontface = "bold", size = 2.4, colour = hee_ink$primary) +
  txt(0, 19.3, "Share of single-country studies", hjust = 0, size = 2.0, colour = hee_ink$muted) +
  txt(0, FN_Y - 0.4, wrap(fn_order, 22), hjust = 0, size = 2.15, colour = hee_ink$secondary, lineheight = 0.9) +
  txt(0, 80, "Financial protection\nmeasured", hjust = 0, fontface = "bold", size = 2.4, colour = hee_ink$primary,
      lineheight = 0.95) +
  txt(0, 89.5, "Single-country studies\nwith objectives coded;\norange = all studies", hjust = 0, size = 2.0,
      colour = hee_ink$muted, lineheight = 0.95), right = 6)
region_column <- function(code) {
  r <- REGIONS[[code]]
  d <- rf[rf$region == r, ]
  d$y <- FN_Y[d$fn]
  d$top <- d$share == max(d$share)
  f <- fp[fp$region == r, ]
  canvas(ggplot() +
    txt(0, 0, code, hjust = 0, fontface = "bold", size = 3.6, colour = hee_ink$primary) +
    txt(0, 6.5, wrap(REG_NAME[[code]], 15), hjust = 0, size = 2.2, colour = hee_ink$secondary, lineheight = 0.95) +
    txt(0, 16.5, paste0("n = ", num(d$n[1])), hjust = 0, size = 2.3, colour = hee_ink$primary) +
    annotate("rect", xmin = 0, xmax = BAR_W, ymin = d$y - 0.2, ymax = d$y + 2.2, fill = hee_ink$grid) +
    annotate("rect", xmin = 0, xmax = pmin(d$share, FN_MAX) / FN_MAX * BAR_W, ymin = d$y - 0.2, ymax = d$y + 2.2,
             fill = ifelse(d$top, hee_seq[11], hee_cat[["blue"]])) +
    txt(1, d$y - 0.6, pct(d$share), hjust = 1, size = 2.1, colour = hee_ink$primary,
        fontface = ifelse(d$top, "bold", "plain")) +
    txt(0, 80, paste0(pct(f$fp_share_single), " measure\nfinancial\nprotection"), hjust = 0, fontface = "bold",
        size = 2.2, colour = hee_ink$primary, lineheight = 0.95) +
    annotate("rect", xmin = 0, xmax = 1, ymin = 91, ymax = 94, fill = hee_ink$grid) +
    annotate("rect", xmin = 0, xmax = f$fp_share_single / FP_MAX, ymin = 91, ymax = 94, fill = hee_cat[["blue"]]) +
    annotate("segment", x = f$all_fp_share / FP_MAX, xend = f$all_fp_share / FP_MAX, y = 90, yend = 95,
             colour = hee_cat[["orange"]], linewidth = 0.6))
}
trend_plot <- function(code, first) {
  d <- tr[tr$region == REGIONS[[code]], ]
  ggplot(d, aes(year)) +
    geom_line(data = all_tr, aes(y = at_least_one), colour = hee_ink$muted, linewidth = 0.45) +
    geom_line(aes(y = two_or_more), colour = hee_ink$primary, linewidth = 0.45, linetype = "22") +
    geom_line(aes(y = at_least_one), colour = hee_ink$primary, linewidth = 0.5) +
    scale_x_continuous(breaks = range(d$year)) +
    scale_y_continuous(limits = c(0, 100), breaks = c(0, 100), labels = c("0%", "100%")) +
    labs(x = NULL, y = NULL) +
    theme_hee(grid = "y", base_size = 6.5) +
    theme(axis.text.x = element_text(hjust = c(0, 1)), plot.margin = margin(2, 8, 2, 0),
          axis.text.y = element_blank())
}
trend_label <- canvas(ggplot() +
  txt(0, 2, "Countries with\na study, over time", hjust = 0, fontface = "bold", size = 2.4,
      colour = hee_ink$primary, lineheight = 0.95) +
  txt(0, 30, "Scale 0-100%\nSolid: at least 1\nDashed: 2 or more\nGrey: all regions,\nat least 1", hjust = 0, size = 2.0,
      colour = hee_ink$muted, lineheight = 1.0), right = 6)
widths <- c(1.3, rep(1, length(REGIONS)))
cols <- wrap_plots(c(list(label_column), lapply(names(REGIONS), region_column)), nrow = 1, widths = widths)
trends <- wrap_plots(c(list(trend_label), lapply(seq_along(REGIONS), function(i) trend_plot(names(REGIONS)[i], i == 1))),
                     nrow = 1, widths = widths)
glance2 <- k2 / cols / trends +
  plot_layout(heights = c(0.8, 4.0, 0.85)) +
  plot_annotation(
    title = "Profile of studies by WHO region, with the United States apart",
    caption = paste0(
      "Single-country studies. ", REGION_NOTE, " n = single-country studies in the column with a financing function. ",
      "Financing functions: share of those studies addressing each function (as in Figure 3), on a 0-", FN_MAX,
      "% scale (darker bar and bold = the function studied most); a study can address several functions, so a column's ",
      "shares sum to more than 100%. Financial protection: share of the column's single-country studies with objectives ",
      "coded that measure financial protection, on a 0-", FP_MAX, "% scale; orange marker: all ", num(Kn("n_obj_base")),
      " studies with objectives coded (", pct(Kn("fp_pct")), "). Trends: cumulative share of the column's countries with ",
      "at least one study (solid) or two or more (dashed); the United States is one country, so its line is 0% or 100%; ",
      "grey: all regions, at least one; ", max(tr$year) + 1, " is left out as incomplete. ", FN_NOTE, ". ", DATASET, "."),
    theme = theme_hee())
save_fig(glance2, "fig_glance_2_profile_by_region", 6.8)

cat("done\n")
