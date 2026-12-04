# hf_topics_income_sundial_soft_a4_v3.R -- v3 (4 December 2026) of hf_topics_income_sundial_soft_a4_v2.R (unchanged):
#   - group colours as in Figure 2's income-split dial (hf_fig2_sundial_income_split_grey_soft_a4.R): United States dark
#     blue, other high income blue, low and middle income orange. v2 used blue / violet / orange and filled the drug
#     coverage and HTA spokes navy, which read as United States next to that dial;
#   - drug coverage and HTA keeps its group's colour and ends in a navy dot (label navy, as before);
#   - a wider gap before each group name, so a name is not read as part of the wedge before it.
# Writes topics_income_sundial_soft_a4_v3.png/.pdf. Header of v2:
# hf_topics_income_sundial_soft_a4_v2.R -- v2 (4 December 2026) of hf_topics_income_sundial_soft_a4.R (unchanged).
# Only change: the caption's "A study belongs to one topic" becomes "A study belongs to one topic at most; X% of
# single-country studies fit no topic, so a group's shares add up to less than 100%". X is computed from
# hsf/projects/hff/data/HFF_dec1_clean_v2_20261204.csv, which is also used to check that the shares' denominators are
# all of a group's studies (with or without a topic). Writes topics_income_sundial_soft_a4_v2.png/.pdf.
# Header of v1:
# hf_topics_income_sundial_soft_a4.R -- "Topics by income group" as a sun dial, the companion of
# hf_fig2_sundial_soft_a4.R (4 December 2026), soft palette, A4 text width.
#   - one wedge per group of single-country studies (United States, other high income, low and middle income), named
#     by a bold spoke at its start; one spoke per topic, the group's eight largest, largest first, clockwise;
#   - spoke length = share of the group's studies in the topic, LINEAR (rings at 5%, 10%, 15%): plain shares, unlike
#     Figure 2's ratios;
#   - drug coverage and HTA, the only topic among the eight largest of all three groups, is drawn dark in each wedge;
#   - short topic names from fig2_sundial_short_labels.csv (shared with Figure 2), with the same footnote rules.
# The numbers are not recomputed here: they are read from the hsf repository's manuscript numbers file (rows
# "topic|<group>|..."), the source of the paragraph in the HF paper, and checked against that paragraph.
# From this folder:  Rscript hf_topics_income_sundial_soft_a4_v3.R [output folder, default soft_palette]
# Writes topics_income_sundial_soft_a4_v3.png (300 dpi) and .pdf; refuses to overwrite. No API calls.
MAIN <- "../1 main figures - Oct 19 set redrawn"
source(file.path(MAIN, "theme_hee_soft.R"))
suppressPackageStartupMessages({ library(dplyr); library(readr); library(stringr); library(tidyr) })

args <- commandArgs(TRUE)
OUT <- if (length(args)) args[1] else "soft_palette"
NAME <- "topics_income_sundial_soft_a4_v3"
if (file.exists(file.path(OUT, paste0(NAME, ".png")))) stop("refusing to overwrite ", NAME)
check <- function(x, expected, what) if (!isTRUE(all.equal(x, expected))) stop(what, ": got ", paste(x, collapse = ", "), ", expected ", paste(expected, collapse = ", "))
PT <- 1 / .pt

# ---- data: hsf/projects/hee/manuscriptresponses/hf_oct_draft_numbers_dec1_20261204.csv ------------------------------
SRC <- "../../../../hsf/projects/hee/manuscriptresponses/hf_oct_draft_numbers_dec1_20261204.csv"
if (!file.exists(SRC)) stop("numbers file not found: ", SRC, " (the hsf repository must sit next to hff-landscape)")
x <- read_csv(SRC, col_types = cols(.default = "c"), show_col_types = FALSE) |> filter(str_starts(key, "topic\\|"))
GROUPS <- c(US = "United States", OHI = "Other high income", LMI = "Low and middle income")
gn <- x |> filter(str_ends(key, "\\|n")) |> mutate(group = str_split_i(key, fixed("|"), 2), n_group = as.integer(value))
top <- x |> filter(!str_ends(key, "\\|n")) |>
  separate_wider_delim(key, "|", names = c("k", "group", "rank", "field")) |>
  pivot_wider(id_cols = c(group, rank), names_from = field, values_from = value) |>
  transmute(group, rank = as.integer(rank), topic = label, share = 100 * as.numeric(share)) |>
  left_join(select(gn, group, n_group), by = "group") |>
  mutate(code = names(GROUPS)[match(group, GROUPS)])
