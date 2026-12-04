# hf_fig2_sundial_income_split_grey_soft_a4.R -- TRIAL (4 December 2026): versioned copy of
# hf_fig2_sundial_income_split_soft_a4.R (unchanged). Difference: the split is over ALL the spoke's publications, so
# two grey segments at the tip show the ones that cannot be placed in a group: several countries (mid grey) and no
# country named or no income group (light grey). The coloured part of each spoke is then its single-country share.
# Function arcs are drawn in a darker grey so they do not read as a segment. Header of the copied script:
# hf_fig2_sundial_income_split_soft_a4.R -- TRIAL (4 December 2026): Figure 2's sun dial with each spoke split by
# where its studies are. Versioned copy of hf_fig2_sundial_soft_a4.R (unchanged); differences:
#   - dataset: hsf/projects/hff/data/HFF_dec1_clean_v2_20261204.csv (the hsf repository must sit next to
#     hff-landscape); the Figure 2 checks below must still pass on it;
#   - each spoke is divided along its length in proportion to the United States, other high income and low and middle
#     income, among the function's single-country publications in the topic with an income group. The groups are
#     those of hsf/projects/hff/scripts/hf_oct_draft_numbers_dec1_clean_20261204.R: n_countries == 1,
#     income_group_pubyear_clean (World Bank group in the publication year), the United States apart;
#   - function arcs are grey (colour now means income); the wedges are named by their bold spokes, as before.
# Lineage of the copied header:
# hf_fig2_sundial_soft_a4.R -- HF paper Figure 2 as a sun dial (circular bar chart), soft palette, A4 text width
# (4 December 2026). Reply to the comment "Consider a sun dial figure?" on fig2_topics_function_soft_a4.png.
# Same data, rules and checks as hf_fig2_soft_a4.R (the five most over-represented topics of each function, among
# topics with at least 30 of its publications); only the drawing differs:
#   - one wedge per function, in the order of the functions (F1-F8, then cash transfers and vouchers), named by a
#     bold spoke at the start of the wedge; one spoke per topic, longest first, clockwise;
#   - spoke length = ratio on a LOG scale (rings at 1x, 2x, 5x, 10x), drawn from the 1x ring, so 0.9x points inward;
#   - short topic names from fig2_sundial_short_labels.csv (edit the short_label column there, then rerun);
#     a topic among the top five of two functions is marked with an asterisk;
#   - geometry is in millimetres at print size: 160 mm wide, text 7.5 pt or more.
#   - v2 (4 December 2026): the caption gives the full name of every topic marked "yes" in the label file's footnote
#     column, and spells out the abbreviations the labels use. v1 (no footnote) is soft_palette/..._a4.png.
# From this folder:  Rscript hf_fig2_sundial_income_split_grey_soft_a4.R [output folder, default soft_palette]
# Writes fig2_topics_function_sundial_income_split_grey_soft_a4.png (300 dpi) and .pdf; refuses to overwrite. No API calls.
MAIN <- "../1 main figures - Oct 19 set redrawn"
source(file.path(MAIN, "theme_hee_soft.R"))
suppressPackageStartupMessages({ library(dplyr); library(readr); library(stringr) })

args <- commandArgs(TRUE)
OUT <- if (length(args)) args[1] else "soft_palette"
NAME <- "fig2_topics_function_sundial_income_split_grey_soft_a4"
if (file.exists(file.path(OUT, paste0(NAME, ".png")))) stop("refusing to overwrite ", NAME)
check <- function(x, expected, what) if (!isTRUE(all.equal(x, expected))) stop(what, ": got ", paste(x, collapse = ", "), ", expected ", paste(expected, collapse = ", "))
PT <- 1 / .pt   # geom_text sizes are in mm; this turns points into them

# ---- data (as hf_fig2_soft_a4.R) ------------------------------------------------------------------------------------
FUNC <- c(F1 = "Revenue raising", F2 = "Pooling", F3 = "Purchasing", F4 = "Benefits decisions",
          F5 = "Public financial management", F6 = "Capital investment: infrastructure",
          F7 = "Capital investment: other inputs", F8 = "Supply-chain financing", CTV = "Cash transfers and vouchers")
