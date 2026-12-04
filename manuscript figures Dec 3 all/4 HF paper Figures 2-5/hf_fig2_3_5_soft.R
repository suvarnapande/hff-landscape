# hf_fig2_3_5_soft.R -- HF paper Figures 2, 3 and 5 in the hee-landscape soft palette (4 December 2026).
#
# The originals (fig2_topics_function.png, fig3_objectives_function.png, fig5_functions_system.png) are drawn in the
# hsf repo by hf_manuscript_figures_dec1_clean_20261203_v2.R with the paper's figure functions (hf_figures_newmap.R),
# which are not in this repository. This script recomputes the same numbers from the dataset with that script's
# definitions, stops if any of a set of values read off the original figures differs, and redraws the figures
# in the soft palette. Content, rules and captions are unchanged; only the drawing differs:
#   - Figure 2: soft blue bars; topic names wrap instead of being cut off with "...".
#   - Figure 3: the colour ramp runs from white to the soft blue, with navy values; no colour legend (every value
#     is printed).
#   - Figure 5: soft category colours for the six health-system types; panel B as panel A's rows.
#
# Written for the layout of "manuscript figures Dec 3 all" (4 December 2026). From this folder:
#   Rscript hf_fig2_3_5_soft.R
# Writes soft_palette/fig2_topics_function_soft, fig3_objectives_function_soft and fig5_functions_system_soft
# (.png at 300 dpi and .pdf); refuses to overwrite. No other file. No API calls.
MAIN <- "../1 main figures - Oct 19 set redrawn"
.libPaths(c(file.path(MAIN, "_rlib"), .libPaths()))
source(file.path(MAIN, "theme_hee_soft.R"))
suppressPackageStartupMessages({ library(dplyr); library(readr); library(stringr); library(patchwork) })
# theme_hee() sets ggtext textboxes for subtitle and caption; plain text here (as the HF paper script does)
theme_hee_textbox <- theme_hee
theme_hee <- function(...) {
  t <- theme_hee_textbox(...)
  t$plot.subtitle <- element_text(size = 9, colour = hee_ink$secondary, hjust = 0, margin = margin(b = 6))
  t$plot.caption <- element_text(size = 8.2, colour = hee_ink$secondary, hjust = 0)
  t
}

OUT <- "soft_palette"
NAMES <- c("fig2_topics_function_soft", "fig3_objectives_function_soft", "fig5_functions_system_soft")
for (n in NAMES) if (file.exists(file.path(OUT, paste0(n, ".png")))) stop("refusing to overwrite ", n)
dir.create(OUT, showWarnings = FALSE)
nf <- function(x) format(round(x), big.mark = ",", scientific = FALSE, trim = TRUE)
check <- function(x, expected, what) if (!isTRUE(all.equal(x, expected))) stop(what, ": got ", paste(x, collapse = ", "), ", expected ", paste(expected, collapse = ", "))
cap_note <- " HFF dataset of 1 December 2026 (HFF_dec1_clean.csv), 50,101 publications."
cap_theme <- function(width_note = NULL) theme(
  plot.title = element_text(face = "bold", size = 14, colour = hee_ink$primary, margin = margin(b = 8)),
  plot.caption = element_text(size = 8.2, colour = hee_ink$secondary, hjust = 0, margin = margin(t = 10), lineheight = 1.25),
  plot.background = element_rect(fill = hee_ink$surface, colour = NA), plot.margin = margin(14, 16, 10, 14))
save_fig <- function(p, name, w, h) {
  ggsave(file.path(OUT, paste0(name, ".png")), p, width = w, height = h, dpi = 300, device = ragg::agg_png, bg = hee_ink$surface)
  ggsave(file.path(OUT, paste0(name, ".pdf")), p, width = w, height = h, device = cairo_pdf, bg = hee_ink$surface)
  cat("wrote", name, "\n")
}

# ---- data: definitions of hf_manuscript_figures_dec1_clean_20261203_v2.R ---------------------------------------
FUNC <- c(F1 = "Revenue raising", F2 = "Pooling", F3 = "Purchasing", F4 = "Benefits decisions",
          F5 = "Public financial management", F6 = "Capital investment: infrastructure",
          F7 = "Capital investment: other inputs", F8 = "Supply-chain financing", CTV = "Cash transfers and vouchers")
