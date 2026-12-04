# hf_manuscript_figures_dec1_clean_20261203_v2.R
# v2 (3 Dec 2026): Figure 2 caption corrected. The topics were fitted on the 52,322 studies kept by the precision pass,
# not on the 51,627 of v3 as v1 said. Output goes to a new folder; otherwise identical to v1.
# Redraws manuscript Figures 2-5 of the HF paper on HFF Dec 1 clean (HFF_dec1_clean.csv, 50,101 publications), with the
# paper's own figure functions (docs/manuscript_qmd/R/hf_figures_newmap.R, unchanged). Only the data object changes:
# it is built from the CSV with the definitions of hf_data_newmap.R (see hf_manuscript_numbers_dec1_clean_20261203.R).
#   Figure 2 topics by function   -> fig2_topics_function.png
#   Figure 3 objectives by function -> fig3_objectives_function.png
#   Figure 4 at a glance + map    -> fig4_glance.png
#   Figure 5 functions by system  -> fig5_functions_system.png  (single-country publications with a WeSIS type, the
#                                    dataset's health_system column, as system_profile_20261203)
# Also prints the topic table used by the Results sentences on characteristic topics.
# No API calls. Writes to projects/hff/figures/manuscript_dec1_clean_20261203_v2/ (refuses to overwrite).
suppressPackageStartupMessages({
  library(dplyr); library(tidyr); library(readr); library(stringr); library(purrr); library(countrycode)
  library(ggplot2); library(scales); library(patchwork)
})
args <- commandArgs(trailingOnly = FALSE)
ROOT <- normalizePath(file.path(dirname(sub("^--file=", "", args[grep("^--file=", args)])), "..", "..", ".."))
rp <- function(...) file.path(ROOT, ...)
qp <- function(...) rp("docs", "manuscript_qmd", ...)
OUTDIR <- rp("projects/hff/figures/manuscript_dec1_clean_20261203_v2")
if (dir.exists(OUTDIR) && length(list.files(OUTDIR, pattern = "png$"))) stop("refusing to overwrite figures in ", OUTDIR)
dir.create(OUTDIR, showWarnings = FALSE, recursive = TRUE)

source(rp("projects/hee/analysis/R/theme_hee.R"))
nf  <- function(x) format(round(x), big.mark = ",", scientific = FALSE, trim = TRUE)
pc  <- function(x, digits = 0) paste0(formatC(100 * x, format = "f", digits = digits), "%")
check <- function(x, expected, what) if (!isTRUE(all.equal(x, expected))) stop(what, ": got ", x, ", expected ", expected) else invisible(x)
# setup.R's version, with a plain wrapped caption instead of ggtext's textbox (ggtext needs litedown, not installed here)
cap_el <- element_text(size = 7.4, colour = hee_ink$muted, hjust = 0, margin = margin(t = 10), lineheight = 1.25)
annot_theme <- function() {
  theme(plot.title = element_text(face = "bold", size = 11.5, colour = hee_ink$primary), plot.caption = cap_el,
        plot.background = element_rect(fill = hee_ink$surface, colour = NA))
}
wrapc <- function(s, w = 190) str_wrap(s, w)
# theme_hee() uses ggtext textboxes for subtitle and caption; replace them with plain text in this script only
theme_hee_orig <- theme_hee
theme_hee <- function(...) {
  t <- theme_hee_orig(...)
  t$plot.subtitle <- element_text(size = 8.5, colour = hee_ink$secondary, hjust = 0, margin = margin(b = 6))
  t$plot.caption <- cap_el
  t
}
fixcap <- function(p) { p$theme$plot.caption <- cap_el; p }
stat_tiles <- function(values, labels, size = 9) {   # hf_figures.R
  df <- tibble(x = seq_along(values), value = values, label = labels)
  ggplot(df) +
    geom_text(aes(x, 1, label = value), hjust = 0, vjust = 0, fontface = "bold", size = size, colour = hee_ink$primary) +
    geom_text(aes(x, 0.8, label = label), hjust = 0, vjust = 1, size = size * 0.33, colour = hee_ink$secondary, lineheight = 1.1) +
    scale_x_continuous(limits = c(1, length(values) + 0.95), expand = c(0, 0)) +
    scale_y_continuous(limits = c(0.25, 1.6), expand = c(0, 0)) + theme_void() + theme(plot.margin = margin(4, 8, 4, 8))
}
sys_short <- function(x) str_wrap(as.character(x), 16)   # hee_systems_20261130.R
WESIS_ORDER <- c("Private health system (United States)", "National health service or insurance",
                 "Etatist social health insurance", "Social health insurance", "Out-of-pocket financed", "Donor financed")
