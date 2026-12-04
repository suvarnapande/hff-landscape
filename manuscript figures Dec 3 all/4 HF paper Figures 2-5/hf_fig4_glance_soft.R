# hf_fig4_glance_soft.R — HF paper Figure 4 ("Health financing research at a glance") in the hee-landscape
# soft palette, with the reviewer's revision (4 December 2026): the map scale shades to WHITE at its left
# end, so white means no publication and the palest blues mean very few. The scale is log(1 + publications),
# so 0 sits at the white end and 1, 10, 100, ... follow on a log scale.
#
# Data and definitions are those of hf_manuscript_figures_dec1_clean_20261203_v2.R (same country matching
# with countrycode and the same custom matches, same open-access base), so the five numbers are unchanged:
# 50,101 / 50% / 196 / 39% / 56%. Only the drawing differs. It runs here (hff-landscape) rather than in the
# hsf repo: it reads the local copy of the dataset and theme_hee_soft.R from "manuscript figures Dec 3".
#
# From this folder:  Rscript hf_fig4_glance_soft.R
# Writes soft_palette/fig4_glance_soft.png and .pdf (refuses to overwrite); no other file. No API calls.
.libPaths(c("../manuscript figures Dec 3/_rlib", .libPaths()))
source("../manuscript figures Dec 3/theme_hee_soft.R")
suppressPackageStartupMessages({
  library(dplyr); library(readr); library(stringr); library(countrycode)
  library(sf); library(rnaturalearth); library(patchwork)
})

OUT <- "soft_palette"
NAME <- "fig4_glance_soft"
if (file.exists(file.path(OUT, paste0(NAME, ".png")))) stop("refusing to overwrite ", NAME)
dir.create(OUT, showWarnings = FALSE)
nf <- function(x) format(round(x), big.mark = ",", scientific = FALSE, trim = TRUE)
pc <- function(x) paste0(round(100 * x), "%")
check <- function(x, expected, what) if (!isTRUE(all.equal(x, expected))) stop(what, ": got ", x, ", expected ", expected)

# ---- data: as hf_manuscript_figures_dec1_clean_20261203_v2.R --------------------------------------------
d <- read_csv("../docs/dex_hff/3DecCleandatasetHFF/HFF_dec1_clean.csv", col_types = cols(.default = "c"),
              na = character(), show_col_types = FALSE) |>
  mutate(year_num = as.integer(year), oa = case_when(is_oa == "TRUE" ~ TRUE, is_oa == "FALSE" ~ FALSE, TRUE ~ NA))
N <- nrow(d); check(N, 50101L, "HFF Dec 1 clean rows")
HFF_GEO_MATCH <- c(Kosovo = "XKX", England = "GBR", Scotland = "GBR", Wales = "GBR", `Northern Ireland` = "GBR", `Great Britain` = "GBR")
HFF_NOT_COUNTRY <- c("", "Multiple", "Global", "None", "nan", "NA", "Could not find", "Not reported", "Unclear")
v <- strsplit(d$geo_final, ",", fixed = TRUE)
pairs <- tibble(record_id = rep(d$record_id, lengths(v)), tok = trimws(unlist(v))) |> filter(!tok %in% HFF_NOT_COUNTRY)
toks <- distinct(pairs, tok) |>
  mutate(iso3 = suppressWarnings(countrycode(tok, "country.name", "iso3c", warn = FALSE, custom_match = HFF_GEO_MATCH)))
pairs <- pairs |> inner_join(filter(toks, !is.na(iso3)), by = "tok") |> distinct(record_id, iso3)
named <- n_distinct(pairs$record_id)
x <- list(since2020 = mean(d$year_num >= 2020), countries = n_distinct(pairs$iso3),
          n_usa = n_distinct(pairs$record_id[pairs$iso3 == "USA"]), named = named,
          oa = mean(d$oa, na.rm = TRUE), n_oa_known = sum(!is.na(d$oa)),
          year_min = min(d$year_num), year_max = max(d$year_num))
cat("glance tiles:", nf(N), pc(x$since2020), x$countries, pc(x$n_usa / named), pc(x$oa), "\n")
per_country <- count(pairs, iso3, name = "pubs")