check(sort(unique(top$group)), sort(unname(GROUPS)), "groups")
check(unname(setNames(gn$n_group, gn$group)[GROUPS]), c(16213L, 11011L, 14211L), "studies per group")
check(nrow(top), 24L, "spokes")
# the paragraph's numbers
chk <- function(g, t, s) check(round(top$share[top$group == g & top$topic == t], 2), s, paste(g, t))
chk("United States", "Provider payment, pay for performance and risk adjustment", 8.70)
chk("United States", "Medicaid coverage and expansion", 6.72)
chk("United States", "Cancer care and insurance", 6.41)
chk("United States", "Affordable Care Act insurance plans", 3.08)
chk("Other high income", "Drug coverage and HTA", 16.74)
chk("Low and middle income", "Medical insurance in China", 13.24)
chk("Low and middle income", "Health insurance in India", 4.48)
chk("Low and middle income", "National health insurance in Indonesia and Thailand", 3.72)
chk("Low and middle income", "National health insurance in Ghana", 3.03)
chk("Low and middle income", "Financing maternal care: free care, vouchers and incentives", 4.83)
chk("United States", "Drug coverage and HTA", 7.23); chk("Low and middle income", "Drug coverage and HTA", 3.57)
in_all <- top |> count(topic) |> filter(n == 3) |> pull(topic)
check(in_all, "Drug coverage and HTA", "topics among the eight largest of all three groups")

# v2: studies with no topic, from the dataset; and every share recomputed with all of the group's studies as denominator
DATA <- "../../../../hsf/projects/hff/data/HFF_dec1_clean_v2_20261204.csv"
if (!file.exists(DATA)) stop("dataset not found: ", DATA)
dd <- read_csv(DATA, col_types = cols(.default = "c"), na = character(), show_col_types = FALSE) |>
  filter(n_countries == "1", income_group_pubyear_clean != "") |>
  mutate(group = case_when(country_iso3_single == "USA" ~ "United States",
                           income_group_pubyear_clean == "High income" ~ "Other high income", TRUE ~ "Low and middle income"),
         no_topic = topic_cluster_id %in% c("", "-1"))
check(nrow(dd), 41435L, "single-country studies in the dataset")
re <- dd |> filter(!no_topic) |> count(group, topic = topic_cluster_label) |>
  left_join(count(dd, group, name = "n_all"), by = "group") |> mutate(share_all = 100 * n / n_all)
cmp <- inner_join(top, re, by = c("group", "topic"))
check(nrow(cmp), nrow(top), "spokes found in the dataset")
check(round(cmp$share_all, 2), round(cmp$share, 2), "shares, all of a group's studies as denominator")
check(sum(dd$no_topic), 10733L, "single-country studies with no topic")
TOPIC_NOTE <- sprintf(paste0("A study belongs to one topic at most; %.0f%% of single-country studies fit no topic, so a ",
                             "group's shares add up to less than 100%%."), 100 * mean(dd$no_topic))
cat(TOPIC_NOTE, "\n")

# ---- short labels ---------------------------------------------------------------------------------------------------
tlab <- read_csv("fig2_sundial_short_labels.csv", col_types = cols(.default = "c"), show_col_types = FALSE) |> filter(kind == "topic")
miss <- setdiff(top$topic, tlab$full_name); if (length(miss)) stop("no short label for: ", paste(miss, collapse = "; "))
top <- top |> left_join(select(tlab, full_name, short_label, footnote), by = c(topic = "full_name")) |>
  mutate(hi = topic %in% in_all, text = paste0(short_label, "  ", formatC(share, format = "f", digits = 1), "%"))
fnote <- top |> filter(coalesce(footnote, "") == "yes") |> distinct(short_label, topic) |> arrange(short_label)
ABBR <- c(ACA = "Affordable Care Act", ACOs = "accountable care organisations", CHIP = "Children's Health Insurance Program",
          DRGs = "diagnosis-related groups", GP = "general practice", HTA = "health technology assessment",
          P4P = "pay for performance", PPPs = "public-private partnerships", PrEP = "pre-exposure prophylaxis",
          TB = "tuberculosis", UHC = "universal health coverage")
a <- ABBR[vapply(names(ABBR), function(k) any(str_detect(top$short_label, paste0("\\b", k, "\\b"))), TRUE)]
SHORT_NOTE <- paste0("Topic names are shortened",
                     if (nrow(fnote)) paste0("; in full: ", paste0("'", fnote$short_label, "' = ", fnote$topic, collapse = "; ")) else "",
                     ". Abbreviations: ", paste(names(a), a, sep = ", ", collapse = "; "), ".")

