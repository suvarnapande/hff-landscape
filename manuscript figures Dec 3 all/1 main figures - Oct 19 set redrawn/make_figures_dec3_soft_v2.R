# make_figures_dec3_soft_v2.R — copy of make_figures_dec3_soft.R (4 December 2026). Only change: the
# "evidence at a glance" map scale now runs from 1 study per 10 million people (white, i.e. next to no
# evidence) to 1,000, so the left end of the scale shades to white; country borders are light grey so
# white countries stay visible. Writes fig_glance_1_evidence_at_a_glance_v2; run with
#   Rscript make_figures_dec3_soft_v2.R glance_1_evidence_at_a_glance_v2
# so the other figures in soft_palette/ are not rewritten.
#
# make_figures_dec3_soft.R — make_figures_dec3.R in the hee-landscape SOFT palette (theme_hee_soft.R).
# Versioned copy (3 December 2026): same data and layout; colours only. Writes to soft_palette/, so the
# figures of make_figures_dec3.R are kept. Changes besides the theme: labels printed on coloured fills are
# navy rather than white (the soft fills are lighter); "other / not classified" fills use the HEE neutral
# grey; backgrounds, tile borders and label boxes use the HEE paper colour.
#
# Run prep_data_dec3.py first (it writes every CSV read here). Then, from this folder:
#   Rscript make_figures_dec3_soft.R            all figures
#   Rscript make_figures_dec3_soft.R fig3 fig6  only figures whose file name contains these strings
#
# Coding (decided 3 December 2026): financing functions = v55 (func_list); the 155 benefit incidence
# analyses with no v55 function count in totals, maps and trends but not in function shares.
# Outcomes = objectives_v55 (11 health-system objectives, or "means only").
# Figure 8 (aid vs research) is not drawn: it needs the IHME F04 workbook, not on hand.

.libPaths(c("_rlib", .libPaths()))
source("theme_hee_soft.R")  # hee-landscape soft palette
theme_set(theme_hee())  # wrapped patchwork panels take the default theme: paper background, not white
suppressPackageStartupMessages({ library(sf); library(rnaturalearth); library(patchwork) })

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
YEARS <- paste0(K[["year0"]], "-", K[["year1"]])
FN_NOTE <- paste0(num(Kn("n_fn_tagged")), " studies with a financing function; the ", num(Kn("n_no_function")),
                  " benefit incidence analyses, which are not assigned one, are left out")
INCOME_NOTE <- "Income: World Bank income group of the country studied in the study's publication year."
REGION_NOTE <- paste0("WHO regions; Taiwan and Hong Kong (Western Pacific) and Kosovo (European), which WHO does ",
                      "not assign, take the WHO region of their UN M49 sub-region.")

FN_SHORT <- c("Revenue Raising" = "Revenue raising",
              "Recurrent financing for the procurement and distribution of supply chain inputs" = "Supply-chain financing",
              "Capital investment: other health system inputs" = "Capital investment: other inputs")
short_fn <- function(x) unname(ifelse(x %in% names(FN_SHORT), FN_SHORT[x], x))
REG_SHORT <- c("African Region" = "African", "Region of the Americas" = "Americas",
               "South-East Asia Region" = "South-East Asia", "European Region" = "European",
               "Eastern Mediterranean Region" = "Eastern Mediterranean", "Western Pacific Region" = "Western Pacific")
panel_title <- theme(plot.title = element_text(face = "bold", size = rel(1.0), colour = hee_ink$primary,
                                               margin = margin(b = 4)))

# Text-only strip of headline numbers (as in the Oct 19 glance figures).
kpi_strip <- function(vals, labs) {
  d <- data.frame(x = (seq_along(vals) - 1) / length(vals), v = vals, l = labs)
  ggplot(d) +
    geom_text(aes(x, 1, label = v), hjust = 0, vjust = 1, fontface = "bold", size = 6.2, colour = hee_ink$primary) +
    geom_text(aes(x, 0.5, label = l), hjust = 0, vjust = 1, size = 2.5, colour = hee_ink$secondary, lineheight = 1.05) +
    scale_x_continuous(limits = c(0, 1), expand = c(0, 0)) +
    scale_y_continuous(limits = c(-0.1, 1.02), expand = c(0, 0)) +
    theme_void() + theme(plot.margin = margin(6, 0, 0, 0))
}

# Natural Earth codes that differ from the site's ISO3, plus breakaway areas drawn with the
# country they are counted under.
ne_to_iso <- c(SDS = "SSD", PSX = "PSE", KOS = "XKX", SOL = "SOM", CYN = "CYP")
world_base <- ne_countries(scale = 50, returnclass = "sf")
world_base <- world_base[world_base$adm0_a3 != "ATA", ]
world_base$iso3 <- ifelse(world_base$adm0_a3 %in% names(ne_to_iso), ne_to_iso[world_base$adm0_a3], world_base$adm0_a3)
world_with <- function(df) st_transform(merge(world_base, df, by = "iso3", all.x = TRUE), "+proj=robin")

# =========================================================================================
# Figure 1: studies per 10 million people
# =========================================================================================
rates <- read.csv("map_per10m.csv")
world <- world_with(rates[, c("iso3", "per10m")])
breaks <- c(3, 10, 30, 100, 300, 1000)
map_fill <- function(barwidth = 150, name = waiver()) {
  scale_fill_gradientn(colours = hee_ord, trans = "log10", limits = range(breaks), breaks = breaks,
                       labels = label_comma(), oob = squish, na.value = hee_ink$grid, name = name,
                       guide = guide_colourbar(barwidth = unit(barwidth, "pt"), barheight = unit(6, "pt"),
                                               title.position = "top"))
}
p1 <- ggplot(world) +
  geom_sf(aes(fill = per10m), colour = "white", linewidth = 0.1) +
  map_fill() +
  coord_sf(expand = FALSE, datum = NA) +
  labs(title = "Health financing studies per 10 million people, by country studied",
       caption = paste0(
         "Each study counts once in each country it names (", num(Kn("n_pairs")), " study-country pairs across ",
         Kn("n_countries_named"), " countries and territories). Population: World Bank. Log scale, darker = more ",
         "studies per person; values below 3 or above 1,000 take the end colours. Grey: no study naming the country, ",
         "or no population data. ", DATASET, ".")) +
  theme_hee(grid = "none") +
  theme(axis.text = element_blank(), axis.title = element_blank())
