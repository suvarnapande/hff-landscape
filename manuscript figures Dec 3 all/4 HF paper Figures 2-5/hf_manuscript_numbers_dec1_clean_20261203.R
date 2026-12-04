# hf_manuscript_numbers_dec1_clean_20261203.R
# Every number quoted in the HF manuscript, recomputed on HFF Dec 1 clean (HFF_dec1_clean.csv, 50,101 publications).
#
# Definitions copy docs/manuscript_qmd/R/hf_data_newmap.R and hf_numbers_newmap.R (load_hf_newmap(), hff_numbers_newmap()),
# which produced the numbers in "HF_manuscript_DEC-1-2026 starting draft OG.docx" on the v3 map (51,627). Only the input
# changes: the CSV replaces the v3 parquet (not in this clone; arrow is not installed either).
# The health-system profile (old Table 1) is NOT recomputed here: it is taken from
# projects/hff/figures/system_profile_20261203/system_profile.csv, so the text matches the new figure.
#
# No API calls. Reads only. Writes one key/value CSV of aggregates (refuses to overwrite).
#   "C:\Program Files\R\R-4.3.3\bin\Rscript.exe" projects/hff/scripts/hf_manuscript_numbers_dec1_clean_20261203.R
suppressPackageStartupMessages({
  library(dplyr); library(tidyr); library(readr); library(stringr); library(purrr); library(countrycode)
})
args <- commandArgs(trailingOnly = FALSE)
ROOT <- normalizePath(file.path(dirname(sub("^--file=", "", args[grep("^--file=", args)])), "..", "..", ".."))
rp <- function(...) file.path(ROOT, ...)
qp <- function(...) rp("docs", "manuscript_qmd", ...)
OUT <- rp("projects/hee/manuscriptresponses/hf_numbers_dec1_clean_20261203.csv")
if (file.exists(OUT)) stop("refusing to overwrite ", OUT)
check <- function(x, expected, what) if (!isTRUE(all.equal(x, expected))) stop(what, ": got ", x, ", expected ", expected) else invisible(x)

# ---- constants copied from hf_data_newmap.R / hf_data.R ----------------------------------------------------
HFF_FUNC_CODE <- c(F1 = "Revenue raising", F2 = "Pooling", F3 = "Purchasing", F4 = "Benefits decisions",
                   F5 = "Public financial management", F6 = "Capital investment: infrastructure",
                   F7 = "Capital investment: other inputs", F8 = "Supply-chain financing",
                   CTV = "Cash transfers and vouchers")
HFF_OBJ_CODE <- c(O1 = "Health", O2 = "Financial protection", O3 = "Responsiveness", O4 = "Equity in service use",
                  O5 = "Quality", O6 = "Efficiency", O7 = "Transparency and accountability",
                  O8 = "Equity in health-system resources", O9 = "Equity in the burden of funding",
                  O10 = "Wider societal goals", O11 = "Response to a health tax", O0 = "Means only")
HFF_CROSS_CODE <- c(purchasing_benefits = "Purchasing and benefits", purchasing_pfm = "Purchasing and PFM",
                    pooling_purchasing = "Pooling and purchasing", revenue_pooling = "Revenue raising and pooling",
                    revenue_purchasing = "Revenue raising and purchasing", benefits_pfm = "Benefits and PFM",
                    pooling_benefits = "Pooling and benefits", pooling_pfm = "Pooling and PFM",
                    revenue_pfm = "Revenue raising and PFM", other_pair = "Another pair",
                    three_or_more = "Three or more functions", political_economy = "Political economy",
                    governance_links = "Governance and links")
HFF_X1 <- setdiff(names(HFF_CROSS_CODE), c("political_economy", "governance_links"))
HFF_GEO_MATCH <- c(Kosovo = "XKX", England = "GBR", Scotland = "GBR", Wales = "GBR", `Northern Ireland` = "GBR",
                   `Great Britain` = "GBR")
HFF_NOT_COUNTRY <- c("", "Multiple", "Global", "None", "nan", "NA", "Could not find", "Not reported", "Unclear")
HF_MISSING <- c("", "None", "nan", "NA", "Could not find")
long_split <- function(id, x, sep = ";") {
  v <- strsplit(coalesce(as.character(x), ""), sep, fixed = TRUE)
  tibble(record_id = rep(id, lengths(v)), value = trimws(unlist(v))) |> filter(!value %in% HF_MISSING) |> distinct()
}
hff_long <- function(d, col, codes) {
  v <- strsplit(coalesce(as.character(d[[col]]), ""), ";", fixed = TRUE)
  tibble(record_id = rep(d$record_id, lengths(v)), code = trimws(unlist(v))) |>
    filter(code %in% names(codes)) |> distinct() |> mutate(label = unname(codes[code]))
}
source(qp("R", "funder_types.R"))

