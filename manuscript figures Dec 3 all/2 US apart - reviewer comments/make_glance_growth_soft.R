# make_glance_growth_soft.R - "evidence at a glance" as two panels, soft palette (7 December 2026).
#   A  studies per 10 million people (map, as fig_glance_1_evidence_at_a_glance_v2)
#   B  growth over time by income group of the country studied, stacked, United States apart (reviewer comment)
# Map data and headline numbers: ../1 main figures - Oct 19 set redrawn/{map_per10m,kpis}.csv (prep_data_dec3.py).
# Time series: growth_by_income.csv (prep_growth_by_income.py). Run from this folder:
#   Rscript make_glance_growth_soft.R
# Writes soft_palette/fig_glance_1_map_and_growth.png/.pdf.

for (p in c("_rlib", "../1 main figures - Oct 19 set redrawn/_rlib"))
  if (dir.exists(p)) .libPaths(c(normalizePath(p), .libPaths()))
source("theme_hee_soft.R")
theme_set(theme_hee())
suppressPackageStartupMessages({ library(sf); library(rnaturalearth); library(patchwork) })

MAIN <- "../1 main figures - Oct 19 set redrawn"
OUT <- "soft_palette"
dir.create(OUT, showWarnings = FALSE)
num <- function(x) format(round(x), big.mark = ",", trim = TRUE)
pct <- function(x) paste0(round(x), "%")
kp <- read.csv(file.path(MAIN, "kpis.csv"), colClasses = "character")
K <- setNames(kp$value, kp$key)
Kn <- function(k) as.numeric(K[[k]])
YEARS <- paste0(K[["year0"]], "-", K[["year1"]])
LAST <- Kn("year1") - 1  # final year is incomplete
panel_title <- theme(plot.title = element_text(face = "bold", size = rel(1.0), colour = hee_ink$primary,
                                               margin = margin(b = 4)))

# ---- headline numbers -------------------------------------------------------------------
kpi_strip <- function(vals, labs) {
  d <- data.frame(x = (seq_along(vals) - 1) / length(vals), v = vals, l = labs)
  ggplot(d) +
    geom_text(aes(x, 1, label = v), hjust = 0, vjust = 1, fontface = "bold", size = 6.2, colour = hee_ink$primary) +
    geom_text(aes(x, 0.5, label = l), hjust = 0, vjust = 1, size = 2.5, colour = hee_ink$secondary, lineheight = 1.05) +
    scale_x_continuous(limits = c(0, 1), expand = c(0, 0)) +
    scale_y_continuous(limits = c(-0.1, 1.02), expand = c(0, 0)) +
    theme_void() + theme(plot.margin = margin(6, 0, 0, 0))
}
k1 <- kpi_strip(
  c(num(Kn("n_studies")), pct(Kn("empirical_pct")), num(Kn("n_countries_named")), pct(Kn("oa_pct")), pct(Kn("funder_pct"))),
  c(paste0("studies, ", YEARS), "empirical analyses", "countries or territories\nwith at least one study",
    "open access", "report a funder"))

# ---- A: map -----------------------------------------------------------------------------
ne_to_iso <- c(SDS = "SSD", PSX = "PSE", KOS = "XKX", SOL = "SOM", CYN = "CYP")
wb <- ne_countries(scale = 50, returnclass = "sf")
wb <- wb[wb$adm0_a3 != "ATA", ]
wb$iso3 <- ifelse(wb$adm0_a3 %in% names(ne_to_iso), ne_to_iso[wb$adm0_a3], wb$adm0_a3)
rates <- read.csv(file.path(MAIN, "map_per10m.csv"))
world <- st_transform(merge(wb, rates[, c("iso3", "per10m")], by = "iso3", all.x = TRUE), "+proj=robin")
world$per10m[world$iso3 %in% rates$iso3 & !is.na(world$per10m) & world$per10m <= 0] <- 1
breaks_g <- c(1, 3, 10, 30, 100, 300, 1000)
pos3 <- log10(3) / log10(1000)
pA <- ggplot(world) +
  geom_sf(aes(fill = per10m), colour = "#c9cdd4", linewidth = 0.1) +
  scale_fill_gradientn(colours = c("#FFFFFF", hee_ord),
                       values = c(0, pos3 + (1 - pos3) * seq(0, 1, length.out = length(hee_ord))),
                       trans = "log10", limits = range(breaks_g), breaks = breaks_g, labels = label_comma(),
                       oob = squish, na.value = hee_ink$grid, name = "Studies per 10 million people (log scale)",
                       guide = guide_colourbar(barwidth = unit(150, "pt"), barheight = unit(5, "pt"),
                                               title.position = "top", frame.colour = "#c9cdd4",
                                               frame.linewidth = 0.2)) +
  coord_sf(expand = FALSE, datum = NA) +
  labs(title = "A  Where health financing studies are set, per 10 million people") +
  theme_hee(grid = "none") + panel_title +
  theme(axis.text = element_blank(), axis.title = element_blank(), legend.location = "plot",
        legend.position = "top", legend.justification = "left",
        legend.title = element_text(size = rel(0.8), colour = hee_ink$secondary, margin = margin(b = 2)),
        plot.margin = margin(4, 0, 0, 0))