OBJ <- c(O1 = "Health", O2 = "Financial protection", O3 = "Responsiveness", O4 = "Equity in service use",
         O5 = "Quality", O6 = "Efficiency", O7 = "Transparency and accountability",
         O8 = "Equity in health-system resources", O9 = "Equity in the burden of funding",
         O10 = "Wider societal goals", O11 = "Response to a health tax", O0 = "Means only")
WESIS_ORDER <- c("Private health system (United States)", "National health service or insurance",
                 "Etatist social health insurance", "Social health insurance", "Out-of-pocket financed", "Donor financed")
# donor financed takes ochre, so it is not confused with the teal of etatist social health insurance; out-of-pocket
# financed (158 publications, hardly visible in the bars) takes the sage
SYS_COL <- setNames(c(hee_cat[["orange"]], hee_cat[["blue"]], hee_cat[["aqua"]], hee_cat[["violet"]],
                      hee_cat[["green"]], hee_cat[["yellow"]]), WESIS_ORDER)

d <- read_csv("../../docs/dex_hff/3DecCleandatasetHFF/HFF_dec1_clean.csv", col_types = cols(.default = "c"),
              na = character(), show_col_types = FALSE)
check(nrow(d), 50101L, "HFF Dec 1 clean rows")
long <- function(col, codes) {
  v <- strsplit(d[[col]], ";", fixed = TRUE)
  tibble(record_id = rep(d$record_id, lengths(v)), code = trimws(unlist(v))) |>
    filter(code %in% names(codes)) |> distinct() |> mutate(label = unname(codes[code]))
}
fn <- long("functions_v55", FUNC)
obj <- long("objectives_v55", OBJ)
FN_ORDER <- count(fn, label, sort = TRUE)$label   # the originals' order: functions by number of publications
check(FN_ORDER, c("Benefits decisions", "Purchasing", "Pooling", "Revenue raising", "Supply-chain financing",
                  "Cash transfers and vouchers", "Public financial management", "Capital investment: infrastructure",
                  "Capital investment: other inputs"), "function order")

# ---- Figure 2: topics most characteristic of each function -----------------------------------------------------
tp <- tibble(record_id = d$record_id, topic_id = d$topic_cluster_id, topic = d$topic_cluster_label) |>
  filter(topic_id != "", topic_id != "-1")
t_all <- count(tp, topic_id, name = "n_all")
ft <- inner_join(fn, tp, by = "record_id")
lift <- ft |> count(label, topic_id, topic, name = "n") |>
  left_join(count(ft, label, name = "n_f"), by = "label") |> left_join(t_all, by = "topic_id") |>
  mutate(lift = (n / n_f) / (n_all / nrow(tp))) |> filter(n >= 30) |>
  group_by(label) |> slice_max(lift, n = 5, with_ties = FALSE) |> ungroup()
chk2 <- function(f, t, l, n) { r <- lift[lift$label == f & lift$topic == t, ]; check(c(round(r$lift, 1), r$n), c(l, n), paste("Fig 2", f, t)) }
chk2("Purchasing", "Accountable care organisations", 3.5, 212)
chk2("Cash transfers and vouchers", "Financing maternal care: free care, vouchers and incentives", 14.4, 328)
chk2("Supply-chain financing", "Blood supply", 9.4, 173)
chk2("Public financial management", "Health financing in East and Southern Africa", 10.7, 93)
chk2("Capital investment: other inputs", "Drug coverage and HTA", 0.9, 56)
chk2("Revenue raising", "Health spending and public health funding (United States)", 4.0, 246)
check(nrow(lift), 43L, "Fig 2 bars")

