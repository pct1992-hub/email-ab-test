# common.R
# Shared by report.qmd and recommendation.qmd: reads the saved results, formats the
# numbers, and draws the charts. Nothing is recalculated here except the planning
# figures in smallest_detectable() and customers_needed().

library(ggplot2)

read_result <- function(name) {
  read.csv(file.path("..", "data", "processed", paste0(name, ".csv")),
           check.names = FALSE, encoding = "UTF-8")
}

effects       <- read_result("effects")
effect_checks <- read_result("effects_checks")
lower_caps    <- read_result("effects_exploratory")
segments      <- read_result("segments")
segment_tests <- read_result("segment_tests")
break_even    <- read_result("break_even")
quality       <- read_result("data_quality")
sizes         <- read_result("group_sizes")
balance       <- read_result("balance")
joint         <- read_result("joint_balance_test")
spend_all     <- read_result("spend_summary")
labels_check  <- read_result("label_checks")

mens_none   <- "Men's email vs no email"
womens_none <- "Women's email vs no email"
mens_womens <- "Men's email vs women's email"
comparisons <- c(mens_none, womens_none, mens_womens)

effect <- function(comparison, measure = "spend_per_customer") {
  row <- effects[effects$comparison == comparison & effects$measure == measure, ]
  stopifnot(nrow(row) == 1)
  row
}

# ---- Formatting ------------------------------------------------------------------
# Dollar signs are escaped for text and tables, because a pair of them means a formula.

plain_money <- function(x, digits = 2, plus = FALSE) {
  sign <- ifelse(round(x, digits) < 0, "-", ifelse(plus & round(x, digits) > 0, "+", ""))
  paste0(sign, "$", formatC(abs(x), format = "f", digits = digits, big.mark = ","))
}
money   <- function(...) gsub("$", "\\$", plain_money(...), fixed = TRUE)
percent <- function(x, digits = 1) paste0(formatC(100 * x, format = "f", digits = digits), "%")
count   <- function(x) formatC(round(x), format = "d", big.mark = ",")
p_text  <- function(p) ifelse(p < 0.001, "below 0.001", formatC(p, format = "f", digits = 3))
money_range <- function(low, high, ...) paste(money(low, ...), "to", money(high, ...))

# ---- Planning figures (section 6 of the plan) ------------------------------------
# Both assume an 80% chance of detecting a real difference of the stated size.

smallest_detectable <- function(per_group, alpha = 0.05) {
  (qnorm(1 - alpha / 2) + qnorm(0.80)) * spend_all$standard_deviation * sqrt(2 / per_group)
}
customers_needed <- function(difference, alpha = 0.05) {
  2 * ((qnorm(1 - alpha / 2) + qnorm(0.80)) * spend_all$standard_deviation / difference)^2
}

# ---- Charts ----------------------------------------------------------------------

color_mens   <- "#257de0"
color_womens <- "#f47230"
ink          <- "#191919"
ink_light    <- "#666666"

theme_report <- function() {
  theme_minimal(base_size = 11) +
    theme(
      text               = element_text(color = ink),
      axis.text          = element_text(color = ink_light),
      axis.title         = element_text(color = ink_light, size = 10),
      axis.title.x       = element_text(margin = margin(t = 8)),
      axis.title.y       = element_text(margin = margin(r = 8), angle = 90),
      panel.grid.minor   = element_blank(),
      panel.grid.major   = element_line(color = "#e8e8e8", linewidth = 0.3),
      panel.grid.major.y = element_blank(),
      legend.position    = "top",
      legend.justification = "left",
      legend.title       = element_blank(),
      plot.margin        = margin(4, 12, 4, 4)
    )
}
axis_money <- function(x) plain_money(x, plus = TRUE)

chart_effects <- function() {
  d <- effects[effects$measure == "spend_per_customer", ]
  d$comparison <- factor(d$comparison, levels = rev(comparisons))
  ggplot(d, aes(difference, comparison)) +
    geom_vline(xintercept = 0, color = ink_light, linewidth = 0.5) +
    geom_errorbarh(aes(xmin = lower_95, xmax = upper_95, color = comparison),
                   height = 0, linewidth = 0.9) +
    geom_point(aes(color = comparison), size = 3.2) +
    geom_text(aes(label = plain_money(difference, plus = TRUE)), vjust = -1.1,
              size = 3.6, color = ink) +
    scale_color_manual(values = setNames(c(color_mens, color_womens, ink_light), comparisons),
                       guide = "none") +
    scale_x_continuous(labels = axis_money, breaks = seq(0, 1, 0.25)) +
    labs(x = "Difference in spend per customer over two weeks", y = NULL) +
    theme_report() +
    theme(axis.text.y = element_text(color = ink, size = 10.5))
}

chart_segments <- function() {
  d <- segments[segments$comparison %in% c(mens_none, womens_none), ]
  d$segment      <- factor(d$segment, levels = rev(unique(d$segment)))
  d$segment_type <- factor(d$segment_type, levels = unique(d$segment_type))
  d$comparison   <- factor(d$comparison, levels = c(womens_none, mens_none))
  ggplot(d, aes(difference, segment, color = comparison)) +
    geom_vline(xintercept = 0, color = ink_light, linewidth = 0.5) +
    geom_errorbarh(aes(xmin = lower_95, xmax = upper_95), height = 0, linewidth = 0.8,
                   position = position_dodge(width = 0.55)) +
    geom_point(size = 2.4, position = position_dodge(width = 0.55)) +
    facet_grid(rows = vars(segment_type), scales = "free_y", space = "free_y", switch = "y") +
    scale_color_manual(values = setNames(c(color_mens, color_womens), c(mens_none, womens_none)),
                       breaks = c(mens_none, womens_none)) +
    scale_x_continuous(labels = axis_money) +
    labs(x = "Difference in spend per customer over two weeks", y = NULL) +
    theme_report() +
    theme(strip.placement   = "outside",
          strip.text.y.left = element_text(angle = 0, hjust = 0, face = "bold", color = ink),
          axis.text.y       = element_text(color = ink),
          panel.spacing.y   = unit(10, "pt"))
}

chart_break_even <- function() {
  d <- break_even[break_even$comparison %in% c(mens_none, womens_none), ]
  end <- d[d$margin == max(d$margin), ]
  end$label <- sub(" vs no email", "", end$comparison)
  ggplot(d, aes(margin, highest_cost, color = comparison, fill = comparison)) +
    geom_ribbon(aes(ymin = highest_cost_cautious, ymax = highest_cost), alpha = 0.18, color = NA) +
    geom_line(linewidth = 0.9) +
    geom_text(data = end, aes(label = label), hjust = 0, nudge_x = 0.01, size = 3.6, color = ink) +
    scale_color_manual(values = setNames(c(color_mens, color_womens), c(mens_none, womens_none)),
                       guide = "none") +
    scale_fill_manual(values = setNames(c(color_mens, color_womens), c(mens_none, womens_none)),
                      guide = "none") +
    scale_x_continuous(labels = function(x) paste0(round(100 * x), "%"),
                       breaks = seq(0.1, 0.7, 0.1), expand = expansion(mult = c(0.02, 0.28))) +
    scale_y_continuous(labels = function(x) plain_money(x), limits = c(0, NA)) +
    labs(x = "Margin on each extra dollar of sales", y = "Highest cost per email") +
    theme_report() +
    theme(panel.grid.major.y = element_line(color = "#e8e8e8", linewidth = 0.3),
          panel.grid.major.x = element_blank())
}
