# hf_fig2_soft_a4.R -- HF paper Figure 2 (topics most characteristic of each financing function), soft palette, sized
# for an A4 report page (4 December 2026). Same data, rules and checks as hf_fig2_3_5_soft.R; only the layout differs:
#   - 160 x 240 mm: A4 with 25 mm side margins (text width 160 mm), within the 247 mm text height;
#   - two columns of panels instead of three, so labels can be larger; each function is its own small plot, so its
#     title spans the panel, and panel heights follow the number of bars;
#   - text at 7.5 pt or more at print size (topic names 8 pt, panel titles 9.5 pt, title 12 pt);
#   - bar labels "15.7x (74)": ratio, then the number of the function's publications in the topic (the caption says
#     so); every bar is labelled, so there is no x axis; one scale in every panel;
#   - no grid lines.
# From this folder:  Rscript hf_fig2_soft_a4.R
# Writes soft_palette/fig2_topics_function_soft_a4.png (300 dpi) and .pdf; refuses to overwrite. No API calls.
MAIN <- "../1 main figures - Oct 19 set redrawn"
.libPaths(c(file.path(MAIN, "_rlib"), .libPaths()))
source(file.path(MAIN, "theme_hee_soft.R"))
suppressPackageStartupMessages({ library(dplyr); library(readr); library(stringr) })
theme_hee_textbox <- theme_hee
theme_hee <- function(...) {   # plain-text caption instead of the ggtext textbox
  t <- theme_hee_textbox(...)
  t$plot.caption <- element_text(size = 7.5, colour = hee_ink$secondary, hjust = 0)
  t
}

OUT <- "soft_palette"
NAME <- "fig2_topics_function_soft_a4"
if (file.exists(file.path(OUT, paste0(NAME, ".png")))) stop("refusing to overwrite ", NAME)
check <- function(x, expected, what) if (!isTRUE(all.equal(x, expected))) stop(what, ": got ", paste(x, collapse = ", "), ", expected ", paste(expected, collapse = ", "))
PT <- 1 / .pt   # geom_text sizes are in mm; this turns points into them

# ---- data (as hf_fig2_3_5_soft.R) ---------------------------------------------------------------------------------
FUNC <- c(F1 = "Revenue raising", F2 = "Pooling", F3 = "Purchasing", F4 = "Benefits decisions",
          F5 = "Public financial management", F6 = "Capital investment: infrastructure",
          F7 = "Capital investment: other inputs", F8 = "Supply-chain financing", CTV = "Cash transfers and vouchers")
d <- read_csv("../../docs/dex_hff/3DecCleandatasetHFF/HFF_dec1_clean.csv", col_types = cols(.default = "c"),
              na = character(), show_col_types = FALSE)
check(nrow(d), 50101L, "HFF Dec 1 clean rows")
v <- strsplit(d$functions_v55, ";", fixed = TRUE)
fn <- tibble(record_id = rep(d$record_id, lengths(v)), code = trimws(unlist(v))) |>
  filter(code %in% names(FUNC)) |> distinct() |> mutate(label = unname(FUNC[code]))
FN_ORDER <- count(fn, label, sort = TRUE)$label
tp <- tibble(record_id = d$record_id, topic_id = d$topic_cluster_id, topic = d$topic_cluster_label) |>
  filter(topic_id != "", topic_id != "-1")
ft <- inner_join(fn, tp, by = "record_id")
lift <- ft |> count(label, topic_id, topic, name = "n") |>
  left_join(count(ft, label, name = "n_f"), by = "label") |> left_join(count(tp, topic_id, name = "n_all"), by = "topic_id") |>
  mutate(lift = (n / n_f) / (n_all / nrow(tp))) |> filter(n >= 30) |>
  group_by(label) |> slice_max(lift, n = 5, with_ties = FALSE) |> ungroup()
chk <- function(f, t, l, n) { r <- lift[lift$label == f & lift$topic == t, ]; check(c(round(r$lift, 1), r$n), c(l, n), paste(f, t)) }
chk("Purchasing", "Accountable care organisations", 3.5, 212)
chk("Cash transfers and vouchers", "Financing maternal care: free care, vouchers and incentives", 14.4, 328)
chk("Capital investment: other inputs", "Drug coverage and HTA", 0.9, 56)
check(nrow(lift), 43L, "bars")

