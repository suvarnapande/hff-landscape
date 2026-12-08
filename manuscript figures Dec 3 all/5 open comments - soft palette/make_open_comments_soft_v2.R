# make_open_comments_soft_v2.R - v2 (7 December 2026) of make_open_comments_soft.R: OC4's panel names wrapped so
# 'Sub-national governments' and 'Pharmaceutical companies' are not cut off. Writes only fig_oc4_funders_by_setting_v2
# (.png/.pdf); refuses to overwrite. Figures OC1-OC3 are unchanged: use the v1 files. Header of v1:
# make_open_comments_soft.R - figures answering open comments in HF_comment_response_map_20261207_v2.xlsx
# (7 December 2026), hee-landscape soft palette. Run prep_open_comments.py first, then from this folder:
#   Rscript make_open_comments_soft.R
#   fig_oc1_growth_levels_by_setting   JK-M254, SL-M41, TEAM-774e2cf0, VIS-016-A, TD-M219, TD-M227
#   fig_oc2_local_authorship_trend     VIS-038-B
#   fig_oc3_functions_trend            JK-M287
#   fig_oc4_funders_by_setting         JK-M210, JK-M221, JK-M42, TD-M236/TD-M271 (context)

for (p in c("_rlib", "../1 main figures - Oct 19 set redrawn/_rlib"))
  if (dir.exists(p)) .libPaths(c(normalizePath(p), .libPaths()))
source("theme_hee_soft.R")
theme_set(theme_hee())
suppressPackageStartupMessages(library(patchwork))

W_IN <- 7.2
save_fig <- function(p, name, h) {
  if (name != "fig_oc4_funders_by_setting") return(invisible(NULL))   # v2: only OC4 changed
  name <- paste0(name, "_v2")
  if (file.exists(paste0(name, ".png"))) stop("refusing to overwrite ", name)
  ggsave(paste0(name, ".png"), p, width = W_IN, height = h, dpi = 300, device = ragg::agg_png, bg = hee_ink$surface)
  ggsave(paste0(name, ".pdf"), p, width = W_IN, height = h, device = cairo_pdf, bg = hee_ink$surface)
  cat("saved", name, "\n")
}
num <- function(x) format(round(x), big.mark = ",", trim = TRUE)
pct <- function(x) paste0(round(x), "%")
DATASET <- "HFF dataset of 1 December 2026"
panel_title <- theme(plot.title = element_text(face = "bold", size = rel(1.0), colour = hee_ink$primary,
                                               margin = margin(b = 4)))
SET4 <- c("Low and lower-middle income", "Upper middle income", "Other high income", "United States")
pal4 <- setNames(c(hee_income[["Low income"]], hee_income[["Upper middle income"]], hee_income[["High income"]],
                   hee_seq[12]), SET4)
SET_NOTE <- paste0("Single-country studies, by the World Bank income group of the country studied in the publication ",
                   "year; low and lower-middle income are grouped, and the United States is shown apart from the other ",
                   "high-income countries.")
end_labels <- function(d, x, yv, lab) {  # spread right-hand labels so they do not overlap
  d <- d[order(d[[yv]]), ]
  gap <- diff(range(d[[yv]])) * 0.07 + 1e-9
  y <- d[[yv]]
  for (i in seq_along(y)[-1]) y[i] <- max(y[i], y[i - 1] + gap)
  d$ylab <- y; d$x <- x; d$lab <- lab(d); d
}