# ---- layout (millimetres at print size; as hf_fig2_sundial_soft_a4.R) --------------------------------------------------
R1 <- 16      # radius of the 0% ring
K  <- 2.1     # millimetres per percentage point
rad <- function(s) R1 + K * s
FS <- 7.5; FH <- 8; PAD <- 1.3
SIDE <- 4; HALF <- 80 - SIDE
gname <- c(US = "United States", OHI = "Other high income", LMI = "Low and middle income")
gname <- paste0(gname, " (", format(setNames(gn$n_group, gn$group)[GROUPS], big.mark = ","), ")")
names(gname) <- names(GROUPS)

slots <- bind_rows(
  tibble(kind = "axis", code = NA_character_),
  bind_rows(lapply(names(GROUPS), function(g) bind_rows(
    tibble(kind = c("gap", "function"), code = g),
    top |> filter(code == g) |> arrange(rank) |> mutate(kind = "topic"))))
) |> mutate(w = case_when(kind == "axis" ~ 2.4, kind == "gap" ~ 1.6, kind == "function" ~ 1.5, TRUE ~ 1),
            pos = cumsum(w) - w / 2, fname = if_else(kind == "function", unname(gname[code]), NA_character_))
STEP <- 360 / sum(slots$w)
mm_w <- function(s, size, bold = FALSE) systemfonts::string_width(s, family = "sans", size = size, res = 72, bold = bold) * 25.4 / 72
slots <- slots |>
  mutate(r0 = case_when(kind == "topic" ~ rad(share) + PAD, TRUE ~ R1 + 0.6),
         len = case_when(kind == "topic" ~ mm_w(coalesce(text, ""), FS),
                         kind == "function" ~ mm_w(coalesce(fname, ""), FH, TRUE), TRUE ~ 0))
half_width <- function(off) max(abs((slots$r0 + slots$len) * sinpi((off + slots$pos * STEP) / 180)))
OFFSETS <- seq(0, 359.5, by = 0.5)
OFFSET <- OFFSETS[which.min(vapply(OFFSETS, half_width, 1))]
cat(sprintf("dial turned by %.1f degrees\n", OFFSET))
slots <- slots |> mutate(theta = (OFFSET + pos * STEP) %% 360, left = theta > 180 + 1e-9)
cols <- c(US = hee_seq[12], OHI = hee_cat[["blue"]], LMI = hee_cat[["orange"]])   # as the income-split dial
HI_DOT <- hee_ink$primary   # drug coverage and HTA: a dot beyond the spoke's end

xy <- function(r, th) list(x = r * sinpi(th / 180), y = r * cospi(th / 180))
sector <- function(r0, r1, th, w) { a <- seq(th - w / 2, th + w / 2, length.out = 12); p <- xy(c(rep(r0, 12), rep(r1, 12)), c(a, rev(a))); tibble(x = p$x, y = p$y) }
bars <- slots |> filter(kind == "topic")
poly <- bind_rows(lapply(seq_len(nrow(bars)), function(k)
  sector(R1, rad(bars$share[k]), bars$theta[k], STEP * 0.62) |> mutate(id = k, fill = bars$code[k])))
dots <- bars |> filter(hi) |> (\(df) { p <- xy(rad(df$share) + 0.75, df$theta); tibble(x = p$x, y = p$y) })()
check(nrow(dots), 3L, "drug coverage and HTA dots")
PAD_HI <- 2.2   # the label of a dotted spoke starts after its dot
bars <- bars |> mutate(r0 = if_else(hi, rad(share) + PAD_HI, r0))
slots <- slots |> mutate(r0 = if_else(kind == "topic" & coalesce(hi, FALSE), rad(share) + PAD_HI, r0))
arcs <- slots |> filter(kind %in% c("function", "topic")) |> group_by(code) |>
  summarise(a0 = OFFSET + (min(pos) - 0.5) * STEP, a1 = OFFSET + (max(pos) + 0.4) * STEP, .groups = "drop")
arcpoly <- bind_rows(lapply(seq_len(nrow(arcs)), function(k) {
  a <- seq(arcs$a0[k], arcs$a1[k], length.out = 40); p <- xy(c(rep(R1 - 1.6, 40), rep(R1 - 0.5, 40)), c(a, rev(a)))
  tibble(fill = arcs$code[k], x = p$x, y = p$y) }))
txt_pos <- function(df, r) { p <- xy(r, df$theta)
  df |> mutate(x = p$x, y = p$y, angle = if_else(left, 270 - theta, 90 - theta), hjust = if_else(left, 1, 0)) }