# ---- data ---------------------------------------------------------------------------------------------------
d <- read_csv(rp("projects/hff/data/HFF_dec1_clean.csv"), col_types = cols(.default = "c"), na = character(),
              show_col_types = FALSE) |>
  mutate(year_num = suppressWarnings(as.integer(year)))
N <- nrow(d); check(N, 50101L, "HFF Dec 1 clean rows")
fn <- hff_long(d, "functions_v55", HFF_FUNC_CODE)
obj <- hff_long(d, "objectives_v55", HFF_OBJ_CODE)
cross <- hff_long(d, "cross_cutting_v55", HFF_CROSS_CODE)

# countries, as load_hf_newmap()
v <- strsplit(d$geo_final, ",", fixed = TRUE)
pairs <- tibble(record_id = rep(d$record_id, lengths(v)), tok = trimws(unlist(v))) |> filter(!tok %in% HFF_NOT_COUNTRY)
toks <- distinct(pairs, tok) |>
  mutate(iso3 = suppressWarnings(countrycode(tok, "country.name", "iso3c", warn = FALSE, custom_match = HFF_GEO_MATCH)))
pairs <- pairs |> inner_join(filter(toks, !is.na(iso3)), by = "tok") |> distinct(record_id, iso3)
n_ctry <- count(pairs, record_id, name = "n_c")
d <- d |> left_join(n_ctry, by = "record_id") |> mutate(n_c = coalesce(n_c, 0L), single = n_c == 1,
       funder = !research_funder %in% c(HFF_NOT_COUNTRY, NA),
       oa = case_when(is_oa == "TRUE" ~ TRUE, is_oa == "FALSE" ~ FALSE, TRUE ~ NA),
       hs = na_if(health_system, ""))

out <- list()
put <- function(k, x) out[[k]] <<- x

put("N", N)
put("origin_old_map", sum(d$origin == "old_map")); put("origin_new_map", sum(d$origin == "new_map"))
put("screen_include", sum(d$screening_code == "INCLUDE_HSF")); put("screen_review", sum(d$screening_code == "INCLUDE_HSF_REVIEW"))
put("screen_unsure", sum(d$screening_code == "EXCLUDE_UNSURE_TA"))
put("year_min", min(d$year_num)); put("year_max", max(d$year_num))
put("since2020", mean(d$year_num >= 2020))
early <- sum(between(d$year_num, 2010, 2014)); late <- sum(between(d$year_num, 2021, 2025))
put("growth_early", early); put("growth_late", late); put("growth_all", late / early)

# designs and reviews
des <- count(d, study_design_final) |> mutate(share = n / N) |> arrange(desc(n))
for (i in 1:6) { put(paste0("design", i, "_name"), des$study_design_final[i]); put(paste0("design", i, "_share"), des$share[i]) }
put("n_exp", des$n[des$study_design_final == "Experimental and quasi-experimental impact evaluations"])
put("n_reviews_design", sum(d$study_design_final == "Reviews of studies"))
put("share_reviews_design", mean(d$study_design_final == "Reviews of studies"))

# functions
fs <- fn |> count(label) |> mutate(share = n / N) |> arrange(desc(n))
for (i in seq_len(nrow(fs))) { put(paste0("fn_n:", fs$label[i]), fs$n[i]); put(paste0("fn_share:", fs$label[i]), fs$share[i]) }
nf_per <- table(pmin(lengths(split(fn$record_id, fn$record_id)), 3))
put("multi_fn", sum(nf_per[c("2", "3")]) / N)
put("fn_max_over_min_excl_ctv", max(fs$n) / min(fs$n[fs$label != "Cash transfers and vouchers"]))
put("n_benefit_incidence_nofn", sum(d$no_function_v55 == "benefit_incidence"))
per <- function(y) case_when(y >= 2010 & y <= 2014 ~ "early", y >= 2021 & y <= 2025 ~ "late")
gfn <- fn |> inner_join(select(d, record_id, year_num), by = "record_id") |> mutate(p = per(year_num)) |> filter(!is.na(p)) |>
  count(label, p) |> pivot_wider(names_from = p, values_from = n, values_fill = 0) |> mutate(growth = late / early)
for (i in seq_len(nrow(gfn))) put(paste0("fn_growth:", gfn$label[i]), gfn$growth[i])

# cross-cutting
x1 <- n_distinct(cross$record_id[cross$code %in% HFF_X1])
put("n_x1", x1); put("share_x1", x1 / N)
cr <- count(cross, code)
for (i in seq_len(nrow(cr))) put(paste0("cross_n:", cr$code[i]), cr$n[i])
put("share_x2", n_distinct(cross$record_id[cross$code == "political_economy"]) / N)
put("share_x3", n_distinct(cross$record_id[cross$code == "governance_links"]) / N)