# =========================================================================================
# OC1: growth in levels by setting, and indexed growth (L&MICs vs all)
# =========================================================================================
g <- read.csv("growth_by_setting.csv")
LAST <- max(g$year) - 1
g <- g[g$year <= LAST, ]
y0 <- min(g$year)
g$setting <- factor(g$setting, levels = rev(SET4))
tot <- aggregate(n ~ year, g, sum)
ends <- g[g$year == LAST, ]; ends <- ends[order(-as.integer(ends$setting)), ]; ends$mid <- cumsum(ends$n) - ends$n / 2
pa <- ggplot(g, aes(year, n, fill = setting)) +
  geom_area(colour = hee_ink$surface, linewidth = 0.25) +
  geom_text(data = ends, aes(LAST + 0.3, mid, label = paste0(setting, "\n", num(n), " (", pct(100 * n / sum(ends$n)), ")")),
            inherit.aes = FALSE, hjust = 0, size = 2.1, lineheight = 0.9, colour = hee_ink$secondary) +
  scale_fill_manual(values = pal4, guide = "none") +
  scale_x_continuous(breaks = seq(y0, LAST, 5), limits = c(y0, LAST + 5.2), expand = c(0, 0)) +
  scale_y_continuous(labels = label_comma(), expand = expansion(mult = c(0, 0.04))) +
  coord_cartesian(clip = "off") +
  labs(title = "A  Studies per year (levels)", x = NULL, y = "Single-country studies per year") +
  theme_hee(grid = "y") + panel_title
idx <- do.call(rbind, lapply(split(g, g$setting), function(d) {
  d <- d[order(d$year), ]; d$index <- 100 * d$n / d$n[1]; d }))
lm <- aggregate(n ~ year, g[g$setting %in% SET4[1:2], ], sum)
lm$index <- 100 * lm$n / lm$n[1]
allt <- unique(g[, c("year", "n_all_studies")]); allt$index <- 100 * allt$n_all_studies / allt$n_all_studies[1]
idx_all <- rbind(data.frame(year = idx$year, index = idx$index, series = as.character(idx$setting)),
                 data.frame(year = lm$year, index = lm$index, series = "All low- and middle-income"),
                 data.frame(year = allt$year, index = allt$index, series = "All studies"))
pal_idx <- c(pal4, "All low- and middle-income" = hee_cat[["orange"]], "All studies" = hee_ink$primary)
lt_idx <- c(setNames(rep("solid", 4), SET4), "All low- and middle-income" = "solid", "All studies" = "22")
lw_idx <- c(setNames(rep(0.45, 4), SET4), "All low- and middle-income" = 0.9, "All studies" = 0.9)
le <- end_labels(idx_all[idx_all$year == LAST, ], LAST + 0.3, "index",
                 function(d) paste0(d$series, "  x", format(round(d$index / 100, 1), nsmall = 1)))
pb <- ggplot(idx_all, aes(year, index, colour = series, linetype = series, linewidth = series)) +
  geom_hline(yintercept = 100, colour = hee_ink$grid, linewidth = 0.3) +
  geom_line() +
  geom_text(data = le, aes(x, ylab, label = lab, colour = series), inherit.aes = FALSE, hjust = 0, size = 2.1) +
  scale_colour_manual(values = pal_idx, guide = "none") +
  scale_linetype_manual(values = lt_idx, guide = "none") +
  scale_linewidth_manual(values = lw_idx, guide = "none") +
  scale_x_continuous(breaks = seq(y0, LAST, 5), limits = c(y0, LAST + 9), expand = c(0, 0)) +
  coord_cartesian(clip = "off") +
  labs(title = paste0("B  Growth since ", y0, " (index, ", y0, " = 100)"), x = NULL, y = paste0("Index (", y0, " = 100)")) +
  theme_hee(grid = "y") + panel_title
lmic_share <- function(y) 100 * sum(g$n[g$year == y & g$setting %in% SET4[1:2]]) / sum(g$n[g$year == y])
oc1 <- (pa | pb) + plot_annotation(
  title = "Health financing research on low- and middle-income countries grew faster than the total",
  subtitle = paste0("Low- and middle-income share of single-country studies: ", pct(lmic_share(y0)), " in ", y0, ", ",
                    pct(lmic_share(LAST)), " in ", LAST),
  caption = paste0(SET_NOTE, " A: studies per publication year, stacked; labels: ", LAST, " count and share. B: each ",
                   "series' studies per year relative to ", y0, "; 'All studies' includes multi-country studies and ",
                   "studies naming no country. ", max(g$year) + 1, " is left out as incomplete. ", DATASET, "."),
  theme = theme_hee())
save_fig(oc1, "fig_oc1_growth_levels_by_setting", 4.2)

