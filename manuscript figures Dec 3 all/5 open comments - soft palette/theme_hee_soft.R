# theme_hee_soft.R — theme_hee.R with the hee-landscape SOFT palette (3 December 2026).
#
# Versioned copy of theme_hee.R. Same object names (hee_cat, hee_seq, hee_ord, hee_div, hee_ink, theme_hee,
# notes), so a figure script switches palette by sourcing this file instead. theme_hee.R is unchanged.
#
# Source of the colours: the hee-landscape repository, which moved its figures from the saturated palette
# in theme_hee.R to a soft one (scripts/figure_style.py, scripts/recolour_authorship_figures.py,
# scripts/build_remaining_figures_reconciled.R, docs/app.js, docs/styles.css; October 2026):
#   income groups  Low #D98F7A (terracotta), Lower middle #D6B264 (ochre), Upper middle #62A89B (teal),
#                  High #6D91BE (soft blue); lavender #9B87B8; neutral grey #B7BBC5
#   surface        #FAF9F7 warm off-white; title ink #10243e navy; caption/subtitle #5a564d
# The saturated slots map onto these the way recolour_authorship_figures.py maps them
# (blue -> soft blue, orange -> terracotta, teal/aqua -> teal, amber/yellow -> ochre).
#
# These hues are lighter and less saturated than theme_hee.R's, so white text on a filled bar is weaker.
# The *_soft.R scripts print labels on fills in navy ink instead, except on the darkest fills.

suppressPackageStartupMessages({
  library(ggplot2); library(scales); library(grid); library(ggtext)
})

# ---- slots ---------------------------------------------------------------
hee_cat <- c(
  blue    = "#6D91BE",  # HEE high income
  orange  = "#D98F7A",  # HEE low income (terracotta)
  aqua    = "#62A89B",  # HEE upper middle income (teal)
  yellow  = "#D6B264",  # HEE lower middle income (ochre)
  magenta = "#B79BCB",  # HEE SOFT_COLORWAY lilac
  green   = "#88B7A8",  # HEE SOFT_COLORWAY sage
  violet  = "#9B87B8",  # HEE lavender
  red     = "#B23A48"   # HEE class palette red
)
hee_cat3 <- unname(hee_cat[1:3])

# HEE income-group colours, by World Bank group name
hee_income <- c("Low income" = "#D98F7A", "Lower middle income" = "#D6B264",
                "Upper middle income" = "#62A89B", "High income" = "#6D91BE")

# one hue, light -> dark, for magnitude: a soft-blue ramp through the HEE blue (#6D91BE) at step 8,
# the step the saturated blue held in theme_hee.R, so hee_seq[4], [5], [11], [12] keep their roles
hee_seq <- gradient_n_pal(c("#EEF3F7", "#C9DAEA", "#9DB8D6", "#6D91BE", "#476F94", "#2B4D73", "#183453"),
                          values = c(0, 0.2, 0.4, 7 / 12, 0.78, 0.9, 1))(seq(0, 1, length.out = 13))
hee_ord <- hee_seq[4:13]
hee_div <- c(low = "#476F94", mid = "#F1EFEA", high = "#B05B47")

hee_ink <- list(primary = "#10243e", secondary = "#5a564d", muted = "#6b7280",
                grid = "#e7e3da", surface = "#FAF9F7")
# neutral FILL for "other / unknown / not classified" categories (HEE's "Unknown" grey). hee_ink$muted
# stays for muted TEXT and reference lines.
hee_neutral <- "#B7BBC5"