SRC <- "../../../../hsf/projects/hff/data/HFF_dec1_clean_v2_20261204.csv"
if (!file.exists(SRC)) stop("dataset not found: ", SRC, " (the hsf repository must sit next to hff-landscape)")
d <- read_csv(SRC, col_types = cols(.default = "c"), na = character(), show_col_types = FALSE)
check(nrow(d), 50101L, "HFF Dec 1 clean v2 rows")
# income groups as hf_oct_draft_numbers_dec1_clean_20261204.R (single-country studies, United States apart)
GRP <- c(US = "United States", OHI = "Other high income", LMI = "Low and middle income")
inc <- d |> filter(n_countries == "1", income_group_pubyear_clean != "") |>
  transmute(record_id, grp = case_when(country_iso3_single == "USA" ~ "US",
                                       income_group_pubyear_clean == "High income" ~ "OHI", TRUE ~ "LMI"))
check(as.integer(table(factor(inc$grp, names(GRP)))), c(16213L, 11011L, 14211L), "single-country studies per group")
# every other publication: several countries, or no country named / no income group
GRP <- c(GRP, MULTI = "Several countries", NONE = "No country or income group")
inc <- d |> transmute(record_id, nc = suppressWarnings(as.integer(n_countries))) |>
  left_join(inc, by = "record_id") |>
  mutate(grp = case_when(!is.na(grp) ~ grp, !is.na(nc) & nc > 1 ~ "MULTI", TRUE ~ "NONE")) |> select(-nc)
check(as.integer(table(factor(inc$grp, names(GRP)))), c(16213L, 11011L, 14211L, 1424L, 7242L), "publications per group")
v <- strsplit(d$functions_v55, ";", fixed = TRUE)
fn <- tibble(record_id = rep(d$record_id, lengths(v)), code = trimws(unlist(v))) |>
  filter(code %in% names(FUNC)) |> distinct() |> mutate(label = unname(FUNC[code]))
tp <- tibble(record_id = d$record_id, topic_id = d$topic_cluster_id, topic = d$topic_cluster_label) |>
  filter(topic_id != "", topic_id != "-1")
ft <- inner_join(fn, tp, by = "record_id")
lift <- ft |> count(code, label, topic_id, topic, name = "n") |>
  left_join(count(ft, label, name = "n_f"), by = "label") |> left_join(count(tp, topic_id, name = "n_all"), by = "topic_id") |>
  mutate(lift = (n / n_f) / (n_all / nrow(tp))) |> filter(n >= 30) |>
  group_by(label) |> slice_max(lift, n = 5, with_ties = FALSE) |> ungroup()
chk <- function(f, t, l, n) { r <- lift[lift$label == f & lift$topic == t, ]; check(c(round(r$lift, 1), r$n), c(l, n), paste(f, t)) }
chk("Purchasing", "Accountable care organisations", 3.5, 212)
chk("Cash transfers and vouchers", "Financing maternal care: free care, vouchers and incentives", 14.4, 328)
chk("Capital investment: other inputs", "Drug coverage and HTA", 0.9, 56)
check(nrow(lift), 43L, "bars")

# where each bar's studies are: shares of all its publications (US / other high income / L&MIC / several / none)
split <- ft |> semi_join(lift, by = c("code", "topic_id")) |> inner_join(inc, by = "record_id") |>
  count(code, topic_id, grp) |> group_by(code, topic_id) |> mutate(n_bar = sum(n), s = n / n_bar) |> ungroup()
cover <- split |> group_by(code, topic_id) |>
  summarise(n_bar = first(n_bar), n_single = sum(n[grp %in% c("US", "OHI", "LMI")]),
            n_multi = sum(n[grp == "MULTI"]), .groups = "drop") |>
  right_join(select(lift, code, topic_id, n), by = c("code", "topic_id")) |> mutate(cov = n_single / n)
check(cover$n_bar, cover$n, "every publication of a bar is in one group")
cat(sprintf("several countries: %d of %d bar publications (%.1f%%); per bar %.0f%% to %.0f%%\n",
            sum(cover$n_multi), sum(cover$n), 100 * sum(cover$n_multi) / sum(cover$n),
            100 * min(cover$n_multi / cover$n), 100 * max(cover$n_multi / cover$n)))
cat(sprintf("single-country with income group: %d of %d bar publications (%.0f%%); per bar %.0f%% to %.0f%%\n",
            sum(cover$n_single, na.rm = TRUE), sum(cover$n), 100 * sum(cover$n_single, na.rm = TRUE) / sum(cover$n),
            100 * min(cover$cov), 100 * max(cover$cov)))
if (any(is.na(cover$n_single))) stop("a bar has no single-country studies")
COVER <- cover

