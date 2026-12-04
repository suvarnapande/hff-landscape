# make_glance_counts_soft.R — "Health financing research at a glance": headline numbers and a map of
# publication counts by country, in the hee-landscape soft palette (theme_hee_soft.R). A redraw of a
# colleague's figure on the HFF dataset of 1 December 2026 (4 December 2026). Definitions are the
# colleague's, not fig_glance_1's: see prep_glance_counts_dec3.py.
#
# Run prep_glance_counts_dec3.py first (from the repository root). Then, from this folder:
#   Rscript make_glance_counts_soft.R
# Writes soft_palette/fig_glance_counts_research_at_a_glance.png and .pdf; no other file.

.libPaths(c("_rlib", .libPaths()))
source("theme_hee_soft.R")
theme_set(theme_hee())
suppressPackageStartupMessages({ library(sf); library(rnaturalearth); library(patchwork) })

W_IN <- 7.2
OUT <- "soft_palette"
NAME <- "fig_glance_counts_research_at_a_glance"
num <- function(x) format(round(x), big.mark = ",", trim = TRUE)
pct <- function(x) paste0(round(x), "%")

kp <- read.csv("glance_counts_kpis.csv", colClasses = "character")
K <- setNames(as.numeric(kp$value), kp$key)
cnt <- read.csv("glance_counts_by_country.csv")
YEARS <- paste0(K[["year0"]], "-", K[["year1"]])

# headline numbers (text only, as in fig_glance_1)
d <- data.frame(
  x = (0:4) / 5,
  v = c(num(K[["n"]]), pct(K[["pct_from_2020"]]), num(K[["n_places"]]), pct(K[["pct_usa"]]), pct(K[["pct_oa"]])),
  l = c(paste0("publications, ", YEARS), "published from 2020", "countries or territories\nstudied",
        "of publications naming a\ncountry study the United States", "open access"))
k1 <- ggplot(d) +
  geom_text(aes(x, 1, label = v), hjust = 0, vjust = 1, fontface = "bold", size = 6.2, colour = hee_ink$primary) +
  geom_text(aes(x, 0.5, label = l), hjust = 0, vjust = 1, size = 2.5, colour = hee_ink$secondary, lineheight = 1.05) +
  scale_x_continuous(limits = c(0, 1), expand = c(0, 0)) +
  scale_y_continuous(limits = c(-0.1, 1.02), expand = c(0, 0)) +
  theme_void() + theme(plot.margin = margin(6, 0, 0, 0))

# map: Natural Earth polygons; codes that differ from ISO3, and breakaway areas drawn with the
# country they are counted under (as in make_figures_dec3_soft.R)
ne_to_iso <- c(SDS = "SSD", PSX = "PSE", KOS = "XKX", SOL = "SOM", CYN = "CYP")
world <- ne_countries(scale = 50, returnclass = "sf")
world <- world[world$adm0_a3 != "ATA", ]
world$iso3 <- ifelse(world$adm0_a3 %in% names(ne_to_iso), ne_to_iso[world$adm0_a3], world$adm0_a3)
world <- st_transform(merge(world, cnt[, c("iso3", "publications")], by = "iso3", all.x = TRUE), "+proj=robin")
miss <- setdiff(cnt$iso3, world$iso3)
cat("places with no polygon of their own:", paste(miss, collapse = ", "), "\n")

breaks <- c(1, 10, 100, 1000, 10000)
p_map <- ggplot(world) +
  geom_sf(aes(fill = publications), colour = "#c9cdd4", linewidth = 0.1) +
  scale_fill_gradientn(colours = hee_ord, trans = "log10", limits = c(1, K[["max_count"]]), breaks = breaks,
                       labels = label_comma(), na.value = "#FFFFFF",
                       name = "Publications naming the country (log scale)",
                       guide = guide_colourbar(barwidth = unit(170, "pt"), barheight = unit(6, "pt"),
                                               title.position = "top")) +
  coord_sf(expand = FALSE, datum = NA) +
  theme_hee(grid = "none") +
  theme(axis.text = element_blank(), axis.title = element_blank(), legend.location = "plot",
        legend.title = element_text(size = rel(0.85), colour = hee_ink$secondary, margin = margin(b = 2)),
        plot.margin = margin(8, 0, 0, 0))

fig <- k1 / wrap_elements(full = p_map) +
  plot_layout(heights = c(0.8, 4.0)) +
  plot_annotation(
    title = "Health financing research at a glance",
    caption = paste0(
      "Publications ", YEARS, " (", K[["year1"]], " incomplete). Map: publications naming each country; a publication ",
      "naming several countries counts in each. White: no publication. Countries or territories: ", num(K[["n_places"]]),
      " places named by at least one publication (regions such as 'Europe' or 'Global' not counted); French Guiana, ",
      "Réunion and Mayotte are drawn as part of France. United States: ", num(K[["n_usa"]]), " of the ",
      num(K[["n_naming_country"]]), " publications naming at least one country. Open access: share of the ",
      num(K[["n_oa_known"]]), " publications with a known status (OpenAlex). HFF dataset of 1 December 2026 ",
      "(HFF_dec1_clean.csv), ", num(K[["n"]]), " publications."),
    theme = theme_hee())

dir.create(OUT, showWarnings = FALSE)
ggsave(file.path(OUT, paste0(NAME, ".png")), fig, width = W_IN, height = 5.7, dpi = 300, device = ragg::agg_png,
       bg = hee_ink$surface)
ggsave(file.path(OUT, paste0(NAME, ".pdf")), fig, width = W_IN, height = 5.7, device = cairo_pdf, bg = hee_ink$surface)
cat("saved", NAME, "\n")