HFF_FUNC_CODE <- c(F1 = "Revenue raising", F2 = "Pooling", F3 = "Purchasing", F4 = "Benefits decisions",
                   F5 = "Public financial management", F6 = "Capital investment: infrastructure",
                   F7 = "Capital investment: other inputs", F8 = "Supply-chain financing", CTV = "Cash transfers and vouchers")
HFF_OBJ_CODE <- c(O1 = "Health", O2 = "Financial protection", O3 = "Responsiveness", O4 = "Equity in service use",
                  O5 = "Quality", O6 = "Efficiency", O7 = "Transparency and accountability",
                  O8 = "Equity in health-system resources", O9 = "Equity in the burden of funding",
                  O10 = "Wider societal goals", O11 = "Response to a health tax", O0 = "Means only")
HFF_GEO_MATCH <- c(Kosovo = "XKX", England = "GBR", Scotland = "GBR", Wales = "GBR", `Northern Ireland` = "GBR", `Great Britain` = "GBR")
HFF_NOT_COUNTRY <- c("", "Multiple", "Global", "None", "nan", "NA", "Could not find", "Not reported", "Unclear")
hff_long <- function(d, col, codes) {
  v <- strsplit(coalesce(as.character(d[[col]]), ""), ";", fixed = TRUE)
  tibble(record_id = rep(d$record_id, lengths(v)), code = trimws(unlist(v))) |>
    filter(code %in% names(codes)) |> distinct() |> mutate(label = unname(codes[code]))
}
source(qp("R", "hf_figures_newmap.R"))       # figure functions, unchanged
hff_sys_single <- function(h) filter(h$d, single, !is.na(health_system))   # hf_numbers_newmap.R
hff_per_country <- function(h) count(h$pairs, iso3, name = "pubs")          # the map uses pubs only

# ---- data -----------------------------------------------------------------------------------------------
d <- read_csv(rp("projects/hff/data/HFF_dec1_clean.csv"), col_types = cols(.default = "c"), na = character(), show_col_types = FALSE) |>
  mutate(year_num = as.integer(year), single = n_countries == "1",
         health_system = factor(na_if(health_system, ""), levels = WESIS_ORDER),
         oa = case_when(is_oa == "TRUE" ~ TRUE, is_oa == "FALSE" ~ FALSE, TRUE ~ NA))
N <- nrow(d); check(N, 50101L, "HFF Dec 1 clean rows")
fn <- hff_long(d, "functions_v55", HFF_FUNC_CODE)
obj <- hff_long(d, "objectives_v55", HFF_OBJ_CODE)
v <- strsplit(d$geo_final, ",", fixed = TRUE)
pairs <- tibble(record_id = rep(d$record_id, lengths(v)), tok = trimws(unlist(v))) |> filter(!tok %in% HFF_NOT_COUNTRY)
toks <- distinct(pairs, tok) |> mutate(iso3 = suppressWarnings(countrycode(tok, "country.name", "iso3c", warn = FALSE, custom_match = HFF_GEO_MATCH)))
pairs <- pairs |> inner_join(filter(toks, !is.na(iso3)), by = "tok") |> distinct(record_id, iso3)
named <- n_distinct(pairs$record_id)
short <- read_csv(qp("data", "hff_topic_short_labels_newmap_20261201.csv"), show_col_types = FALSE, comment = "#")
tp <- tibble(record_id = d$record_id, cluster = as.integer(d$topic_cluster_id)) |> filter(!is.na(cluster)) |>
  left_join(short, by = "cluster") |>
  left_join(distinct(tibble(cluster = as.integer(d$topic_cluster_id), terms = d$topic_cluster_terms), cluster, .keep_all = TRUE), by = "cluster") |>
  mutate(topic = coalesce(short_label, str_replace_all(terms, " / ", ", ")))