# objectives
os <- obj |> count(label) |> mutate(share = n / N) |> arrange(desc(n))
for (i in seq_len(nrow(os))) put(paste0("obj_share:", os$label[i]), os$share[i])
put("share_obj_any", n_distinct(obj$record_id[obj$code != "O0"]) / N)
put("share_o0", n_distinct(obj$record_id[obj$code == "O0"]) / N)
put("n_obj_empty", sum(d$objectives_v55 == ""))
ofn <- obj |> inner_join(select(fn, record_id, fn = label), by = "record_id", relationship = "many-to-many") |>
  count(fn, label) |> left_join(count(fn, fn = label, name = "N"), by = "fn") |> mutate(share = n / N)
for (i in seq_len(nrow(ofn))) put(paste0("objfn:", ofn$fn[i], "|", ofn$label[i]), ofn$share[i])

# topics (cluster membership from the v3 fit; not refitted)
tid <- suppressWarnings(as.integer(d$topic_cluster_id))
put("topic_n", n_distinct(tid[!is.na(tid) & tid >= 0])); put("topic_unassigned", mean(is.na(tid) | tid < 0))
short <- read_csv(qp("data", "hff_topic_short_labels_newmap_20261201.csv"), show_col_types = FALSE, comment = "#")
tsz <- tibble(cluster = tid) |> filter(!is.na(cluster), cluster >= 0) |> count(cluster) |> left_join(short, by = "cluster")
for (lab in c("Medical insurance in China", "Health insurance in India", "National health insurance in Indonesia and Thailand",
              "National health insurance in Ghana")) put(paste0("topic_size:", lab), sum(tsz$n[tsz$short_label %in% lab]))

# countries
named <- sum(d$n_c > 0)
pc_ <- count(pairs, iso3, name = "pubs") |> arrange(desc(pubs))
top <- function(k) n_distinct(pairs$record_id[pairs$iso3 %in% head(pc_$iso3, k)]) / named
put("share_named", named / N); put("countries", n_distinct(pairs$iso3)); put("single_share", mean(d$single))
put("n_single", sum(d$single))
geo_multi <- mean(d$n_c > 1 | (d$n_c == 0 & str_detect(d$geo_final, "Multiple|Global")))
put("geo_multi", geo_multi); put("geo_none", 1 - mean(d$single) - geo_multi)
for (i in 1:10) put(paste0("top_country", i), paste(pc_$iso3[i], pc_$pubs[i]))
put("top3", top(3)); put("top5", top(5)); put("top10", top(10))
put("us_share_named", n_distinct(pairs$record_id[pairs$iso3 == "USA"]) / named)
# the dataset's own single-country coding (used by the new figures) for comparison
put("n_single_datasetcol", sum(d$n_countries == "1"))

# functions within health-system type (single-country publications with a type, dataset's health_system column,
# as system_profile.csv)
sc <- d |> filter(n_countries == "1", hs %in% c("Private health system (United States)", "National health service or insurance",
                  "Etatist social health insurance", "Social health insurance", "Out-of-pocket financed", "Donor financed"))
put("n_single_typed", nrow(sc))
fbs <- fn |> inner_join(select(sc, record_id, hs), by = "record_id") |> count(hs, label) |>
  left_join(count(sc, hs, name = "N"), by = "hs") |> mutate(share = n / N)
for (i in seq_len(nrow(fbs))) put(paste0("fbs:", fbs$hs[i], "|", fbs$label[i]), fbs$share[i])

# funders and open access
put("share_funder", mean(d$funder)); put("n_funder", sum(d$funder))
fl <- d |> filter(funder) |> select(record_id, f = research_funder) |> separate_rows(f, sep = ";") |>
  mutate(f = str_squish(f)) |> filter(f != "") |> distinct(record_id, f)
tf <- fl |> count(f, sort = TRUE) |> mutate(share = n / sum(d$funder)) |> head(5)
for (i in 1:5) { put(paste0("top_funder", i), tf$f[i]); put(paste0("top_funder", i, "_share"), tf$share[i]) }
ft <- hf_funder_types(list(d = d))
put("ft_n_studies", ft$n_studies)
for (ty in unique(ft$study_type$type)) put(paste0("ft_share:", ty), sum(ft$study_type$type == ty) / ft$n_studies)
put("oa", mean(d$oa, na.rm = TRUE)); put("n_oa_known", sum(!is.na(d$oa)))
put("n_also_hee", sum(d$also_in_hee == "TRUE")); put("share_also_hee", mean(d$also_in_hee == "TRUE"))
put("p2_keep_all", all(d$precision_p2_status == "Keep"))

res <- tibble(key = names(out), value = map_chr(out, \(x) if (is.numeric(x) && x %% 1 != 0) format(x, digits = 6) else as.character(x)))
write_csv(res, OUT)
print(res, n = Inf)
cat("\nwrote", OUT, "\n")