# ---- short labels ---------------------------------------------------------------------------------------------------
lab <- read_csv("fig2_sundial_short_labels.csv", col_types = cols(.default = "c"), show_col_types = FALSE)
tlab <- filter(lab, kind == "topic"); flab <- filter(lab, kind == "function")
miss <- setdiff(lift$topic_id, tlab$id); if (length(miss)) stop("no short label for topic ", paste(miss, collapse = ", "))
bad <- lift |> distinct(topic_id, topic) |> inner_join(tlab, by = c(topic_id = "id")) |> filter(topic != full_name)
if (nrow(bad)) stop("label file names a topic differently: ", paste(bad$topic, collapse = "; "))
check(sort(flab$id), sort(names(FUNC)), "function ids in label file")
lift <- lift |> left_join(select(tlab, id, short_label), by = c(topic_id = "id")) |>
  add_count(topic_id, name = "n_functions") |>
  mutate(short = paste0(short_label, if_else(n_functions > 1, "*", "")),
         text = paste0(short, "  ", formatC(lift, format = "f", digits = 1), "x (", format(n, big.mark = ",", trim = TRUE), ")"))
check(sum(lift$n_functions > 1), 10L, "bars for topics shared by two functions")

# footnote: full names of the topics whose short name drops part of the topic, and the abbreviations on the figure
fnote <- tlab |> filter(id %in% lift$topic_id, coalesce(footnote, "") == "yes") |> arrange(short_label)
ABBR <- c(ACA = "Affordable Care Act", ACOs = "accountable care organisations", CHIP = "Children's Health Insurance Program",
          DRGs = "diagnosis-related groups", GP = "general practice", HTA = "health technology assessment",
          mgmt = "management", P4P = "pay for performance", PPPs = "public-private partnerships",
          PrEP = "pre-exposure prophylaxis", TB = "tuberculosis", UHC = "universal health coverage", US = "United States")
abbr_note <- function(shown) {
  a <- ABBR[vapply(names(ABBR), function(k) any(str_detect(shown, paste0("\\b", k, "\\b"))), TRUE)]
  paste0("Abbreviations: ", paste(names(a), a, sep = ", ", collapse = "; "), ".")
}
SHORT_NOTE <- paste0("Topic names are shortened; in full: ",
                     paste0("'", fnote$short_label, "' = ", fnote$full_name, collapse = "; "), ". ",
                     abbr_note(c(lift$short_label, flab$short_label)))

# ---- layout (millimetres at print size) -------------------------------------------------------------------------------
R1 <- 16      # radius of the 1x ring
K  <- 5.8     # millimetres per doubling of the ratio
rad <- function(x) R1 + K * log2(x)
FS <- 7.5     # topic label size, pt
FH <- 8       # function name size, pt
PAD <- 1.3    # gap between a spoke's end and its label
SIDE <- 4     # side margin, mm
HALF <- 80 - SIDE   # half the panel width, mm

slots <- bind_rows(
  tibble(kind = "axis", code = NA_character_),
  bind_rows(lapply(names(FUNC), function(f) bind_rows(
    tibble(kind = c("gap", "function"), code = f),
    lift |> filter(code == f) |> arrange(desc(lift)) |> mutate(kind = "topic"))))
) |> mutate(i = row_number(),   # widths in topic slots: the gap before a function name keeps the name with its own bars
             w = case_when(kind == "axis" ~ 2.4, kind == "gap" ~ 0.9, kind == "function" ~ 1.5, TRUE ~ 1),
             pos = cumsum(w) - w / 2)
STEP <- 360 / sum(slots$w)   # degrees per topic slot
mm_w <- function(s, size, bold = FALSE) systemfonts::string_width(s, family = "sans", size = size, res = 72, bold = bold) * 25.4 / 72
slots <- slots |> left_join(select(flab, id, fname = short_label), by = c(code = "id")) |>
  mutate(r0 = case_when(kind == "topic" ~ pmax(rad(lift), R1) + PAD, TRUE ~ R1 + 0.6),   # where the text starts
         len = case_when(kind == "topic" ~ mm_w(coalesce(text, ""), FS), kind == "function" ~ mm_w(coalesce(fname, ""), FH, TRUE), TRUE ~ 0))