# =========================================================================================
# OC2: local authorship over time, by setting
# =========================================================================================
la <- read.csv("local_author_by_year.csv")
la <- la[la$year <= LAST, ]
LOC <- c("Authors based only in the country studied" = "Only local authors",
         "Authors based in and outside the country" = "Local and outside authors",
         "No author based in the country" = "No local author")
la$loc <- factor(LOC[la$location], rev(LOC))
la$setting <- factor(la$setting, SET4)
lat <- aggregate(n ~ year + setting, la, sum)
la$share <- 100 * la$n / lat$n[match(paste(la$year, la$setting), paste(lat$year, lat$setting))]
nset <- aggregate(n ~ setting, la, sum)
levels(la$setting) <- paste0(c("Low and lower-middle", "Upper middle", "Other high income", "United States"),
                             "\n(n = ", num(nset$n[match(SET4, nset$setting)]), ")")
oc2 <- ggplot(la, aes(year, share, fill = loc)) +
  geom_area(colour = hee_ink$surface, linewidth = 0.2) +
  facet_wrap(~setting, nrow = 1) +
  scale_fill_manual(values = c("Only local authors" = hee_cat[["blue"]], "Local and outside authors" = hee_neutral,
                               "No local author" = hee_cat[["orange"]]), breaks = unname(LOC), name = NULL) +
  scale_x_continuous(breaks = c(2012, 2018, 2024), expand = c(0, 0)) +
  scale_y_continuous(labels = function(x) paste0(x, "%"), expand = c(0, 0)) +
  labs(title = "Where authors are based, over time, by setting of the country studied",
       x = NULL, y = "Share of single-country studies",
       caption = paste0(SET_NOTE, " Studies with at least one author affiliation country (OpenAlex); local = based in ",
                        "the country studied. ", max(g$year) + 1, " is left out as incomplete. Author locations do not ",
                        "show who led the research. ", DATASET, ".")) +
  theme_hee(grid = "y") +
  theme(legend.location = "plot", legend.position = "top", legend.justification = "left",
        strip.text = element_text(face = "bold", size = rel(0.78)), panel.spacing = unit(10, "pt"),
        axis.text.x = element_text(size = rel(0.8)))
save_fig(oc2, "fig_oc2_local_authorship_trend", 3.6)

# =========================================================================================
# OC3: financing functions over time, levels and share
# =========================================================================================
fy <- read.csv("functions_by_year.csv")
fy <- fy[fy$year <= LAST, ]
FN_SHORT <- c("Revenue Raising" = "Revenue raising",
              "Recurrent financing for the procurement and distribution of supply chain inputs" = "Supply-chain financing",
              "Capital investment: other health system inputs" = "Capital investment: other inputs")
fy$fn <- ifelse(fy$function. %in% names(FN_SHORT), FN_SHORT[fy$function.], fy$function.)
fy$share <- 100 * fy$n / fy$n_all_studies
ord <- aggregate(n ~ fn, fy, sum); fy$fn <- factor(fy$fn, ord$fn[order(-ord$n)])
chg <- do.call(rbind, lapply(split(fy, fy$fn), function(d) data.frame(
  fn = d$fn[1], lab = paste0(num(d$n[d$year == y0]), " to ", num(d$n[d$year == LAST]), " (x",
                             format(round(d$n[d$year == LAST] / max(1, d$n[d$year == y0]), 1), nsmall = 1), ")"))))
HL <- c("Capital investment: infrastructure", "Capital investment: other inputs", "Supply-chain financing")
fy$hl <- fy$fn %in% HL
oc3 <- ggplot(fy, aes(year, n)) +
  geom_area(aes(fill = hl), alpha = 0.9) +
  geom_text(data = chg, aes(x = y0 + 0.3, y = Inf, label = lab), inherit.aes = FALSE, hjust = 0, vjust = 1.4,
            size = 2.1, colour = hee_ink$secondary) +
  facet_wrap(~fn, ncol = 3, scales = "free_y") +
  scale_fill_manual(values = c(`TRUE` = hee_cat[["orange"]], `FALSE` = hee_cat[["blue"]]), guide = "none") +
  scale_x_continuous(breaks = c(y0, 2018, LAST), expand = c(0, 0)) +
  scale_y_continuous(labels = label_comma(), expand = expansion(mult = c(0, 0.3))) +
  labs(title = "Studies per year on each financing function (levels; each panel has its own scale)",
       x = NULL, y = "Studies per year",
       caption = paste0("All studies with a financing function (v55); a study can address several functions. Orange: ",
                        "capital investment and supply-chain financing, small in share but growing in number. Labels: ",
                        y0, " to ", LAST, " studies per year. ", max(g$year) + 1, " is left out as incomplete. ",
                        DATASET, ".")) +
  theme_hee(grid = "y") +
  theme(strip.text = element_text(face = "bold", size = rel(0.8), hjust = 0), panel.spacing = unit(8, "pt"),
        axis.text = element_text(size = rel(0.78)))