# ---- B: stacked time series by income group ---------------------------------------------
INC5 <- c("United States", "Other high income", "Upper middle income", "Lower middle income", "Low income")
pal <- setNames(c(hee_seq[12], hee_income[["High income"]], hee_income[["Upper middle income"]],
                  hee_income[["Lower middle income"]], hee_income[["Low income"]]), INC5)
g <- read.csv("growth_by_income.csv")
g <- g[g$group %in% INC5 & g$year <= LAST, ]
g$group <- factor(g$group, levels = INC5)  # first level on top, Low income at the baseline
tot <- aggregate(n ~ year, g, sum)
y0 <- min(g$year)
lm_share <- function(y) { d <- g[g$year == y, ]; 100 * sum(d$n[d$group %in% INC5[3:5]]) / sum(d$n) }
ends <- g[g$year == LAST, ]
ends <- ends[match(rev(INC5), ends$group), ]
ends$mid <- cumsum(ends$n) - ends$n / 2
pB <- ggplot(g, aes(year, n, fill = group)) +
  geom_area(colour = hee_ink$surface, linewidth = 0.25) +
  geom_text(data = ends, aes(x = LAST + 0.3, y = mid, label = paste0(group, " ", pct(100 * n / sum(ends$n)))),
            inherit.aes = FALSE, hjust = 0, size = 2.3, colour = hee_ink$secondary) +
  annotate("text", x = y0 + 0.2, y = max(tot$n) * 0.97, hjust = 0, vjust = 1, size = 2.4, colour = hee_ink$primary,
           label = paste0(num(tot$n[tot$year == y0]), " in ", y0, " to ", num(tot$n[tot$year == LAST]), " in ", LAST,
                          " (x", format(round(tot$n[tot$year == LAST] / tot$n[tot$year == y0], 1), nsmall = 1), ")\n",
                          "Low- and middle-income share: ", pct(lm_share(y0)), " to ", pct(lm_share(LAST)))) +
  scale_fill_manual(values = pal, guide = "none") +
  scale_x_continuous(breaks = seq(y0, LAST, 5), limits = c(y0, LAST + 4.2), expand = c(0, 0)) +
  scale_y_continuous(labels = label_comma(), expand = expansion(mult = c(0, 0.04))) +
  coord_cartesian(clip = "off") +
  labs(title = "B  Growth over time, by income group of the country studied", x = NULL,
       y = "Study-country pairs per year") +
  theme_hee(grid = "y") + panel_title +
  theme(plot.margin = margin(8, 4, 0, 0))

fig <- k1 / pA / pB +
  plot_layout(heights = c(0.7, 3.3, 2.3)) +
  plot_annotation(
    title = "The evidence at a glance",
    caption = paste0(
      "Studies published ", YEARS, ". A: studies naming each country per 10 million people (World Bank population), log ",
      "scale; grey: not on the country list or no population data. B: study-country pairs per publication year, ",
      "stacked by the World Bank income group of the country studied in that year, with the United States apart; ",
      K[["year1"]], " is left out as incomplete; labels: share of ", LAST, " pairs. In both panels a study naming ",
      "several countries counts in each (", num(Kn("n_pairs")), " pairs). Empirical analyses: studies other than ",
      "reviews. Open access: share of the ", num(Kn("n_doi_known_oa")), " studies with a DOI and a known status ",
      "(OpenAlex). Funder: studies reporting at least one funder (", num(Kn("n_funded")), "). HFF dataset of 1 December 2026."),
    theme = theme_hee())
for (ext in c("png", "pdf")) {
  f <- file.path(OUT, paste0("fig_glance_1_map_and_growth.", ext))
  if (ext == "png") ggsave(f, fig, width = 7.2, height = 8.6, dpi = 300, device = ragg::agg_png, bg = hee_ink$surface)
  else ggsave(f, fig, width = 7.2, height = 8.6, device = cairo_pdf, bg = hee_ink$surface)
}
print(tot); cat("LMIC share", y0, lm_share(y0), LAST, lm_share(LAST), "\n")