save_fig(p1, "fig1_studies_per_10m_map", 4.3)

# =========================================================================================
# Figure 2: financing functions by income group
# =========================================================================================
f2 <- read.csv("fig2_functions_by_income.csv")
f2$fn <- factor(short_fn(f2$function.), levels = rev(short_fn(unique(f2$function.))))
f2$group <- factor(f2$group, levels = c("Low and middle income", "High income"),
                   labels = c("Low- and middle-income countries", "High-income countries"))
n2 <- tapply(f2$n, f2$group, `[`, 1)
p2 <- ggplot(f2, aes(share, fn, fill = group)) +
  geom_col(position = position_dodge(width = 0.78), width = 0.72) +
  geom_text(aes(label = pct(share)), position = position_dodge(width = 0.78), hjust = -0.2, size = 2.5,
            colour = hee_ink$secondary) +
  scale_fill_manual(values = c("High-income countries" = hee_cat[["blue"]],
                               "Low- and middle-income countries" = hee_cat[["orange"]]),
                    breaks = c("High-income countries", "Low- and middle-income countries")) +
  scale_x_continuous(labels = function(x) paste0(x, "%"), expand = expansion(mult = c(0, 0.08))) +
  labs(title = "Financing functions studied, by income group of the country studied",
       x = "Share of single-country studies", y = NULL,
       caption = paste0("Base: single-country studies with a World Bank income group and a financing function: ",
                        num(n2[["High-income countries"]]), " on high-income and ",
                        num(n2[["Low- and middle-income countries"]]), " on low- and middle-income countries. ",
                        INCOME_NOTE, " A study can address several functions. ", DATASET, ".")) +
  theme_hee(grid = "none") +
  theme(legend.location = "plot")
save_fig(p2, "fig2_functions_by_income", 4.2)

# =========================================================================================
# Figure 3: financing functions by WHO region (heatmap, as in the Oct 19 screenshot)
# =========================================================================================
f3 <- read.csv("fig3_functions_by_region.csv")
f3$fn <- factor(short_fn(f3$function.), levels = rev(short_fn(unique(f3$function.))))
reg3 <- unique(f3[, c("region", "n")])
reg3 <- reg3[order(REG_SHORT[reg3$region]), ]
reg3$lab <- paste0(sub("^(South-East|Eastern|Western) ", "\\1\n", REG_SHORT[reg3$region]), "\n(n = ", num(reg3$n), ")")
f3$col <- factor(reg3$lab[match(f3$region, reg3$region)], levels = reg3$lab)
max3 <- max(f3$share)
p3 <- ggplot(f3, aes(col, fn, fill = share)) +
  geom_tile(colour = hee_ink$surface, linewidth = 0.8) +
  geom_text(aes(label = pct(share), colour = share > 0.7 * max3), size = 2.6) +
  scale_fill_gradientn(colours = hee_seq, limits = c(0, max3), labels = function(x) paste0(x, "%"),
                       guide = guide_colourbar(barwidth = unit(6, "pt"), barheight = unit(60, "pt"))) +
  scale_colour_manual(values = c(`TRUE` = "white", `FALSE` = hee_ink$primary), guide = "none") +
  labs(title = "Financing functions studied, by WHO region of the country studied", x = NULL, y = NULL,
       caption = paste0("Share of each region's single-country studies with a financing function that address each ",
                        "function (n under each region). ", REGION_NOTE, " A study can address several functions, ",
                        "so columns sum to more than 100%. ", FN_NOTE, ". ", DATASET, ".")) +
  theme_hee(grid = "none") +
  theme(legend.position = "right", axis.text.x = element_text(lineheight = 1.1))
save_fig(p3, "fig3_functions_by_who_region", 4.4)

# =========================================================================================
# Figure 4: topics most characteristic of each financing function
# =========================================================================================
f4 <- read.csv("fig4_topics_by_function.csv")
fn4 <- unique(f4$function.)
f4$facet <- factor(wrap(short_fn(f4$function.), 24), levels = wrap(short_fn(fn4), 24))
f4$topic_w <- wrap(f4$topic, 30)
f4$key <- paste(f4$function., f4$rank)
f4$key <- factor(f4$key, levels = rev(f4$key[order(match(f4$function., fn4), f4$rank)]))
xmax4 <- max(f4$ratio) * 1.85  # room for the "15.4x (n = 1,234)" label right of the longest bar
p4 <- ggplot(f4, aes(ratio, key)) +
  geom_col(fill = hee_cat[["blue"]], width = 0.7) +
  geom_text(aes(label = paste0(sprintf("%.1f", ratio), "x (n = ", num(n), ")")), hjust = -0.08, size = 1.9,
            colour = hee_ink$secondary) +
  facet_wrap(~facet, ncol = 3, scales = "free_y") +
  scale_y_discrete(labels = setNames(f4$topic_w, f4$key)) +
  scale_x_continuous(limits = c(0, xmax4), breaks = seq(0, 20, 5), expand = c(0, 0)) +
  coord_cartesian(clip = "off") +
  labs(title = "Topics most characteristic of each financing function",
       x = "Times more common in the function's studies than in all studies", y = NULL,
       caption = paste0("Topics: ", Kn("n_topics"), " clusters of titles and abstracts, named in the dataset; the ",
                        num(Kn("n_topic_noise")), " studies not assigned to a topic are left out. For each function, the ",
                        Kn("topic_top_k"), " topics most over-represented relative to all studies with a topic and a ",
                        "function, among topics with at least ", Kn("topic_min_n"), " of the function's studies; functions with fewer ",
                        "such topics show only those more common than average (ratio above 1). ",
                        FN_NOTE, ". ", DATASET, ".")) +
  theme_hee(grid = "none", base_size = 8) +
  theme(axis.text.y = element_text(size = rel(0.78), lineheight = 0.9), panel.spacing.x = unit(14, "pt"),
        panel.spacing.y = unit(8, "pt"), strip.text = element_text(size = rel(0.9)), strip.clip = "off")