save_fig(oc3, "fig_oc3_functions_trend", 5.4)

# =========================================================================================
# OC4: funders by setting - reporting rate, and funder type among funded studies
# =========================================================================================
fs <- read.csv("funders_by_setting.csv")
fs$setting <- factor(fs$setting, rev(SET4))
rep <- unique(fs[, c("setting", "n_studies", "n_funded")]); rep$share <- 100 * rep$n_funded / rep$n_studies
p4a <- ggplot(rep, aes(share, setting, fill = setting)) +
  geom_col(width = 0.66) +
  geom_text(aes(label = paste0(pct(share), "  (", num(n_funded), " of ", num(n_studies), ")")), hjust = -0.05,
            size = 2.3, colour = hee_ink$secondary) +
  scale_fill_manual(values = pal4, guide = "none") +
  scale_x_continuous(labels = function(x) paste0(x, "%"), limits = c(0, 45), expand = c(0, 0)) +
  labs(title = "A  Studies reporting a funder", x = "Share of single-country studies", y = NULL) +
  theme_hee(grid = "none") + panel_title
fs$share <- 100 * fs$n_type / fs$n_funded
TYPES <- c("National governments", "Sub-national governments", "Multilateral & EU bodies", "Foundations & non-profits",
           "Universities, hospitals & institutes", "Pharmaceutical companies", "Other private companies", "Unclassified")
fs <- fs[fs$type %in% TYPES, ]
fs$type <- factor(fs$type, TYPES)
pal_t <- setNames(c(hee_seq[12], hee_seq[8], hee_cat[["blue"]], hee_income[["Upper middle income"]],
                    hee_income[["Lower middle income"]], hee_income[["Low income"]], hee_cat[["orange"]], hee_neutral), TYPES)
p4b <- ggplot(fs, aes(share, setting, fill = type)) +
  geom_col(width = 0.66, position = position_dodge2(reverse = TRUE, padding = 0.1)) +
  facet_wrap(~type, nrow = 2, labeller = as_labeller(function(x) stringr::str_wrap(x, 16))) +
  geom_text(aes(label = pct(share)), hjust = -0.1, size = 2.0, colour = hee_ink$secondary) +
  scale_fill_manual(values = pal_t, guide = "none") +
  scale_x_continuous(labels = function(x) paste0(x, "%"), limits = c(0, 85), breaks = c(0, 25, 50), expand = c(0, 0)) +
  labs(title = "B  Type of funder, among studies reporting one", x = "Share of studies reporting a funder", y = NULL) +
  theme_hee(grid = "x") + panel_title +
  theme(strip.text = element_text(face = "bold", size = rel(0.72), hjust = 0), axis.text.x = element_text(size = rel(0.75)),
        axis.text.y = element_text(size = rel(0.8)), panel.spacing.x = unit(8, "pt"))
oc4 <- (p4a / p4b) + plot_layout(heights = c(1, 2.6)) + plot_annotation(
  title = "Who funds health financing research, by setting of the country studied",
  caption = paste0(SET_NOTE, " Funder: research_funder metadata (OpenAlex/Crossref); a study can name funders of ",
                   "several types, so B's shares sum to more than 100%. Types follow the site's funder classification. ",
                   "Most studies name no funder in the metadata; whether full texts carry funding statements has not been ",
                   "checked. ", DATASET, "."),
  theme = theme_hee())
save_fig(oc4, "fig_oc4_funders_by_setting", 6.0)