h <- list(d = d, fn = fn, obj = obj, pairs = pairs, tp = tp)

sc <- hff_sys_single(h)
fn_by_sys <- fn |> inner_join(select(sc, record_id, health_system), by = "record_id") |> count(health_system, label) |>
  left_join(count(sc, health_system, name = "N"), by = "health_system") |> mutate(share = n / N) |>
  complete(health_system, label, fill = list(n = 0L, share = 0))
obj_by_fn <- obj |> inner_join(select(fn, record_id, fn = label), by = "record_id", relationship = "many-to-many") |>
  count(fn, label) |> left_join(count(fn, fn = label, name = "N"), by = "fn") |> mutate(share = n / N)
x <- list(N = N, fn = fn |> count(label) |> mutate(share = n / N) |> arrange(desc(share)),
          since2020 = mean(d$year_num >= 2020), countries = n_distinct(pairs$iso3),
          us_share_named = n_distinct(pairs$record_id[pairs$iso3 == "USA"]) / named,
          oa = mean(d$oa, na.rm = TRUE), n_oa_known = sum(!is.na(d$oa)), year_max = max(d$year_num),
          fn_by_sys = fn_by_sys, n_single_sys = nrow(sc), obj_by_fn = obj_by_fn)
cat("glance tiles:", nf(x$N), pc(x$since2020), x$countries, pc(x$us_share_named), pc(x$oa), "| single typed", x$n_single_sys, "\n")

# ---- topics table (Results text) -------------------------------------------------------------------------
tft <- hff_topics_function(h)
print(tft |> select(fn, topic, n, lift) |> mutate(lift = round(lift, 1)), n = Inf)

# ---- figures -----------------------------------------------------------------------------------------------
cap_note <- " HFF dataset of 1 December 2026 (HFF_dec1_clean.csv), 50,101 publications."
save <- function(p, name, w, hgt) {
  ggsave(file.path(OUTDIR, name), p, width = w, height = hgt, dpi = 300, device = ragg::agg_png, bg = "white")
  cat("wrote", name, "\n")
}
save(fixcap(fig_hff_topics_function(h, x) + labs(caption = wrapc(paste0("Topics: clusters of titles and abstracts (sentence embeddings, UMAP, HDBSCAN), ",
     "fitted on the 52,322 studies kept by the precision pass, before duplicates were removed and the final cleaning; the counts and over-representation shown are computed on the 50,101 publications in the map. For each function, the five topics most over-represented, among topics with at least 30 of its publications.", cap_note)))),
     "fig2_topics_function.png", 12, 9)
save(fixcap(fig_hff_objectives_function(h, x) + labs(caption = wrapc(paste0("Share of the publications examining each function that measure each objective as a result. ",
     "A publication can measure several objectives and examine several functions. 'Means only': the publication measures none of the objectives and reports means, ",
     "such as spending levels, prices, enrolment or how a mechanism operates. Objectives follow the list agreed with the health financing experts (classification v55).", cap_note), 160))),
     "fig3_objectives_function.png", 10, 6.5)
save(fig_hff_glance(h, x) + plot_annotation(caption = wrapc(paste0("Publications 2010-", x$year_max, " (", x$year_max, " incomplete). Map: publications naming each ",
     "country; a publication naming several countries counts in each. White: no publication. Open access: share of the ", nf(x$n_oa_known),
     " publications with a known status (OpenAlex).", cap_note), 160), theme = annot_theme()), "fig4_glance.png", 10, 8)
save(fig_hff_functions_system(h, x) + plot_annotation(title = "Financing functions studied, by health-system type of the country studied",
     caption = wrapc(paste0("Base: ", nf(x$n_single_sys), " publications on one country with a WeSIS health-system type (current ",
     "classification). A publication can examine several functions, so bars in A count each function it examines and ",
     "shares in B do not sum to one. Cash transfers and vouchers are a separate category outside the eight functions.", cap_note)), theme = annot_theme()),
     "fig5_functions_system.png", 12, 6)