tl <- txt_pos(bars, bars$r0)
fl <- slots |> filter(kind == "function") |> (\(df) txt_pos(df, df$r0))()
RINGS <- c(5, 10, 15)
e <- with(filter(slots, kind != "axis"), xy(r0 + len, theta))
XL <- max(abs(e$x)) + 1; YT <- max(e$y, rad(max(RINGS)) + 3) + 1; YB <- min(e$y, -rad(max(RINGS)) - 3) - 1
cat(sprintf("label extent: x +/-%.1f mm, y %.1f to %.1f mm\n", XL, YB, YT))
if (XL > HALF) warning("labels run past the panel width (", round(XL, 1), " mm from the centre)")
ring <- bind_rows(lapply(c(0, RINGS), function(k) { a <- seq(0, 360, length.out = 361); p <- xy(rad(k), a); tibble(k = k, x = p$x, y = p$y) }))
ax <- slots |> filter(kind == "axis")
ringlab <- tibble(label = paste0(RINGS, "%"), x = xy(rad(RINGS), ax$theta)$x, y = xy(rad(RINGS), ax$theta)$y)

p <- ggplot() +
  geom_path(data = ring, aes(x, y, group = k), colour = if_else(ring$k == 0, hee_ink$muted, hee_ink$grid),
            linewidth = if_else(ring$k == 0, 0.35, 0.3)) +
  geom_polygon(data = poly, aes(x, y, group = id, fill = fill), colour = NA) +
  geom_polygon(data = arcpoly, aes(x, y, group = fill, fill = fill), colour = NA) +
  geom_point(data = dots, aes(x, y), shape = 16, size = 1.3, colour = HI_DOT) +
  geom_label(data = ringlab, aes(x, y, label = label), size = FS * PT, colour = hee_ink$muted, fill = hee_ink$surface,
             linewidth = 0, label.padding = unit(0.6, "pt")) +
  geom_text(data = filter(tl, !hi), aes(x, y, label = text, angle = angle, hjust = hjust), vjust = 0.5, size = FS * PT,
            colour = hee_ink$secondary) +
  geom_text(data = filter(tl, hi), aes(x, y, label = text, angle = angle, hjust = hjust), vjust = 0.5, size = FS * PT,
            colour = hee_ink$primary) +   # navy, not bold: bold is for the group names
  geom_text(data = fl, aes(x, y, label = fname, angle = angle, hjust = hjust), vjust = 0.5, size = FH * PT,
            fontface = "bold", colour = hee_ink$primary) +
  annotate("text", x = 0, y = 0, label = paste0(format(sum(gn$n_group), big.mark = ","), "\nsingle-country\nstudies"),
           size = 7.5 * PT, fontface = "bold", colour = hee_ink$primary, lineheight = 0.95) +
  scale_fill_manual(values = cols, guide = "none") +
  coord_fixed(xlim = c(-HALF, HALF), ylim = c(YB, YT), expand = FALSE, clip = "off") +
  labs(title = "Largest topics by country income group",
       subtitle = str_wrap(paste0("Each wedge is a group of single-country studies (studies in brackets) and each spoke one ",
         "of the group's eight largest topics. Spoke length: the share of the group's studies in the topic (rings at 5%, ",
         "10% and 15%). Spokes ending in a dot: drug coverage and HTA, the only topic among the eight largest in all three ",
         "groups."), 118),
       caption = str_wrap(paste0("Single-country studies with an income group. ", TOPIC_NOTE, " Topics: ",
         "clusters of titles and abstracts (sentence embeddings, UMAP, HDBSCAN). HFF dataset of 1 December 2026; numbers ",
         "from hf_oct_draft_numbers_dec1_20261204.csv. ", SHORT_NOTE), 112)) +
  theme_void(base_family = "sans") +
  theme(plot.title = element_text(face = "bold", size = 12, colour = hee_ink$primary, margin = margin(b = 4)),
        plot.subtitle = element_text(size = 8, colour = hee_ink$secondary, lineheight = 1.2, margin = margin(b = 6)),
        plot.caption = element_text(size = 7.5, colour = hee_ink$secondary, hjust = 0, lineheight = 1.25, margin = margin(t = 6)),
        plot.title.position = "plot", plot.caption.position = "plot",
        plot.background = element_rect(fill = hee_ink$surface, colour = NA),
        plot.margin = margin(8, SIDE / 25.4 * 72, 8, SIDE / 25.4 * 72))

W <- 160 / 25.4
H <- (YT - YB + 50) / 25.4   # dial plus about 50 mm for title, subtitle, caption and margins
dir.create(OUT, showWarnings = FALSE)
ggsave(file.path(OUT, paste0(NAME, ".png")), p, width = W, height = H, dpi = 300, device = ragg::agg_png, bg = hee_ink$surface)
ggsave(file.path(OUT, paste0(NAME, ".pdf")), p, width = W, height = H, device = cairo_pdf, bg = hee_ink$surface)
cat(sprintf("wrote %s (%.0f x %.0f mm)\n", NAME, W * 25.4, H * 25.4))