# ---- map ------------------------------------------------------------------------------------------------
# Natural Earth codes that differ from ISO3, and breakaway areas drawn with the country they belong to
ne_to_iso <- c(SDS = "SSD", PSX = "PSE", KOS = "XKX", SOL = "SOM", CYN = "CYP")
world <- ne_countries(scale = 50, returnclass = "sf")
world <- world[world$adm0_a3 != "ATA", ]
world$iso3 <- ifelse(world$adm0_a3 %in% names(ne_to_iso), ne_to_iso[world$adm0_a3], world$adm0_a3)
world <- merge(world, per_country, by = "iso3", all.x = TRUE)
world$pubs[is.na(world$pubs)] <- 0                     # not named by any publication: the white end
world <- st_transform(world, "+proj=robin")
no_poly <- setdiff(per_country$iso3, world$iso3)
cat("places with no polygon of their own:", paste(no_poly, collapse = ", "), "\n")

breaks <- c(0, 1, 10, 100, 1000, 10000)
p_map <- ggplot(world) +
  geom_sf(aes(fill = pubs), colour = "#c9cdd4", linewidth = 0.1) +
  scale_fill_gradientn(colours = c("#FFFFFF", hee_seq[2:13]), trans = "log1p", limits = c(0, max(per_country$pubs)),
                       breaks = breaks, labels = label_comma(),
                       name = "Publications naming the country (log scale; white = none)",
                       guide = guide_colourbar(barwidth = unit(230, "pt"), barheight = unit(8, "pt"),
                                               title.position = "top", frame.colour = "#c9cdd4", frame.linewidth = 0.2)) +
  coord_sf(expand = FALSE, datum = NA) +
  theme_hee(grid = "none") +
  theme(axis.text = element_blank(), axis.title = element_blank(), legend.location = "plot",
        legend.title = element_text(size = rel(1.0), colour = hee_ink$secondary, margin = margin(b = 3)),
        legend.text = element_text(size = rel(0.95)), plot.margin = margin(6, 0, 0, 0))

# ---- headline numbers (as hf_figures.R stat_tiles, soft ink) -------------------------------------------
tiles <- tibble(pos = 1:5,
                value = c(nf(N), pc(x$since2020), x$countries, pc(x$n_usa / named), pc(x$oa)),
                label = c(paste0("publications, ", x$year_min, "-", x$year_max), "published from 2020",
                          "countries or territories\nstudied", "of publications naming a\ncountry study the United States",
                          "open access"))
p_tiles <- ggplot(tiles) +
  geom_text(aes(pos, 1, label = value), hjust = 0, vjust = 0, fontface = "bold", size = 9, colour = hee_ink$primary) +
  geom_text(aes(pos, 0.8, label = label), hjust = 0, vjust = 1, size = 9 * 0.33, colour = hee_ink$secondary, lineheight = 1.1) +
  scale_x_continuous(limits = c(1, 5.95), expand = c(0, 0)) +
  scale_y_continuous(limits = c(0.25, 1.6), expand = c(0, 0)) + theme_void() + theme(plot.margin = margin(4, 8, 4, 8))

cap <- str_wrap(paste0(
  "Publications ", x$year_min, "-", x$year_max, " (", x$year_max, " incomplete). Map: publications naming each country; a ",
  "publication naming several countries counts in each. The scale runs from white (no publication) through pale blue (very ",
  "few) to dark blue. French Guiana, Réunion and Mayotte are drawn as part of France. United States: ", nf(x$n_usa), " of the ",
  nf(named), " publications naming at least one country. Open access: share of the ", nf(x$n_oa_known),
  " publications with a known status (OpenAlex). HFF dataset of 1 December 2026 (HFF_dec1_clean.csv), ", nf(N),
  " publications."), 175)

fig <- p_tiles / p_map + plot_layout(heights = c(1, 4.2)) +
  plot_annotation(title = "Health financing research at a glance", caption = cap,
                  theme = theme(plot.title = element_text(face = "bold", size = 15, colour = hee_ink$primary),
                                plot.caption = element_text(size = 8.4, colour = hee_ink$secondary, hjust = 0,
                                                            margin = margin(t = 10), lineheight = 1.25),
                                plot.background = element_rect(fill = hee_ink$surface, colour = NA),
                                plot.margin = margin(14, 14, 10, 14)))

ggsave(file.path(OUT, paste0(NAME, ".png")), fig, width = 10, height = 7.4, dpi = 300, device = ragg::agg_png, bg = hee_ink$surface)
ggsave(file.path(OUT, paste0(NAME, ".pdf")), fig, width = 10, height = 7.4, device = cairo_pdf, bg = hee_ink$surface)
cat("wrote", NAME, "\n")