# turn the dial so the longest spokes and labels point up and down, where the page has room: the smallest
# half-width wins (degrees clockwise from 12 o'clock)
half_width <- function(off) max(abs((slots$r0 + slots$len) * sinpi((off + slots$pos * STEP) / 180)))
OFFSETS <- seq(0, 359.5, by = 0.5)
OFFSET <- OFFSETS[which.min(vapply(OFFSETS, half_width, 1))]
cat(sprintf("dial turned by %.1f degrees\n", OFFSET))
slots <- slots |> mutate(theta = (OFFSET + pos * STEP) %% 360, left = theta > 180 + 1e-9)
cols <- unname(hee_cat[c("blue", "aqua", "yellow", "orange", "violet", "green", "magenta", "blue", "aqua")])
names(cols) <- names(FUNC)

xy <- function(r, th) list(x = r * sinpi(th / 180), y = r * cospi(th / 180))
sector <- function(r0, r1, th, w, id) {
  a <- seq(th - w / 2, th + w / 2, length.out = 12)
  p <- xy(c(rep(r0, 12), rep(r1, 12)), c(a, rev(a)))
  tibble(id = id, x = p$x, y = p$y)
}
bars <- slots |> filter(kind == "topic")
# each spoke divided along its length: United States from the 1x ring, then other high income, L&MICs, several
# countries and none
poly <- bind_rows(lapply(seq_len(nrow(bars)), function(k) {
  s <- split |> filter(code == bars$code[k], topic_id == bars$topic_id[k])
  s <- s$s[match(names(GRP), s$grp)]; s[is.na(s)] <- 0
  r <- R1 + (rad(bars$lift[k]) - R1) * c(0, cumsum(s))
  bind_rows(lapply(seq_along(GRP), function(j) if (s[j] > 0)
    sector(r[j], r[j + 1], bars$theta[k], STEP * 0.74, paste(k, j)) |> mutate(code = names(GRP)[j])))
}))
INC_COL <- c(US = hee_seq[12], OHI = hee_cat[["blue"]], LMI = hee_cat[["orange"]], MULTI = hee_neutral, NONE = "#E2E3E8")
# a coloured arc inside the 1x ring under each wedge, from its name to its last bar, ties the name to its bars
arcs <- slots |> filter(kind %in% c("function", "topic")) |> group_by(code) |>
  summarise(a0 = (OFFSET + (min(pos) - 0.5) * STEP), a1 = (OFFSET + (max(pos) + 0.4) * STEP), .groups = "drop")
arcpoly <- bind_rows(lapply(seq_len(nrow(arcs)), function(k) {
  a <- seq(arcs$a0[k], arcs$a1[k], length.out = 40); p <- xy(c(rep(R1 - 1.6, 40), rep(R1 - 0.5, 40)), c(a, rev(a)))
  tibble(code = arcs$code[k], x = p$x, y = p$y) }))

# text: radial, reading outward on the right half and inward on the left half
txt_pos <- function(df, r) {
  p <- xy(r, df$theta)
  df |> mutate(x = p$x, y = p$y, angle = if_else(left, 270 - theta, 90 - theta), hjust = if_else(left, 1, 0))
}
tl <- txt_pos(bars, bars$r0)
fl <- slots |> filter(kind == "function") |> (\(df) txt_pos(df, df$r0))()
# the text's far end, to size the canvas
e <- with(filter(slots, kind != "axis"), xy(r0 + len, theta))
XL <- max(abs(e$x)) + 1; YT <- max(e$y, rad(10) + 3) + 1; YB <- min(e$y) - 1
cat(sprintf("label extent: x +/-%.1f mm, y %.1f to %.1f mm\n", XL, YB, YT))
if (XL > HALF) warning("labels run past the panel width (", round(XL, 1), " mm from the centre)")

RINGS <- c(1, 2, 5, 10)
ring <- bind_rows(lapply(RINGS, function(k) { a <- seq(0, 360, length.out = 361); p <- xy(rad(k), a); tibble(k = k, x = p$x, y = p$y) }))
ax <- slots |> filter(kind == "axis")
ringlab <- tibble(k = RINGS, label = paste0(RINGS, "x"), x = xy(rad(RINGS), ax$theta)$x, y = xy(rad(RINGS), ax$theta)$y)