pal_eval <- c(
  "Cost-utility"       = hee_cat[["blue"]],
  "Cost-effectiveness" = hee_cat[["orange"]],
  "Cost-consequence"   = hee_cat[["aqua"]],
  "Cost-benefit"       = hee_cat[["yellow"]],
  "Cost-minimisation"  = hee_cat[["magenta"]],
  "Budget impact"      = hee_cat[["violet"]],
  "Cost of illness"    = hee_cat[["green"]],
  "None"               = hee_neutral
)
pal_income <- c(
  "High income"         = hee_cat[["blue"]],
  "Low & middle income" = hee_cat[["orange"]],
  "Mixed"               = hee_cat[["aqua"]],
  "Not reported"        = hee_neutral
)
pal_design <- c(
  "RCT"                           = hee_cat[["blue"]],
  "Quasi-experimental"            = hee_cat[["orange"]],
  "Observational"                 = hee_cat[["aqua"]],
  "Literature/registry synthesis" = hee_cat[["yellow"]],
  "Review"                        = hee_cat[["magenta"]],
  "Qualitative"                   = hee_cat[["violet"]],
  "Other"                         = hee_neutral
)

# ---- theme (as theme_hee.R; colours come from hee_ink) -------------------
theme_hee <- function(base_size = 9, grid = "y") {
  th <- theme_minimal(base_size = base_size, base_family = "sans") +
    theme(
      plot.title.position = "plot",
      plot.caption.position = "plot",
      plot.title    = element_text(face = "bold", size = rel(1.25),
                                   colour = hee_ink$primary, margin = margin(b = 3)),
      # textboxes re-flow to the plot width; no backticks in titles or captions (see theme_hee.R)
      plot.subtitle = ggtext::element_textbox_simple(
                        size = rel(1.0), colour = hee_ink$secondary,
                        margin = margin(b = 10), lineheight = 1.3),
      plot.caption  = ggtext::element_textbox_simple(
                        size = rel(0.82), colour = hee_ink$secondary, hjust = 0,
                        margin = margin(t = 10), lineheight = 1.25),
      axis.title    = element_text(size = rel(0.92), colour = hee_ink$secondary),
      axis.text     = element_text(size = rel(0.88), colour = hee_ink$secondary),
      axis.ticks    = element_blank(),
      panel.grid.major = element_line(colour = hee_ink$grid, linewidth = 0.3),
      panel.grid.minor = element_blank(),
      legend.position  = "top",
      legend.justification = "left",
      legend.title     = element_blank(),
      legend.text      = element_text(size = rel(0.88), colour = hee_ink$secondary),
      legend.key.size  = unit(9, "pt"),
      legend.margin    = margin(b = 2),
      strip.text       = element_text(face = "bold", size = rel(0.92),
                                      colour = hee_ink$primary, hjust = 0),
      plot.background  = element_rect(fill = hee_ink$surface, colour = NA),
      panel.background = element_rect(fill = hee_ink$surface, colour = NA),
      plot.margin      = margin(12, 14, 10, 12)
    )
  if (grid == "y") th <- th + theme(panel.grid.major.x = element_blank())
  if (grid == "x") th <- th + theme(panel.grid.major.y = element_blank())
  if (grid == "none") th <- th + theme(panel.grid.major = element_blank())
  th
}

PARTIAL_YEAR <- 2026L
partial_year_excluded <- paste0(
  PARTIAL_YEAR, " is excluded: the search ran mid-year, so its count is incomplete and ",
  "would read as a fall in the literature rather than a truncated series."
)
partial_year_hollow <- paste0(
  "The hollow final point is ", PARTIAL_YEAR, ", an incomplete year; it is plotted ",
  "because a proportion is not distorted by a partial count, but it carries fewer studies."
)
denom_note <- list(
  studies   = "Denominator: 44,941 included studies with an extractable abstract.",
  pairs     = paste0("Denominator: study-country pairs, not studies — 2,714 studies ",
                     "name more than one country or a supranational region, so ",
                     "columns sum to more than the study total."),
  outcomes  = paste0("Denominator: 104,217 outcome mentions across 37,678 studies ",
                     "(mean 2.77 each), assigned to families by ordered pattern ",
                     "matching; 23.3% remain specialty-specific and unclassified.")
)
fmt_k <- function(x) label_number(scale_cut = cut_short_scale())(x)
