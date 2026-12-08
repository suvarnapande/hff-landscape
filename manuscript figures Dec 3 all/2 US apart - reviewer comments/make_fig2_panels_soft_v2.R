# make_fig2_panels_soft_v2.R — Figure 2 as two stacked-bar panels, hee-landscape soft palette (7 December 2026).
#
# Versioned copy of the fig2 part of make_figures_us_apart_soft.R; that script and its outputs are unchanged.
#   a  Income groups within each financing function: the existing fig2 (counts, stacked by income group).
#   b  Financing functions within each income group (the "conversely" reading in the text): one bar per income
#      group, plus all high income (US + other HICs) and all L&MICs, stacked by function.
# A study can address several functions, so panel b is drawn two ways:
#   _studies   segment = share of the group's studies addressing the function (the numbers quoted in the text);
#              bars run past 100%.
#   _mentions  segment = the function's share of the group's function mentions; bars sum to 100%.
#
# Data: prep_fig2_panels_v2.py (HFF_dec1_clean_v2_20261204.csv, income_group_pubyear_clean). Run it first, then:
#   Rscript make_fig2_panels_soft_v2.R
# Writes soft_palette/fig2_functions_by_income_panels_{studies,mentions}_v2.png/.pdf.

for (p in c("_rlib", "../1 main figures - Oct 19 set redrawn/_rlib", "../manuscript figures Dec 3/_rlib"))
  if (dir.exists(p)) .libPaths(c(normalizePath(p), .libPaths()))
source("theme_hee_soft.R")
theme_set(theme_hee())
suppressPackageStartupMessages(library(patchwork))

W_IN <- 7.2  # full journal page width (183 mm)
OUT <- "soft_palette"
dir.create(OUT, showWarnings = FALSE)
num <- function(x) format(round(x), big.mark = ",", trim = TRUE)
pct <- function(x) paste0(round(x), "%")

kp <- read.csv("kpis_fig2_panels_v2.csv", colClasses = "character")
K <- setNames(kp$value, kp$key)
DATASET <- "HFF dataset of 1 December 2026 (v2 of 4 December)"
INCOME_NOTE <- paste0("Income: World Bank income group of the country studied in the study's publication year; the ",
                      "United States (high income throughout) is shown apart from the other high-income countries.")
FN_SHORT <- c("Revenue Raising" = "Revenue raising",
              "Recurrent financing for the procurement and distribution of supply chain inputs" = "Supply-chain financing",
              "Capital investment: other health system inputs" = "Capital investment: other inputs")
short_fn <- function(x) unname(ifelse(x %in% names(FN_SHORT), FN_SHORT[x], x))
INC5 <- c("United States", "Other high income", "Upper middle income", "Lower middle income", "Low income")
pal_inc5 <- setNames(c(hee_seq[12], hee_income[["High income"]], hee_income[["Upper middle income"]],
                       hee_income[["Lower middle income"]], hee_income[["Low income"]]), INC5)
panel_title <- theme(plot.title = element_text(face = "bold", size = rel(1.0), colour = hee_ink$primary,
                                               margin = margin(b = 4)))

# =========================================================================================
# Panel a: income groups within each function (as fig2_functions_by_income_stacked)
# =========================================================================================
fa <- read.csv("fig2_panel_a_v2.csv")
orda <- unique(fa[, c("function.", "n_function")])
fa$fn <- factor(short_fn(fa$function.), levels = short_fn(orda$function.[order(orda$n_function)]))
fa$group <- factor(fa$group, levels = rev(INC5))  # rev: ggplot stacks the last level at the baseline
fa$seg_share <- 100 * fa$n / fa$n_function
tota <- aggregate(n ~ fn, fa, sum)
lmica <- aggregate(n ~ fn, fa[fa$group %in% INC5[3:5], ], sum)
tota$lmic <- 100 * lmica$n[match(tota$fn, lmica$fn)] / tota$n
n_grp <- unique(fa[, c("group", "n_group")])
pa <- ggplot(fa, aes(n, fn, fill = group)) +
  geom_col(width = 0.72) +
  geom_text(aes(label = ifelse(n >= 0.045 * max(tota$n) & seg_share >= 9, pct(seg_share), "")),
            position = position_stack(vjust = 0.5), size = 2.2,
            colour = ifelse(fa$group %in% "United States", "white", hee_ink$primary)) +
  geom_text(data = tota, aes(n, fn, label = paste0(num(n), "  ·  L&MICs ", pct(lmic))), inherit.aes = FALSE,
            hjust = -0.06, size = 2.3, colour = hee_ink$secondary) +
  scale_fill_manual(values = pal_inc5, breaks = INC5, name = NULL,
                    labels = paste0(INC5, " (", num(n_grp$n_group[match(INC5, n_grp$group)]), ")")) +
  scale_x_continuous(labels = label_comma(), limits = c(0, max(tota$n) * 1.34), expand = c(0, 0)) +
  labs(title = "a   Income groups within each financing function", x = "Single-country studies", y = NULL) +
  theme_hee(grid = "none") + panel_title +
  theme(legend.location = "plot", legend.position = "top") +
  guides(fill = guide_legend(nrow = 2, byrow = TRUE))

# =========================================================================================
# Panel b: functions within each income group
# =========================================================================================
fb0 <- read.csv("fig2_panel_b_v2.csv")
FN_ALL <- short_fn(unique(fa$function.[order(-fa$n_function)]))  # most studied first
# Pooling at the baseline (the text compares it first), then benefits decisions, purchasing, revenue raising
FN_B <- c("Pooling", "Benefits decisions", "Purchasing", "Revenue raising", setdiff(FN_ALL, c("Pooling",
          "Benefits decisions", "Purchasing", "Revenue raising")))
