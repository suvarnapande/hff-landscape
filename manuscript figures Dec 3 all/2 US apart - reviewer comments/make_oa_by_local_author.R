# make_oa_by_local_author.R - open access by local authorship, United States apart (7 December 2026).
# Run prep_oa_by_local_author.py first, then from this folder: Rscript make_oa_by_local_author.R
# Same style as the open-access figure in make_figures_us_apart.R.

for (p in c("_rlib", "../manuscript figures Dec 3/_rlib",
            "../../../../../hff-landscape/hff-landscape/manuscript figures Dec 3/_rlib"))
  if (dir.exists(p)) .libPaths(c(normalizePath(p), .libPaths()))
SOFT <- "soft" %in% commandArgs(trailingOnly = TRUE)  # Rscript make_oa_by_local_author.R soft
source(if (SOFT) "theme_hee_soft.R" else "theme_hee.R")
OUT <- if (SOFT) "soft_palette" else "."
BG <- if (SOFT) hee_ink$surface else "white"
LABEL_COL <- if (SOFT) hee_ink$primary else "white"

num <- function(x) format(round(x), big.mark = ",", trim = TRUE)
pct <- function(x) paste0(round(x), "%")

tab <- read.csv("oa_by_local_author.csv")
tab$share <- 100 * tab$n_oa / tab$n
all_share <- 100 * sum(tab$n_oa) / sum(tab$n)
GRP <- c("Low and middle income" = "Studies on low- and middle-income countries",
         "Other high income" = "Studies on other high-income countries",
         "United States" = "Studies on the United States")
LOC <- c("Authors based only in the country studied" = "Only local authors",
         "Authors based in and outside the country" = "Local and outside authors",
         "No author based in the country" = "No local author")
tab$grp <- factor(GRP[tab$income], GRP)
tab$loc <- factor(LOC[tab$location], rev(LOC))
grp_n <- aggregate(cbind(n, n_oa) ~ grp, tab, sum)
levels(tab$grp) <- paste0(levels(tab$grp), " (", num(grp_n$n), ", ", pct(100 * grp_n$n_oa / grp_n$n), " open access)")

long <- rbind(data.frame(tab, status = "Open access", value = tab$share),
              data.frame(tab, status = "Not open access", value = 100 - tab$share))
long$status <- factor(long$status, c("Not open access", "Open access"))
pal_oa <- c("Open access" = hee_cat[["blue"]], "Not open access" = hee_ink$grid)

p <- ggplot(long, aes(value, loc, fill = status)) +
  geom_col(width = 0.66) +
  geom_text(data = tab, aes(x = 2, y = loc, label = pct(share)), inherit.aes = FALSE,
            hjust = 0, size = 3, fontface = "bold", colour = LABEL_COL) +
  geom_text(data = tab, aes(x = 101.5, y = loc, label = paste0("n = ", num(n))),
            inherit.aes = FALSE, hjust = 0, size = 2.5, colour = hee_ink$secondary) +
  geom_vline(xintercept = all_share, linewidth = 0.3, linetype = "22", colour = hee_ink$secondary) +
  facet_wrap(~grp, ncol = 1) +
  scale_fill_manual(values = pal_oa, breaks = c("Open access", "Not open access"), name = NULL) +
  scale_x_continuous(labels = function(x) paste0(x, "%"), breaks = seq(0, 100, 25), limits = c(0, 112),
                     expand = c(0, 0)) +
  labs(title = "Open access by local authorship, with the United States apart",
       x = "Share of single-country studies with a DOI", y = NULL,
       caption = paste0("n = ", num(sum(tab$n)), " single-country studies with a DOI, a known open-access status ",
                        "(OpenAlex) and at least one author affiliation country (OpenAlex). Dotted line: all these ",
                        "studies (", pct(all_share), "). Local authorship: whether the authors' affiliation countries ",
                        "include the country studied (only local authors; local and outside authors; no local author). ",
                        "Income: World Bank income group of the country studied in the study's publication year; the ",
                        "United States is shown apart from the other high-income countries. Author locations do not ",
                        "show who led the research. HFF dataset of 1 December 2026.")) +
  theme_hee(grid = "none") +
  theme(panel.grid.major.x = element_blank(), legend.location = "plot", legend.position = "top",
        strip.text = element_text(face = "bold", hjust = 0))

for (ext in c("png", "pdf")) {
  f <- file.path(OUT, paste0("fig_open_access_by_local_author.", ext))
  if (ext == "png") ggsave(f, p, width = 7.2, height = 4.6, dpi = 300, device = ragg::agg_png, bg = BG)
  else ggsave(f, p, width = 7.2, height = 4.6, device = cairo_pdf, bg = BG)
}
cat("saved fig_open_access_by_local_author\n")