save_fig(p4, "fig4_topics_by_function", 7.6)

# =========================================================================================
# Figure 5: health-system objectives examined (objectives v55)
# =========================================================================================
f5 <- read.csv("fig5_objectives.csv")
base5 <- f5$base[1]
anyo <- f5[f5$objective == "Any health-system objective", ]
meanso <- f5[f5$objective == "Means only", ]
a5 <- data.frame(part = factor(c("Measures at least one health-system objective", "Means only (no objective measured)"),
                               levels = c("Means only (no objective measured)", "Measures at least one health-system objective")),
                 share = c(anyo$share, meanso$share), n = c(anyo$n, meanso$n))
p5a <- ggplot(a5, aes(share, "", fill = part)) +
  geom_col(width = 0.6) +
  geom_text(aes(label = paste0(pct(share), " (", num(n), ")")), position = position_stack(vjust = 0.5),
            size = 2.7, colour = hee_ink$primary, fontface = "bold") +
  scale_fill_manual(values = c("Measures at least one health-system objective" = hee_cat[["blue"]],
                               "Means only (no objective measured)" = hee_neutral),
                    breaks = rev(levels(a5$part))) +
  scale_x_continuous(expand = c(0, 0)) +
  labs(title = "A  Studies measuring a health-system objective", x = NULL, y = NULL) +
  theme_hee(grid = "none") + panel_title +
  theme(axis.text = element_blank(), legend.location = "plot")
b5 <- f5[!f5$objective %in% c("Any health-system objective", "Means only"), ]
b5$objective <- factor(b5$objective, levels = rev(b5$objective))
p5b <- ggplot(b5, aes(share, objective)) +
  geom_col(fill = hee_cat[["blue"]], width = 0.7) +
  geom_text(aes(label = paste0(pct(share), " (", num(n), ")")), hjust = -0.1, size = 2.4, colour = hee_ink$secondary) +
  scale_x_continuous(labels = function(x) paste0(x, "%"), expand = expansion(mult = c(0, 0.18))) +
  labs(title = "B  Health-system objectives measured", x = paste0("Share of the ", num(base5), " studies"), y = NULL) +
  theme_hee(grid = "none") + panel_title
fig5 <- p5a / p5b + plot_layout(heights = c(0.9, 5)) +
  plot_annotation(
    title = "Health-system objectives examined by health financing studies",
    caption = paste0(num(base5), " studies with objectives coded (objectives v55). 'Means only': the study examines how ",
                     "financing works but measures none of the listed objectives. A study can measure several ",
                     "objectives, so the bars in B sum to more than the share in A. ", DATASET, "."),
    theme = theme_hee())
save_fig(fig5, "fig5_objectives_examined", 4.8)

# =========================================================================================
# Figure 6: objectives within each financing function (heatmap)
# =========================================================================================
f6 <- read.csv("fig6_objectives_by_function.csv")
fn6 <- unique(f6[, c("function.", "n")])
fn6$lab <- paste0(wrap(sub("Capital investment:", "Capital investment:\n", short_fn(fn6$function.)), 12),
                  "\n(n = ", num(fn6$n), ")")
f6$col <- factor(fn6$lab[match(f6$function., fn6$function.)], levels = fn6$lab)
f6$obj <- factor(f6$objective, levels = rev(unique(f6$objective)))
max6 <- max(f6$share)
p6 <- ggplot(f6, aes(col, obj, fill = share)) +
  geom_tile(colour = hee_ink$surface, linewidth = 0.8) +
  geom_text(aes(label = pct(share), colour = share > 0.7 * max6,
                fontface = ifelse(objective == "Any health-system objective", "bold", "plain")), size = 2.4) +
  geom_hline(yintercept = length(levels(f6$obj)) - 0.5, linewidth = 0.6, colour = hee_ink$primary) +
  scale_fill_gradientn(colours = hee_seq, limits = c(0, max6), labels = function(x) paste0(x, "%"),
                       guide = guide_colourbar(barwidth = unit(6, "pt"), barheight = unit(60, "pt"))) +
  scale_colour_manual(values = c(`TRUE` = "white", `FALSE` = hee_ink$primary), guide = "none") +
  scale_x_discrete(position = "top") +
  labs(title = "Health-system objectives measured within each financing function", x = NULL, y = NULL,
       caption = paste0("Cells: share of the function's studies (n under each function; studies with objectives coded) ",
                        "that measure each objective. Top row: at least one health-system objective; the rest measure ",
                        "the means only. A study can measure several objectives and address several functions. ",
                        FN_NOTE, ". ", DATASET, ".")) +
  theme_hee(grid = "none") +
  theme(legend.position = "right", axis.text.x.top = element_text(size = rel(0.72), lineheight = 1.0))
save_fig(p6, "fig6_objectives_by_function", 5.4)

# =========================================================================================
# Figure 7: where authors are based, by income group
# =========================================================================================
f7 <- read.csv("fig7_author_location_by_income.csv")
LOC <- c("Authors based only in the country studied", "Authors based in and outside the country",
         "No author based in the country")
