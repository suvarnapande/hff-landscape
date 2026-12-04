# hf_fig2_income_panels_ab_soft_v3.R -- v3 (4 December 2026) of hf_fig2_income_panels_ab_soft_v2.R (unchanged): panel b
# comes from hf_topics_income_sundial_soft_a4_v3.R (panel a's income colours; drug coverage and HTA marked by a dot).
# Writes fig2_income_panels_ab_{stacked,landscape,onepage}_soft_v3.png/.pdf. Header of v2:
# hf_fig2_income_panels_ab_soft_v2.R -- v2 (4 December 2026) of hf_fig2_income_panels_ab_soft.R (unchanged): panel b
# comes from hf_topics_income_sundial_soft_a4_v2.R, and the caption's "a study belongs to one topic" becomes that
# script's note (one topic at most; the share of studies with no topic; shares add up to less than 100%).
# Writes fig2_income_panels_ab_{stacked,landscape,onepage}_soft_v2.png/.pdf. Header of v1:
# hf_fig2_income_panels_ab_soft.R -- TRIAL (4 December 2026): two-panel figure.
#   a = Figure 2's sun dial with spokes split by income group and grey tips (hf_fig2_sundial_income_split_grey_soft_a4.R)
#   b = largest topics by country income group (hf_topics_income_sundial_soft_a4.R)
# Both scripts are run unchanged (their file output is switched off here) and their plots are reused; their captions are
# replaced by one shared caption. Three layouts, because the two dials do not fit one A4 page with 7.5 pt text:
#   _stacked   a above b, full size (160 mm wide, text 7.5 pt or more): too tall for one page
#   _landscape a beside b, drawn at full size, then reduced to fit a landscape A4 text area (247 x 160 mm)
#   _onepage   a above b, drawn at full size, then reduced to fit a portrait A4 text area (160 x 247 mm)
# The reduced versions are scaled as a whole (geometry, text and lines alike) and drawn at print size, so the PDFs stay
# vector; the text size is printed.
# From this folder:  Rscript hf_fig2_income_panels_ab_soft_v3.R [output folder, default soft_palette]
# Writes fig2_income_panels_ab_{stacked,landscape,onepage}_soft.png (300 dpi) and .pdf; refuses to
# overwrite. No API calls. Needs the hsf repository next to hff-landscape (as the two dial scripts do).
suppressPackageStartupMessages({ library(ggplot2); library(patchwork); library(grid); library(stringr) })
args <- commandArgs(TRUE)
OUT <- if (length(args)) args[1] else "soft_palette"
STEM <- "fig2_income_panels_ab"
LAYOUTS <- c("stacked", "landscape", "onepage")
for (l in LAYOUTS) if (file.exists(file.path(OUT, paste0(STEM, "_", l, "_soft_v3.png")))) stop("refusing to overwrite ", l)

# ---- run the two dial scripts without letting them write files -------------------------------------------------------
run_dial <- function(script) {
  e <- new.env(parent = globalenv())
  e$commandArgs <- function(...) file.path(tempdir(), "panels_unused")   # their output folder: never written to
  e$ggsave <- function(...) invisible(NULL)
  sys.source(script, envir = e, chdir = FALSE)
  e
}
A <- run_dial("hf_fig2_sundial_income_split_grey_soft_a4.R")
B <- run_dial("hf_topics_income_sundial_soft_a4_v3.R")
ink <- get("hee_ink", envir = A)   # the palette is sourced into the global environment

# ---- one caption for both panels ---------------------------------------------------------------------------------------
fn <- unique(rbind(data.frame(s = A$fnote$short_label, f = A$fnote$full_name),
                   data.frame(s = B$fnote$short_label, f = B$fnote$topic)))
fn <- fn[order(fn$s), ]
shown <- c(A$lift$short_label, A$flab$short_label, B$top$short_label)
ab <- A$ABBR[vapply(names(A$ABBR), function(k) any(str_detect(shown, paste0("\\b", k, "\\b"))), TRUE)]
CV <- A$COVER
CAPTION <- paste0(
  "a: for each function, the five topics most over-represented, among topics with at least 30 of its publications; ",
  "* topic among the top five of two functions. Colours: single-country publications by the World Bank income group ",
  "of their country in their publication year, the United States apart; ",
  sprintf("%.0f%% of the publications in the spokes (%.0f%% to %.0f%% per spoke). Several countries: %.0f%%. ",
          100 * sum(CV$n_single) / sum(CV$n), 100 * min(CV$cov), 100 * max(CV$cov), 100 * sum(CV$n_multi) / sum(CV$n)),
  "No country or income group: the rest. b: single-country studies with an income group, coloured as in a. ", B$TOPIC_NOTE,
  " Topics: clusters of titles and abstracts (sentence embeddings, UMAP, HDBSCAN), fitted on the 52,322 ",
  "studies kept by the precision pass, before duplicates were removed and the final cleaning; counts and ratios are ",
  "computed on the 50,101 publications in the map. HFF dataset of 1 December 2026 (HFF_dec1_clean_v2_20261204.csv; ",
  "b's numbers from hf_oct_draft_numbers_dec1_20261204.csv). Topic names are shortened; in full: ",
  paste0("'", fn$s, "' = ", fn$f, collapse = "; "), ". Abbreviations: ",
  paste(names(ab), ab, sep = ", ", collapse = "; "), ".")