# function colours: the hee-landscape soft palette's categorical slots in order (theme_hee_soft.R hee_cat), then the
# HEE neutral grey and grid colour for the two smallest functions; labels in navy ink, as on the other soft figures
pal_fn <- setNames(c(hee_cat[c("blue", "orange", "aqua", "yellow", "violet", "magenta", "green")],
                     hee_neutral, hee_ink$grid), FN_B)
fn_text <- setNames(rep(hee_ink$primary, length(FN_B)), FN_B)
ROWS <- c("United States", "Other high income", "All high income",
          "Upper middle income", "Lower middle income", "Low income", "All L&MICs")
BLOCK <- setNames(rep(c("High income", "Low and middle income"), c(3, 4)), ROWS)
fb0$fn <- factor(short_fn(fb0$function.), levels = rev(FN_B))
fb0$block <- factor(BLOCK[fb0$group], levels = c("High income", "Low and middle income"))
fb0$row_lab <- ifelse(grepl("^All ", fb0$group), paste0("**", fb0$group, "**"), fb0$group)
fb0$row_lab <- paste0(fb0$row_lab, " (", num(fb0$n_group), ")")
row_levels <- rev(unique(fb0$row_lab[match(ROWS, fb0$group)]))
fb0$row <- factor(fb0$row_lab, levels = row_levels)

panel_b <- function(measure) {
  fb <- fb0
  fb$v <- fb[[measure]]
  tot <- aggregate(v ~ row + block + group, fb, sum)
  studies <- measure == "share_of_studies"
  xmax <- if (studies) ceiling(max(tot$v) / 10) * 10 + 22 else 100
  ggplot(fb, aes(v, row, fill = fn)) +
    geom_col(width = 0.72) +
    geom_col(data = tot[grepl("^All ", tot$group), ], aes(v, row), inherit.aes = FALSE, width = 0.72,
             fill = NA, colour = hee_ink$primary, linewidth = 0.35) +
    geom_text(aes(label = ifelse(v >= 6.5, pct(v), ""), colour = fn), position = position_stack(vjust = 0.5),
              size = 2.2, show.legend = FALSE) +
    { if (studies) geom_text(data = tot, aes(v, row, label = paste0(pct(v))), inherit.aes = FALSE,
                             hjust = -0.15, size = 2.3, colour = hee_ink$secondary) } +
    facet_grid(block ~ ., scales = "free_y", space = "free_y", switch = "y") +
    scale_fill_manual(values = pal_fn, breaks = FN_B, name = NULL) +
    scale_colour_manual(values = fn_text, guide = "none") +
    scale_x_continuous(labels = function(x) paste0(x, "%"), limits = c(0, xmax), expand = c(0, 0),
                       breaks = seq(0, if (studies) 150 else 100, 25)) +
    labs(title = "b   Financing functions within each income group",
         x = if (studies) "Share of the group's single-country studies addressing each function"
             else "Share of the group's function mentions", y = NULL) +
    theme_hee(grid = "none") + panel_title +
    theme(legend.location = "plot", legend.position = "top", legend.text = element_text(size = rel(0.8)),
          axis.text.y = ggtext::element_markdown(colour = hee_ink$secondary, size = rel(0.88), hjust = 1),
          axis.text.y.left = ggtext::element_markdown(colour = hee_ink$secondary, hjust = 1),
          strip.text = element_blank(), panel.spacing.y = unit(8, "pt")) +
    guides(fill = guide_legend(nrow = 3, byrow = TRUE))
}

caption <- function(measure) {
  b <- if (measure == "share_of_studies")
    paste0("Panel b: share of each group's studies that address each function; a study can address several functions, ",
           "so a bar's segments overlap and add up to more than 100% (total at the end of the bar). ")
  else paste0("Panel b: each function's share of all function mentions in the group's studies (a study addressing ",
              "two functions counts twice), so each bar sums to 100%. ")
  paste0("Base: ", num(as.numeric(K[["n_fig2_base"]])), " single-country studies with a World Bank income group and a ",
         "financing function (number per group in panel a's legend and panel b's labels). Panel a: bar length = studies ",
         "addressing the function; segments = income group of the country studied, with the share of the function's ",
         "studies printed where the segment is wide enough; L&MICs = share of the function's studies on a low- or ",
         "middle-income country. ", b, "All high income = United States + other high income; all L&MICs = upper middle ",
         "+ lower middle + low income (outlined bars). Shares under 6.5% are not printed. ", INCOME_NOTE, " ", DATASET, ".")
}

for (m in c("share_of_studies", "share_of_mentions")) {
  fig <- (pa / panel_b(m)) +
    plot_layout(heights = c(1.15, 1)) +
    plot_annotation(title = "Financing functions studied, by income group of the country studied",
                    caption = caption(m), theme = theme_hee())
  name <- paste0("fig2_functions_by_income_panels_", sub("share_of_", "", m), "_v2")
  ggsave(file.path(OUT, paste0(name, ".png")), fig, width = W_IN, height = 8.6, dpi = 300, device = ragg::agg_png,
         bg = hee_ink$surface)
  ggsave(file.path(OUT, paste0(name, ".pdf")), fig, width = W_IN, height = 8.6, device = cairo_pdf,
         bg = hee_ink$surface)
  cat("saved", name, "\n")
}