# ---- figure: one small plot per function, so each function's title spans its whole panel --------------------------
suppressPackageStartupMessages(library(patchwork))
XMAX <- 26   # one scale for every panel: bars compare across functions; room for the label after the longest bar
panel <- function(f) {
  r <- lift |> filter(label == f) |> arrange(lift) |> mutate(topic = factor(topic, unique(topic)))
  ggplot(r, aes(lift, topic)) +
    geom_col(fill = hee_cat[["blue"]], width = 0.7) +
    geom_text(aes(label = paste0(formatC(lift, format = "f", digits = 1), "x (", format(n, big.mark = ",", trim = TRUE), ")")),
              hjust = -0.12, size = 7.5 * PT, colour = hee_ink$secondary) +
    scale_y_discrete(labels = function(x) str_wrap(x, 31)) +   # 31 keeps every topic name on two lines
    scale_x_continuous(limits = c(0, XMAX), expand = c(0, 0)) +
    coord_cartesian(clip = "off") +
    labs(title = f, x = NULL, y = NULL) +
    theme_hee(grid = "none") +
    theme(plot.title = element_text(face = "bold", size = 9.5, colour = hee_ink$primary, margin = margin(b = 4)),
          plot.title.position = "plot",
          axis.text.y = element_text(size = 8, colour = hee_ink$secondary, lineheight = 0.88, margin = margin(r = 3)),
          axis.text.x = element_blank(),
          plot.margin = margin(4, 6, 8, 2))
}
panels <- lapply(FN_ORDER, panel)
n_bars <- vapply(FN_ORDER, function(f) sum(lift$label == f), 1L)
rows <- split(n_bars, ceiling(seq_along(n_bars) / 2))
# the empty cell next to the last panel explains how to read a bar
how_to_read <- ggplot() +
  annotate("text", x = 0, y = 1, hjust = 0, vjust = 1, size = 9.5 * PT, fontface = "bold", colour = hee_ink$primary,
           label = "How to read a bar") +
  annotate("text", x = 0, y = 0.80, hjust = 0, vjust = 1, size = 8 * PT, colour = hee_ink$secondary, lineheight = 1.15,
           label = str_wrap(paste0("15.7x (74): the topic is 15.7 times more common among the publications examining the ",
                                   "function than among all publications, and 74 of the function's publications are in ",
                                   "the topic. Bars use the same scale in every panel."), 46)) +
  scale_x_continuous(limits = c(0, 1), expand = c(0, 0)) + scale_y_continuous(limits = c(0, 1), expand = c(0, 0)) +
  theme_void() + theme(plot.background = element_blank(), plot.margin = margin(4, 6, 8, 24))   # transparent: the label
                                                                       # "15.5x (122)" next door runs into this cell
# the note fills its whole cell (wrap_elements), instead of being aligned to the panels' bar area
p <- wrap_plots(c(panels, list(wrap_elements(full = how_to_read) + theme(plot.background = element_blank()))), ncol = 2, heights = vapply(rows, max, 1L)) +
  plot_annotation(
    title = "Topics most characteristic of each financing function",
    caption = str_wrap(paste0("For each function, the five topics most over-represented, among topics with at least 30 ",
      "of its publications. Topics: clusters of titles and abstracts (sentence embeddings, UMAP, HDBSCAN), fitted on the ",
      "52,322 studies kept by the precision pass, before duplicates were removed and the final cleaning; the counts and ",
      "ratios are computed on the 50,101 publications in the map. HFF dataset of 1 December 2026 (HFF_dec1_clean.csv)."), 112),
    theme = theme(plot.title = element_text(face = "bold", size = 12, colour = hee_ink$primary, margin = margin(b = 6)),
                  plot.caption = element_text(size = 7.5, colour = hee_ink$secondary, hjust = 0, lineheight = 1.25,
                                              margin = margin(t = 8)),
                  plot.background = element_rect(fill = hee_ink$surface, colour = NA), plot.margin = margin(8, 10, 8, 8)))

W <- 160 / 25.4; H <- 240 / 25.4
dir.create(OUT, showWarnings = FALSE)
ggsave(file.path(OUT, paste0(NAME, ".png")), p, width = W, height = H, dpi = 300, device = ragg::agg_png, bg = hee_ink$surface)
ggsave(file.path(OUT, paste0(NAME, ".pdf")), p, width = W, height = H, device = cairo_pdf, bg = hee_ink$surface)
cat("wrote", NAME, "\n")