pa <- A$p + labs(title = "a   Topics most characteristic of each financing function", caption = NULL)
pb <- B$p + labs(title = "b   Largest topics by country income group", caption = NULL)
cap_theme <- theme(plot.caption = element_text(size = 7.5, colour = ink$secondary, hjust = 0, lineheight = 1.25,
                                               margin = margin(t = 4)),
                   plot.caption.position = "plot",
                   plot.background = element_rect(fill = ink$surface, colour = NA),
                   plot.margin = margin(0, A$SIDE / 25.4 * 72, 6, A$SIDE / 25.4 * 72))
dialA <- A$YT - A$YB; dialB <- B$YT - B$YB
cat(sprintf("dial heights: a %.0f mm, b %.0f mm\n", dialA, dialB))

# ---- reduction: every absolute size times f (text, line widths, margins, legend keys, label padding). The dials are
# drawn in data units on a fixed-aspect panel, so they shrink with the panel; the whole figure is then f times as big.
scale_units <- function(x, f) { y <- x * f; if (!identical(class(y), class(x))) class(y) <- class(x); y }
scale_theme <- function(th, f) {
  rep <- list()
  for (n in names(th)) {
    el <- th[[n]]
    if (inherits(el, "element_text")) {
      a <- list()
      if (is.numeric(el$size) && !inherits(el$size, "rel")) a$size <- el$size * f
      if (inherits(el$margin, "unit")) a$margin <- scale_units(el$margin, f)
      if (length(a)) rep[[n]] <- do.call(element_text, a)
    } else if (inherits(el, "element_line") || inherits(el, "element_rect")) {
      if (is.numeric(el$linewidth) && !inherits(el$linewidth, "rel"))
        rep[[n]] <- do.call(if (inherits(el, "element_line")) element_line else element_rect, list(linewidth = el$linewidth * f))
    } else if (inherits(el, "unit")) rep[[n]] <- scale_units(el, f)
  }
  do.call(theme, rep)
}
scale_plot <- function(p, f) {
  p$layers <- lapply(p$layers, function(l) {
    l2 <- ggproto(NULL, l)   # a child layer, so the full-size plot is left as it was
    ap <- l$aes_params
    for (k in intersect(names(ap), c("size", "linewidth"))) ap[[k]] <- ap[[k]] * f
    l2$aes_params <- ap
    gp <- l$geom_params
    if (inherits(gp$label.padding, "unit")) gp$label.padding <- gp$label.padding * f
    l2$geom_params <- gp
    l2
  })
  p + scale_theme(p$theme, f)
}
build <- function(f, layout) {
  a <- if (f == 1) pa else scale_plot(pa, f)
  b <- if (f == 1) pb else scale_plot(pb, f)
  ct <- if (f == 1) cap_theme else cap_theme + scale_theme(cap_theme, f)
  if (layout == "side") (a | b) + plot_layout(widths = c(1, 1)) +
    plot_annotation(caption = str_wrap(CAPTION, 245), theme = ct)
  else (a / b) + plot_layout(heights = c(dialA, dialB)) +
    plot_annotation(caption = str_wrap(CAPTION, 112), theme = ct)
}

# ---- writers ---------------------------------------------------------------------------------------------------------
# design size Wd x Hd (mm) at 7.5 pt; printed and written at f times that size
write_fig <- function(layout, kind, Wd, Hd, f = 1) {
  p <- build(f, kind)
  name <- file.path(OUT, paste0(STEM, "_", layout, "_soft_v3"))
  dir.create(OUT, showWarnings = FALSE)
  ggsave(paste0(name, ".png"), p, width = Wd * f, height = Hd * f, units = "mm", dpi = 300, device = ragg::agg_png,
         bg = ink$surface)
  ggsave(paste0(name, ".pdf"), p, width = Wd * f, height = Hd * f, units = "mm", device = cairo_pdf, bg = ink$surface)
  cat(sprintf("wrote %s_%s_soft_v3: %.0f x %.0f mm, text %.1f pt and up\n", STEM, layout, Wd * f, Hd * f, 7.5 * f))
}

# design heights: dials plus titles, subtitles, legend and the shared caption
H_STACK <- dialA + dialB + 134
write_fig("stacked", "stack", 160, H_STACK)
H_SIDE <- max(dialA + 52, dialB + 40) + 19
write_fig("landscape", "side", 320, H_SIDE, f = min(247 / 320, 160 / H_SIDE))
write_fig("onepage", "stack", 160, H_STACK, f = 247 / H_STACK)