p <- ggplot() +
  geom_path(data = ring, aes(x, y, group = k), colour = if_else(ring$k == 1, hee_ink$muted, hee_ink$grid),
            linewidth = if_else(ring$k == 1, 0.35, 0.3)) +
  geom_polygon(data = poly, aes(x, y, group = id, fill = code), colour = NA) +
  geom_polygon(data = arcpoly, aes(x, y, group = code), fill = hee_ink$muted, colour = NA) +
  geom_label(data = ringlab, aes(x, y, label = label), size = FS * PT, colour = hee_ink$muted, fill = hee_ink$surface,
             linewidth = 0, label.padding = unit(0.6, "pt")) +
  geom_text(data = tl, aes(x, y, label = text, angle = angle, hjust = hjust), vjust = 0.5, size = FS * PT,
            colour = hee_ink$secondary) +
  geom_text(data = fl, aes(x, y, label = fname, angle = angle, hjust = hjust), vjust = 0.5, size = FH * PT,
            fontface = "bold", colour = hee_ink$primary) +
  annotate("text", x = 0, y = 0, label = "50,101\npublications", size = 8 * PT, fontface = "bold",
           colour = hee_ink$primary, lineheight = 0.95) +
  scale_fill_manual(values = INC_COL, breaks = names(GRP), labels = unname(GRP), name = NULL,
                    guide = guide_legend(nrow = 2, byrow = TRUE)) +   # income groups, then the greys
  coord_fixed(xlim = c(-HALF, HALF), ylim = c(YB, YT), expand = FALSE, clip = "off") +
  labs(title = "Topics most characteristic of each financing function",
       subtitle = str_wrap(paste0("Each wedge is a financing function and each spoke one of its topics. Spoke length: how ",
         "many times more common the topic is among the publications examining the function than among all ",
         "publications (log scale; rings at 1x, 2x, 5x and 10x). In brackets: the function's publications in the topic. ",
         "Colours divide each spoke in proportion to where those publications are; grey marks the ones about several ",
         "countries or naming none."), 118),
       caption = str_wrap(paste0("For each function, the five topics most over-represented, among topics with at least 30 ",
         "of its publications. *\u00a0Topic among the top five of two functions. Topics: clusters ",
         "of titles and abstracts (sentence embeddings, UMAP, HDBSCAN), fitted on the 52,322 studies kept by the ",
         "precision pass, before duplicates were removed and the final cleaning; the counts and ratios are computed on ",
         "the 50,101 publications in the map. Colours: single-country publications by the World Bank income group of ",
         "their country in their publication year, the United States apart; ",
         sprintf("%.0f%% of the publications in the spokes (%.0f%% to %.0f%% per spoke). Several countries: %.0f%%. ",
                 100 * sum(COVER$n_single) / sum(COVER$n), 100 * min(COVER$cov), 100 * max(COVER$cov),
                 100 * sum(COVER$n_multi) / sum(COVER$n)),
         "No country or income group: the rest. ",
         "HFF dataset of 1 December 2026 (HFF_dec1_clean_v2_20261204.csv). ", SHORT_NOTE), 118)) +
  theme_void(base_family = "sans") +
  theme(plot.title = element_text(face = "bold", size = 12, colour = hee_ink$primary, margin = margin(b = 4)),
        plot.subtitle = element_text(size = 8, colour = hee_ink$secondary, lineheight = 1.2, margin = margin(b = 6)),
        plot.caption = element_text(size = 7.5, colour = hee_ink$secondary, hjust = 0, lineheight = 1.25, margin = margin(t = 6)),
        plot.title.position = "plot", plot.caption.position = "plot",
        legend.position = "top", legend.justification = "left", legend.location = "plot",
        legend.text = element_text(size = 8, colour = hee_ink$secondary), legend.key.size = unit(9, "pt"),
        legend.margin = margin(0, 0, 4, 0),
        plot.background = element_rect(fill = hee_ink$surface, colour = NA),
        plot.margin = margin(8, SIDE / 25.4 * 72, 8, SIDE / 25.4 * 72))   # the panel is 160 - 2 * SIDE mm wide

W <- 160 / 25.4
H <- (YT - YB + 86) / 25.4   # dial plus about 86 mm for title, subtitle, legend, caption (with the footnote) and margins
dir.create(OUT, showWarnings = FALSE)
ggsave(file.path(OUT, paste0(NAME, ".png")), p, width = W, height = H, dpi = 300, device = ragg::agg_png, bg = hee_ink$surface)
ggsave(file.path(OUT, paste0(NAME, ".pdf")), p, width = W, height = H, device = cairo_pdf, bg = hee_ink$surface)
cat(sprintf("wrote %s (%.0f x %.0f mm)\n", NAME, W * 25.4, H * 25.4))