f7$location <- factor(f7$location, levels = rev(LOC))
f7$income <- factor(f7$income, levels = rev(c("Low income", "Lower middle income", "Upper middle income", "High income")))
p7 <- ggplot(f7, aes(share, income, fill = location)) +
  geom_col(width = 0.7) +
  geom_text(aes(label = ifelse(share >= 5, pct(share), "")), position = position_stack(vjust = 0.5),
            size = 2.6, colour = hee_ink$primary) +
  scale_fill_manual(values = setNames(c(hee_cat[["blue"]], hee_neutral, hee_cat[["orange"]]), LOC), breaks = LOC) +
  scale_x_continuous(labels = function(x) paste0(x, "%"), expand = c(0, 0)) +
  labs(title = "Where the authors of studies about each income group are based",
       x = "Share of single-country studies", y = NULL,
       caption = paste0(num(sum(f7$studies)), " single-country studies with at least one author affiliation ",
                        "country (OpenAlex). ", INCOME_NOTE, " Author locations do not show who led the research. ",
                        DATASET, ".")) +
  theme_hee(grid = "none") +
  theme(legend.location = "plot")
save_fig(p7, "fig7_author_location_by_income", 3.2)

# =========================================================================================
# Open access by income group
# =========================================================================================
tab <- read.csv("oa_by_income.csv")
tab$share <- 100 * tab$n_oa / tab$n
print(tab)
tab$label <- c("All studies with a DOI", "Studies on low- and\nmiddle-income countries",
               "Studies on high-income\ncountries", "Studies on both", "No country income group")
tab$label <- factor(tab$label, rev(tab$label))
tab$minor <- tab$group %in% c("Both", "No income group")
long <- rbind(data.frame(tab, status = "Open access", value = tab$share),
              data.frame(tab, status = "Not open access", value = 100 - tab$share))
long$fill <- ifelse(long$status == "Not open access", "Not open access",
                    ifelse(long$minor, "Open access (other groups)", "Open access"))
pal_oa <- c("Open access" = hee_cat[["blue"]], "Open access (other groups)" = hee_seq[5], "Not open access" = hee_ink$grid)
lmic_oa <- tab$share[tab$group == "Low and middle income"]
hic_oa <- tab$share[tab$group == "High income"]
p_oa <- ggplot(long, aes(value, label, fill = fill)) +
  geom_col(width = 0.66) +
  geom_text(data = tab, aes(x = 2, y = label, label = pct(share), colour = ifelse(minor, "minor", "major")),
            inherit.aes = FALSE, hjust = 0, size = 3, fontface = "bold") +
  geom_text(data = tab, aes(x = 101.5, y = label, label = paste0("n = ", num(n))),
            inherit.aes = FALSE, hjust = 0, size = 2.5, colour = hee_ink$secondary) +
  geom_vline(xintercept = tab$share[1], linewidth = 0.3, linetype = "22", colour = hee_ink$secondary) +
  annotate("text", x = tab$share[1] + 0.8, y = 5.5, label = paste0("all studies: ", pct(tab$share[1])),
           hjust = 0, vjust = 0, size = 2.3, colour = hee_ink$secondary) +
  scale_fill_manual(values = pal_oa, breaks = c("Open access", "Not open access")) +
  scale_colour_manual(values = c(major = hee_ink$primary, minor = hee_ink$primary), guide = "none") +
  scale_x_continuous(labels = function(x) paste0(x, "%"), breaks = seq(0, 100, 25), limits = c(0, 112), expand = c(0, 0)) +
  scale_y_discrete(expand = expansion(add = c(0.6, 1))) +
  labs(title = if (lmic_oa > hic_oa) "Most health financing studies are open access, more so on low- and middle-income countries"
               else "Most health financing studies are open access",
       x = "Share of studies with a DOI", y = NULL,
       caption = paste0("n = ", num(tab$n[1]), " studies with a DOI and a known open-access status (OpenAlex). ",
                        "Income group: World Bank income group of each country studied in the study's publication year; ",
                        "studies on high-income countries study only high-income countries, studies on low- and ",
                        "middle-income countries only low- or middle-income ones; studies on both and studies naming no ",
                        "country (or none with an income group) are shown for completeness. ", DATASET, ".")) +
  theme_hee(grid = "none") +
  theme(panel.grid.major.x = element_blank(), axis.text.y = element_text(lineheight = 1.05))
save_fig(p_oa, "fig_open_access_by_income", 3.3)

# =========================================================================================
# Funder types (classification rules of scripts/build_funder_types_v2_5.py)
# =========================================================================================
ft <- read.csv("funder_types.csv")
n_funded <- ft$n_funded[1]
ft$share <- 100 * ft$n / n_funded
ft$label <- c("National governments" = "National governments",
              "Universities, hospitals & institutes" = "Universities, hospitals and institutes",
              "Foundations & non-profits" = "Foundations and non-profit organisations",
              "Multilateral & EU bodies" = "Multilateral and EU bodies",
              "Sub-national governments" = "Sub-national governments",
              "Pharmaceutical companies" = "Pharmaceutical companies",
              "Other private companies" = "Other private companies",
              "Unclassified" = "Funder type not classified")[ft$type]
ft$label <- factor(ft$label, ft$label[order(ft$type == "Unclassified", -ft$n, decreasing = TRUE)])
top3_ft <- head(ft$type[ft$type != "Unclassified"][order(-ft$n[ft$type != "Unclassified"])], 3)
ft$group <- ifelse(ft$type %in% top3_ft, "top", ifelse(ft$type == "Unclassified", "na", "other"))
lead_ft <- ft[ft$type == top3_ft[1], ]
p_ft <- ggplot(ft, aes(share, label, fill = group)) +
  geom_col(width = 0.68) +
  geom_text(aes(label = paste0(sprintf("%.1f", share), "%  (", num(n), ")"),
                fontface = ifelse(group == "top", "bold", "plain")),
            hjust = 0, nudge_x = 0.8, size = 2.5, colour = hee_ink$secondary) +
  scale_fill_manual(values = c(top = hee_cat[["blue"]], other = hee_seq[4], na = hee_neutral), guide = "none") +
  scale_x_continuous(labels = function(x) paste0(x, "%"), breaks = seq(0, 100, 20),
                     limits = c(0, ceiling(max(ft$share) / 10) * 10 + 12), expand = c(0, 0)) +
  labs(title = paste0(lead_ft$label, " fund ", pct(lead_ft$share), " of the studies that report a funder"),
       x = paste0("Share of the ", num(n_funded), " studies that report a funder"), y = NULL,
       caption = paste0("n = ", num(n_funded), " studies reporting at least one funder (", pct(Kn("funder_pct")),
                        " of all studies). Bars show the share of these studies naming at least one funder of each ",
                        "type (number of studies in brackets); a study can name funders of several types, so shares ",
                        "sum to more than 100%. Funder types assigned by keyword rules. ", DATASET, ".")) +
  theme_hee(grid = "none")