lift <- lift |> mutate(fn = factor(label, FN_ORDER), key = paste(label, topic, sep = "___")) |> arrange(fn, lift)
lift$key <- factor(lift$key, levels = unique(lift$key))
p2 <- ggplot(lift, aes(lift, key)) +
  geom_col(fill = hee_cat[["blue"]], width = 0.72) +
  geom_text(aes(label = paste0(formatC(lift, format = "f", digits = 1), "x  (n = ", nf(n), ")")),
            hjust = -0.08, size = 2.5, colour = hee_ink$secondary) +
  facet_wrap(~fn, ncol = 3, scales = "free_y", labeller = label_wrap_gen(32)) +
  scale_y_discrete(labels = function(x) str_wrap(sub("^.*___", "", x), 30)) +
  scale_x_continuous(limits = c(0, 26.5), breaks = seq(0, 20, 5), expand = c(0, 0)) +   # room for the labels
  labs(title = "Topics most characteristic of each financing function", x = "Times more common among the function's publications than among all publications", y = NULL,
       caption = str_wrap(paste0("Topics: clusters of titles and abstracts (sentence embeddings, UMAP, HDBSCAN), fitted on the 52,322 ",
         "studies kept by the precision pass, before duplicates were removed and the final cleaning; the counts and ",
         "over-representation shown are computed on the 50,101 publications in the map. For each function, the five topics ",
         "most over-represented, among topics with at least 30 of its publications.", cap_note), 175)) +
  theme_hee(grid = "none") + cap_theme() +
  theme(panel.grid.major.x = element_blank(),   # no vertical grid lines (4 December 2026)
        strip.text = element_text(face = "bold", size = 9.5, colour = hee_ink$primary, hjust = 0, margin = margin(b = 4)),
        axis.text.y = element_text(size = 7.4, colour = hee_ink$secondary, lineheight = 0.9),
        axis.text.x = element_text(size = 7.6), axis.title.x = element_text(size = 8.6, margin = margin(t = 6)),
        panel.spacing.x = unit(14, "pt"), panel.spacing.y = unit(12, "pt"))
save_fig(p2, NAMES[1], 11.5, 9)

# ---- Figure 3: objectives measured within each function --------------------------------------------------------
of <- obj |> select(record_id, obj = label) |>
  inner_join(select(fn, record_id, fn = label), by = "record_id", relationship = "many-to-many") |>
  count(fn, obj) |> left_join(count(fn, fn = label, name = "N"), by = "fn") |> mutate(share = n / N)
g3 <- expand.grid(fn = FN_ORDER, obj = unname(OBJ), stringsAsFactors = FALSE) |>
  left_join(select(of, fn, obj, share), by = c("fn", "obj")) |> mutate(share = coalesce(share, 0))
chk3 <- function(f, o, v) check(round(100 * g3$share[g3$fn == f & g3$obj == o]), v, paste("Fig 3", f, o))
chk3("Benefits decisions", "Health", 17); chk3("Cash transfers and vouchers", "Equity in service use", 66)
chk3("Capital investment: other inputs", "Means only", 77); chk3("Revenue raising", "Response to a health tax", 11)
chk3("Pooling", "Financial protection", 11); chk3("Public financial management", "Transparency and accountability", 8)

p3 <- ggplot(g3, aes(factor(fn, FN_ORDER), factor(obj, rev(OBJ)))) +
  geom_tile(aes(fill = share), colour = hee_ink$surface, linewidth = 1.4) +
  geom_text(aes(label = paste0(round(100 * share), "%")), size = 2.9, colour = hee_ink$primary) +
  scale_fill_gradientn(colours = c("#FFFFFF", hee_seq[2:8]), limits = c(0, max(g3$share)), guide = "none") +
  scale_x_discrete(position = "top", labels = function(x) str_wrap(x, 14), expand = c(0, 0)) +
  scale_y_discrete(expand = c(0, 0)) +
  labs(title = "Health-system objectives measured within each financing function", x = NULL, y = NULL,
       caption = str_wrap(paste0("Share of the publications examining each function that measure each objective as a result ",
         "(darker: larger share). A publication can measure several objectives and examine several functions. 'Means only': the ",
         "publication measures none of the objectives and reports means, such as spending levels, prices, enrolment or how a ",
         "mechanism operates. Objectives follow the list agreed with the health financing experts (classification v55).", cap_note), 165)) +
  theme_hee(grid = "none") + cap_theme() +
  theme(axis.text.x.top = element_text(size = 8.2, colour = hee_ink$secondary, lineheight = 0.95, vjust = 0, margin = margin(b = 4)),
        axis.text.y = element_text(size = 8.8, colour = hee_ink$secondary))
save_fig(p3, NAMES[2], 10, 6.5)

# ---- Figure 5: functions by health-system type -----------------------------------------------------------------
sc <- d |> filter(n_countries == "1", health_system %in% WESIS_ORDER)
check(nrow(sc), 41279L, "Fig 5 base: single-country publications with a WeSIS type")
f5 <- fn |> inner_join(select(sc, record_id, health_system), by = "record_id") |> count(health_system, label) |>
  left_join(count(sc, health_system, name = "N"), by = "health_system") |> mutate(share = n / N)