save_fig(p_ft, "fig_funder_types", 3.4)

# =========================================================================================
# Section 3.2.1: size and growth
# =========================================================================================
REVIEW <- "Reviews of studies"
des <- read.csv("design_counts.csv", stringsAsFactors = FALSE)
yr <- read.csv("year_counts.csv")
N <- Kn("n_studies")
n_recent <- Kn("n_recent_2019")
n_empirical <- N - Kn("n_reviews")
k321 <- kpi_strip(
  c(num(N), pct(100 * n_empirical / N), pct(100 * n_recent / N)),
  c(paste0("health financing studies,\n", YEARS), paste0("are empirical analyses\n(", num(n_empirical), " studies)"),
    paste0("published in 2019 or later\n(", num(n_recent), " studies)")))
des$share <- 100 * des$n / N
ord <- des$design[order(-des$n)]
named4 <- head(ord[ord != REVIEW & ord != "Not classified"], 4)
des$group <- ifelse(des$design %in% named4, "Most common empirical designs",
             ifelse(des$design == REVIEW, "Reviews of studies",
             ifelse(des$design == "Not classified", "Not classified", "Other empirical designs")))
des$group <- factor(des$group, c("Most common empirical designs", "Other empirical designs", "Reviews of studies", "Not classified"))
des$design <- factor(des$design, des$design[order(des$design == "Not classified", -des$n, decreasing = TRUE)])
des$lab <- paste0(num(des$n), " (", ifelse(des$share < 0.5, "<1%", pct(des$share)), ")")
pA321 <- ggplot(des, aes(n, design, fill = group)) +
  geom_col(width = 0.72) +
  geom_text(aes(label = lab), hjust = 0, nudge_x = 180, size = 2.4, colour = hee_ink$secondary) +
  scale_fill_manual(values = c("Most common empirical designs" = hee_cat[["blue"]], "Other empirical designs" = hee_seq[4],
                               "Reviews of studies" = hee_cat[["orange"]], "Not classified" = hee_neutral)) +
  scale_x_continuous(labels = label_comma(), expand = expansion(mult = c(0, 0.2))) +
  guides(fill = guide_legend(nrow = 2)) +
  labs(title = "B  Study design", x = "Studies", y = NULL) +
  theme_hee(grid = "none") +
  theme(plot.title = element_text(size = rel(1.05)), legend.text = element_text(size = rel(0.8)),
        plot.margin = margin(8, 0, 4, 0))
yr$period <- ifelse(yr$year >= 2019, "2019 or later", "Before 2019")
yr$partial <- yr$year == PARTIAL_YEAR
ytop <- max(yr$n) * 1.28
x1 <- max(yr$year) + 0.4
pB321 <- ggplot(yr, aes(year, n)) +
  geom_col(data = yr[!yr$partial, ], aes(fill = period), width = 0.78) +
  geom_col(data = yr[yr$partial, ], fill = hee_ink$surface, colour = hee_cat[["blue"]], linewidth = 0.45, width = 0.78) +
  annotate("text", x = PARTIAL_YEAR, y = yr$n[yr$partial] + 120, label = "partial\nyear",
           vjust = 0, size = 2.2, lineheight = 0.95, colour = hee_ink$muted) +
  annotate("segment", x = 2018.6, xend = x1, y = ytop * 0.9, yend = ytop * 0.9, linewidth = 0.35, colour = hee_ink$secondary) +
  annotate("segment", x = c(2018.6, x1), xend = c(2018.6, x1), y = ytop * 0.9, yend = ytop * 0.86,
           linewidth = 0.35, colour = hee_ink$secondary) +
  annotate("text", x = (2018.6 + x1) / 2, y = ytop * 0.93, vjust = 0, size = 2.5,
           label = paste0(num(n_recent), " studies (", pct(100 * n_recent / N), ")"), fontface = "bold", colour = hee_ink$primary) +
  annotate("text", x = (min(yr$year) + 2018.4) / 2, y = ytop * 0.93, vjust = 0, size = 2.5,
           label = paste0(num(N - n_recent), " studies (", pct(100 * (N - n_recent) / N), ")"), colour = hee_ink$secondary) +
  annotate("segment", x = min(yr$year) - 0.4, xend = 2018.4, y = ytop * 0.9, yend = ytop * 0.9,
           linewidth = 0.35, colour = hee_ink$muted) +
  scale_fill_manual(values = c("Before 2019" = hee_seq[4], "2019 or later" = hee_cat[["blue"]]), guide = "none") +
  scale_x_continuous(breaks = seq(2010, 2026, 2), expand = expansion(add = 0.6)) +
  scale_y_continuous(labels = label_comma(), limits = c(0, ytop), expand = c(0, 0)) +
  labs(title = "A  Studies by year of publication", x = NULL, y = "Studies") +
  theme_hee(grid = "y") +
  theme(plot.title = element_text(size = rel(1.05)), plot.margin = margin(8, 0, 4, 0))