g5 <- expand.grid(health_system = WESIS_ORDER, label = FN_ORDER, stringsAsFactors = FALSE) |>
  left_join(f5, by = c("health_system", "label")) |> mutate(n = coalesce(n, 0L), share = coalesce(share, 0))
tot5 <- g5 |> group_by(label) |> summarise(n = sum(n), .groups = "drop")
chk5 <- function(s, f, v) check(round(100 * g5$share[g5$health_system == s & g5$label == f]), v, paste("Fig 5B", s, f))
check(tot5$n[match(c("Benefits decisions", "Pooling", "Purchasing", "Capital investment: other inputs"), tot5$label)],
      c(16761L, 12458L, 12457L, 440L), "Fig 5A totals")
chk5(WESIS_ORDER[1], "Benefits decisions", 39); chk5(WESIS_ORDER[2], "Benefits decisions", 44)
chk5(WESIS_ORDER[1], "Pooling", 40); chk5(WESIS_ORDER[6], "Supply-chain financing", 18); chk5(WESIS_ORDER[5], "Capital investment: other inputs", 0)

g5 <- g5 |> mutate(fn = factor(label, rev(FN_ORDER)), sys = factor(health_system, WESIS_ORDER))
panel_title <- function(s) theme(plot.title = element_text(face = "bold", size = 11, colour = hee_ink$primary, margin = margin(b = 6)))
p5a <- ggplot(g5, aes(n, fn)) +
  geom_col(aes(fill = sys), width = 0.72, position = position_stack(reverse = TRUE)) +
  geom_text(data = mutate(tot5, fn = factor(label, rev(FN_ORDER))), aes(n, fn, label = nf(n)),
            hjust = -0.12, size = 2.9, colour = hee_ink$secondary) +
  scale_fill_manual(values = SYS_COL, labels = function(x) str_wrap(x, 24), name = NULL) +
  scale_x_continuous(labels = label_comma(), limits = c(0, 18500), expand = c(0, 0)) +
  labs(title = "A  Publications, by health-system type of the country studied", x = "Single-country publications", y = NULL) +
  guides(fill = guide_legend(nrow = 2, byrow = TRUE)) +
  theme_hee(grid = "none") + panel_title() +
  theme(panel.grid.major.x = element_line(colour = hee_ink$grid, linewidth = 0.3), legend.position = "bottom",
        legend.justification = "left", legend.text = element_text(size = 7.8, lineheight = 0.95),
        axis.text.y = element_text(size = 8.8, colour = hee_ink$secondary), axis.title.x = element_text(size = 8.4))
p5b <- ggplot(g5, aes(sys, fn)) +
  geom_tile(aes(fill = share), colour = hee_ink$surface, linewidth = 1.4) +
  geom_text(aes(label = paste0(round(100 * share), "%")), size = 2.8, colour = hee_ink$primary) +
  scale_fill_gradientn(colours = c("#FFFFFF", hee_seq[2:8]), limits = c(0, max(g5$share)), guide = "none") +
  scale_x_discrete(position = "top", labels = function(x) str_wrap(x, 10), expand = c(0, 0)) +
  scale_y_discrete(expand = c(0, 0)) +
  labs(title = "B  Share of each type's publications", x = NULL, y = NULL) +
  theme_hee(grid = "none") + panel_title() +
  theme(axis.text.y = element_blank(), axis.text.x.top = element_text(size = 7.6, colour = hee_ink$secondary, lineheight = 0.95,
                                                                         vjust = 0, margin = margin(b = 3)))
p5 <- p5a + p5b + plot_layout(widths = c(1.3, 1)) +
  plot_annotation(title = "Financing functions studied, by health-system type of the country studied",
    caption = str_wrap(paste0("Base: ", nf(nrow(sc)), " publications on one country with a WeSIS health-system type (current ",
      "classification). A publication can examine several functions, so bars in A count each function it examines and ",
      "shares in B do not sum to one. Cash transfers and vouchers are a separate category outside the eight functions.", cap_note), 190),
    theme = cap_theme())
save_fig(p5, NAMES[3], 12, 6.4)