fig321 <- wrap_elements(full = k321) / wrap_elements(full = pB321) / wrap_elements(full = pA321) +
  plot_layout(heights = c(0.2, 0.75, 1)) +
  plot_annotation(
    title = "Research on health financing functions is large and growing fast",
    caption = paste0("n = ", num(N), " included studies. Panel A: ", PARTIAL_YEAR, " is an incomplete year because the ",
                     "search ran mid-year; it is included in the 2019-or-later total. Panel B: one study design per study; ",
                     "reviews of studies synthesise evidence on focused health financing topics, all other designs are ",
                     "empirical analyses. ", DATASET, "."),
    theme = theme_hee() + theme(plot.margin = margin(12, 14, 10, 12)))
save_fig(fig321, "fig_section321_size_and_growth", 8.2)

# =========================================================================================
# The evidence at a glance (headline numbers + per-10-million map)
# =========================================================================================
k1 <- kpi_strip(
  c(num(N), pct(Kn("empirical_pct")), num(Kn("n_countries_named")), pct(Kn("oa_pct")), pct(Kn("funder_pct"))),
  c(paste0("studies, ", YEARS), "empirical analyses", "countries or territories\nwith at least one study",
    "open access", "report a funder"))
# Scale shades to white at the left: white at 1 study per 10 million people, the existing soft-blue
# ramp from 3 upward (colours for values of 3 or more are unchanged from the v1 figure). Countries on
# the list with no study would take the white end (none at present).
breaks_g <- c(1, 3, 10, 30, 100, 300, 1000)
pos3 <- log10(3) / log10(1000)
map_fill_white <- function(barwidth = 170, name = waiver()) {
  scale_fill_gradientn(colours = c("#FFFFFF", hee_ord),
                       values = c(0, pos3 + (1 - pos3) * seq(0, 1, length.out = length(hee_ord))),
                       trans = "log10", limits = range(breaks_g), breaks = breaks_g,
                       labels = label_comma(), oob = squish, na.value = hee_ink$grid, name = name,
                       guide = guide_colourbar(barwidth = unit(barwidth, "pt"), barheight = unit(6, "pt"),
                                               title.position = "top", frame.colour = "#c9cdd4",
                                               frame.linewidth = 0.2))
}
world_g <- world
on_list <- world_g$iso3 %in% rates$iso3
world_g$per10m[on_list & !is.na(world_g$per10m) & world_g$per10m <= 0] <- 1
pA_g <- ggplot(world_g) +
  geom_sf(aes(fill = per10m), colour = "#c9cdd4", linewidth = 0.1) +
  map_fill_white(170, "Studies per 10 million people (log scale)") +
  coord_sf(expand = FALSE, datum = NA) +
  labs(title = paste0("Geographic distribution of health financing studies (n = ", num(Kn("n_pairs")),
                      " study-country pairs)")) +
  theme_hee(grid = "none") +
  theme(axis.text = element_blank(), axis.title = element_blank(), legend.location = "plot",
        legend.title = element_text(size = rel(0.85), colour = hee_ink$secondary, margin = margin(b = 2)),
        plot.title = element_text(face = "bold", size = rel(1.0), margin = margin(b = 4)),
        plot.margin = margin(8, 0, 0, 0))
glance1 <- k1 / wrap_elements(full = pA_g) +
  plot_layout(heights = c(0.8, 4.0)) +
  plot_annotation(
    title = "The evidence at a glance",
    caption = paste0(
      "Studies published ", YEARS, " (", K[["year1"]], " is incomplete). Map: studies naming each country per 10 million ",
      "people (World Bank population); a study naming several countries counts in each. Log scale from white (1 or ",
      "fewer, little or no evidence) to darkest (1,000 or more). Grey: not on the country list, or no population data. ",
      "Countries: places on ",
      "the site's ", Kn("n_countries_ref"), "-country list; regions and a few small places named by one or two studies are ",
      "not counted. Empirical analyses: studies other than reviews of studies. Open access: share of the ",
      num(Kn("n_doi_known_oa")), " studies with a DOI and a known status (OpenAlex). Funder: studies reporting at least ",
      "one funder (", num(Kn("n_funded")), "). ", DATASET, "."),
    theme = theme_hee())
save_fig(glance1, "fig_glance_1_evidence_at_a_glance_v2", 5.7)

# =========================================================================================
# Profile of studies by WHO region (single-country studies)
# =========================================================================================
REGIONS <- c(AFR = "African Region", AMR = "Region of the Americas", SEAR = "South-East Asia Region",
             EUR = "European Region", EMR = "Eastern Mediterranean Region", WPR = "Western Pacific Region")
rf <- f3
rf$fn <- short_fn(rf$function.)
fn_order <- short_fn(unique(f3$function.))
fp <- read.csv("region_fp.csv")
tr <- read.csv("region_trend.csv")
all_tr <- tr[tr$region == "All regions", ]
k2 <- kpi_strip(
  c(pct(Kn("top_fn_pct")), pct(Kn("fp_pct")), pct(Kn("single_pct"))),
  c(paste0("of studies address ", tolower(K[["top_fn"]]), ",\nthe most studied function"),
    "of studies measure\nfinancial protection",
    "of studies examined a single country\n(the base for the regional profiles)"))
FN_Y <- setNames(25 + (seq_along(fn_order) - 1) * 5.6, fn_order)
FN_MAX <- ceiling(max(rf$share) / 10) * 10
FP_MAX <- max(10, ceiling(max(fp$fp_share_single, fp$all_fp_share) / 5) * 5)
BAR_W <- 0.7
txt <- function(x, y, label, ...) annotate("text", x = x, y = y, label = label, vjust = 1, ...)
canvas <- function(p, right = 10) {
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
    txt(0, 6.5, wrap(r, 17), hjust = 0, size = 2.3, colour = hee_ink$secondary, lineheight = 0.95) +
    txt(0, 16.5, paste0("n = ", num(d$n[1])), hjust = 0, size = 2.3, colour = hee_ink$primary) +
    annotate("rect", xmin = 0, xmax = BAR_W, ymin = d$y - 0.2, ymax = d$y + 2.2, fill = hee_ink$grid) +
    annotate("rect", xmin = 0, xmax = pmin(d$share, FN_MAX) / FN_MAX * BAR_W, ymin = d$y - 0.2, ymax = d$y + 2.2,
             fill = ifelse(d$top, hee_seq[11], hee_cat[["blue"]])) +
    txt(1, d$y - 0.6, pct(d$share), hjust = 1, size = 2.15, colour = hee_ink$primary,
        fontface = ifelse(d$top, "bold", "plain")) +
    txt(0, 80, paste0(pct(f$fp_share_single), " measure\nfinancial protection"), hjust = 0, fontface = "bold",
        size = 2.3, colour = hee_ink$primary, lineheight = 0.95) +
    annotate("rect", xmin = 0, xmax = 1, ymin = 90, ymax = 93, fill = hee_ink$grid) +
    annotate("rect", xmin = 0, xmax = f$fp_share_single / FP_MAX, ymin = 90, ymax = 93, fill = hee_cat[["blue"]]) +
    annotate("segment", x = f$all_fp_share / FP_MAX, xend = f$all_fp_share / FP_MAX, y = 89, yend = 94,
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
    theme_hee(grid = "y", base_size = 7) +
    theme(axis.text.x = element_text(hjust = c(0, 1)), plot.margin = margin(2, 10, 2, 0),
          axis.text.y = if (first) element_text() else element_blank())
}
trend_label <- canvas(ggplot() +
  txt(0, 2, "Countries with a study,\nover time", hjust = 0, fontface = "bold", size = 2.4,
      colour = hee_ink$primary, lineheight = 0.95) +
  txt(0, 30, "Solid: at least 1\nDashed: 2 or more\nGrey: all regions,\nat least 1", hjust = 0, size = 2.0,
      colour = hee_ink$muted, lineheight = 1.0), right = 6)
widths <- c(1.35, rep(1, length(REGIONS)))
cols <- wrap_plots(c(list(label_column), lapply(names(REGIONS), region_column)), nrow = 1, widths = widths)
trends <- wrap_plots(c(list(trend_label), lapply(seq_along(REGIONS), function(i) trend_plot(names(REGIONS)[i], i == 1))),
                     nrow = 1, widths = widths)
glance2 <- k2 / cols / trends +
  plot_layout(heights = c(0.8, 4.0, 0.85)) +
  plot_annotation(
    title = "Profile of studies by WHO region",
    caption = paste0(
      "Single-country studies. ", REGION_NOTE, " n = single-country studies in the region with a financing function. ",
      "Financing functions: share of those studies addressing each function (as in Figure 3), on a 0-", FN_MAX,
      "% scale (darker bar and bold = the function studied most); a study can address several functions, so a region's ",
      "shares sum to more than 100%. Financial protection: share of the region's single-country studies with objectives ",
      "coded that measure financial protection, on a 0-", FP_MAX, "% scale; orange marker: all ", num(Kn("n_obj_base")),
      " studies with objectives coded (", pct(Kn("fp_pct")), "). Trends: cumulative share of the region's countries with ",
      "at least one study (solid) or two or more (dashed); grey: all regions, at least one; ", max(tr$year) + 1,
      " is left out as incomplete. ", FN_NOTE, ". ", DATASET, "."),
    theme = theme_hee())
save_fig(glance2, "fig_glance_2_profile_by_region", 6.6)

# =========================================================================================
# (Un)equal weight: leading function map, and the full figure
# =========================================================================================
lf <- read.csv("leading_function.csv")
lead_tab <- sort(table(lf$leading_function[lf$status == "lead"]), decreasing = TRUE)
top3 <- names(lead_tab)[1:3]
lf$cls <- ifelse(lf$status == "lead" & lf$leading_function %in% top3, short_fn(lf$leading_function),
          ifelse(lf$status == "lead", "Another function", "Tie, or under 5 studies"))
lev_lf <- c(short_fn(top3), "Another function", "Tie, or under 5 studies")
n_lev <- table(factor(lf$cls[lf$status != "none"], levels = lev_lf))
pal_lf <- setNames(c(hee_cat3, hee_neutral, "#d6d2c8"), lev_lf)  # tie: a warm grey, darker than no-data
world_lf <- world_with(lf[, c("iso3", "cls")])
world_lf$cls <- factor(world_lf$cls, levels = lev_lf)
others <- tolower(short_fn(setdiff(names(lead_tab), top3)))
others_txt <- if (length(others) > 1) paste0(paste(others[-length(others)], collapse = ", "), " or ", others[length(others)]) else others
p_uw <- ggplot(world_lf) +
  geom_sf(aes(fill = cls), colour = "white", linewidth = 0.1) +
  scale_fill_manual(values = pal_lf, breaks = lev_lf, labels = paste0(lev_lf, " (", n_lev, ")"),
                    na.value = "#EEECE6", drop = FALSE) +
  coord_sf(expand = FALSE, datum = NA) +
  labs(title = "Financing function studied most often, by country studied",
       caption = paste0(
         "Each country takes the financing function tagged most often among the studies naming it (numbers in ",
         "brackets are countries). A study can address several functions. 'Under 5 studies': fewer than 5 studies ",
         "with a financing function. 'Another function': ", others_txt, ". Palest grey: no study naming the country, ",
         "or outside the country data. ", num(sum(lf$studies)), " study-country pairs. ", FN_NOTE, ". ", DATASET, ".")) +
  theme_hee(grid = "none") +
  theme(axis.text = element_blank(), axis.title = element_blank(), legend.location = "plot") +
  guides(fill = guide_legend(nrow = 2, byrow = TRUE))
save_fig(p_uw, "fig_unequal_weight_leading_function_map", 4.5)

rfa <- read.csv("region_functions.csv")
rfa$fn <- factor(short_fn(rfa$function.), levels = rev(fn_order))
reg_lab <- unique(rfa[, c("region", "n_fn_tagged")])
wrap_reg <- c(African = "African", Americas = "Americas", "South-East Asia" = "South-East\nAsia", European = "European",
              "Eastern Mediterranean" = "Eastern\nMediterranean", "Western Pacific" = "Western\nPacific")
reg_lab$lab <- paste0(wrap_reg[REG_SHORT[reg_lab$region]], "\n(n = ", num(reg_lab$n_fn_tagged), ")")
rfa$col <- factor(reg_lab$lab[match(rfa$region, reg_lab$region)], levels = reg_lab$lab)
rfa$lead <- ave(rfa$share, rfa$region, FUN = function(v) v == max(v))
maxB <- max(rfa$share)
pB <- ggplot(rfa, aes(col, fn, fill = share)) +
  geom_tile(colour = hee_ink$surface, linewidth = 0.6) +
  geom_text(aes(label = pct(share), colour = share > 0.7 * maxB, fontface = ifelse(lead == 1, "bold", "plain")), size = 2.5) +
  scale_fill_gradientn(colours = hee_seq, limits = c(0, maxB), guide = "none") +
  scale_colour_manual(values = c(`TRUE` = "white", `FALSE` = hee_ink$primary), guide = "none") +
  scale_x_discrete(position = "top") +
  labs(title = "B  Financing functions studied, by WHO region", x = NULL, y = NULL) +
  theme_hee(grid = "none") + panel_title +
  theme(axis.text.x.top = element_text(lineheight = 1.1))
fp$reg <- factor(REG_SHORT[fp$region], levels = rev(REG_SHORT))
avg_fp <- fp$all_fp_share[1]
xC <- max(10, ceiling(max(fp$fp_share, avg_fp) / 5) * 5 + 2)
pC <- ggplot(fp, aes(fp_share, reg)) +
  geom_col(fill = hee_cat[["blue"]], width = 0.65) +
  geom_vline(xintercept = avg_fp, colour = hee_ink$primary, linewidth = 0.4, linetype = "22") +
  geom_label(aes(label = pct(fp_share)), hjust = -0.15, size = 2.5, colour = hee_ink$secondary,
             fill = hee_ink$surface, label.size = 0, label.padding = unit(1, "pt")) +
  annotate("text", x = avg_fp, y = 6.65, label = paste0("All studies ", pct(avg_fp)), hjust = -0.05, size = 2.4,
           colour = hee_ink$primary) +
  scale_x_continuous(labels = function(x) paste0(x, "%"), limits = c(0, xC), expand = expansion(mult = c(0, 0))) +
  scale_y_discrete(expand = expansion(add = c(0.6, 1))) +
  labs(title = "C  Financial protection measured", x = "Share of the region's studies", y = NULL) +
  theme_hee(grid = "none") + panel_title
reg_tr <- tr[tr$region != "All regions", ]
long_tr <- rbind(
  data.frame(region = reg_tr$region, year = reg_tr$year, v = reg_tr$at_least_one, s = "At least 1 study"),
  data.frame(region = reg_tr$region, year = reg_tr$year, v = reg_tr$two_or_more, s = "2 or more studies"),
  do.call(rbind, lapply(unique(reg_tr$region), function(r)
    data.frame(region = r, year = all_tr$year, v = all_tr$at_least_one, s = "All regions, at least 1"))))
long_tr$s <- factor(long_tr$s, levels = c("At least 1 study", "2 or more studies", "All regions, at least 1"))
long_tr$reg <- factor(sub("Eastern Mediterranean", "Eastern Med.", REG_SHORT[long_tr$region]),
                      levels = sub("Eastern Mediterranean", "Eastern Med.", REG_SHORT))
pD <- ggplot(long_tr, aes(year, v, colour = s, linetype = s)) +
  geom_line(linewidth = 0.5) +
  facet_wrap(~reg, ncol = 3) +
  scale_colour_manual(values = c(hee_ink$primary, hee_ink$primary, hee_ink$muted)) +
  scale_linetype_manual(values = c("solid", "22", "solid")) +
  scale_x_continuous(breaks = c(2010, 2025)) +
  scale_y_continuous(limits = c(0, 100), breaks = c(0, 100), labels = function(x) paste0(x, "%")) +
  labs(title = "D  Countries with a study, over time", x = NULL, y = NULL) +
  guides(colour = guide_legend(nrow = 2), linetype = guide_legend(nrow = 2)) +
  theme_hee(grid = "y") + panel_title +
  theme(legend.key.width = unit(14, "pt"), panel.spacing.x = unit(10, "pt"),
        axis.text.x = element_text(hjust = c(0, 1)), strip.clip = "off",
        strip.text = element_text(size = rel(0.85), face = "plain", colour = hee_ink$secondary))
pA <- p_uw + labs(title = "A  Financing function studied most often, by country", caption = NULL) + panel_title
full <- wrap_elements(full = pA) / pB / (wrap_elements(full = pC) + wrap_elements(full = pD) + plot_layout(widths = c(1, 1.6))) +
  plot_layout(heights = c(4.6, 2.7, 3.1)) +
  plot_annotation(
    title = "(Un)equal weight: which health financing functions research focuses on",
    caption = paste0(
      DATASET, ": ", num(N), " studies, ", num(sum(lf$studies)), " study-country pairs. A: each country takes the ",
      "financing function tagged most often among the studies naming it (numbers in brackets are countries; 'Under 5 ",
      "studies' = fewer than 5 studies with a function; 'Another function' = ", others_txt, "). B: share of each ",
      "region's studies with a financing function that address each function (n under each region), bold = the ",
      "function studied most; a study can address several functions, so columns sum to more than 100%. C: share of the ",
      "region's studies with objectives coded that measure financial protection. D: cumulative share of the region's ",
      "countries named by at least one, or two or more, studies, ", min(tr$year), "-", max(tr$year), " (", max(tr$year) + 1,
      ", a partial year, is left out). ", REGION_NOTE, " Studies naming countries in several regions count in each. ",
      FN_NOTE, "."),
    theme = theme_hee())
save_fig(full, "fig_unequal_weight_full", 10.6)

cat("done\n")
