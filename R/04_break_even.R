# 04_break_even.R
# Question: How much could each email cost and still pay for itself?
#
# The data has no margin or email cost, so nothing here says that a campaign made
# money. Instead:
#
#   highest cost per email = margin x extra spend per customer
#
# "Margin" is the share of each extra dollar of sales left after the cost of the
# goods and any other cost that rises with sales. The range below is a set of
# what-if values, not an estimate of this retailer's margin.
#
# Each answer is given twice: for the estimated effect, and for the lower end of its
# 95% interval, which is the cautious figure.
#
# Reads data/processed/effects.csv, so run R/02_measure_effects.R first.
# Writes data/processed/break_even.csv.

margins <- seq(0.10, 0.70, by = 0.10)

effects <- read.csv("data/processed/effects.csv")   # run from the project folder
spend <- effects[effects$measure == "spend_per_customer", ]
stopifnot(nrow(spend) == 3, all(spend$lower_95 > 0))

# For the first two rows, this is the highest cost per email. For men's vs women's, it
# is the most extra that a men's email could cost and still be the better choice.
break_even <- merge(spend[c("comparison", "difference", "lower_95")],
                    data.frame(margin = margins), by = NULL)
break_even$highest_cost          <- break_even$margin * break_even$difference
break_even$highest_cost_cautious <- break_even$margin * break_even$lower_95
break_even$meaning <- ifelse(break_even$comparison == "Men's email vs women's email",
                             "Extra cost of a men's email over a women's email",
                             "Cost per email")
names(break_even)[2:3] <- c("extra_spend", "extra_spend_cautious")
break_even <- break_even[order(match(break_even$comparison, spend$comparison), break_even$margin), ]
write.csv(break_even, "data/processed/break_even.csv", row.names = FALSE)

show <- function(column) {
  wide <- sapply(spend$comparison, function(x) break_even[[column]][break_even$comparison == x])
  data.frame(margin = paste0(100 * margins, "%"), round(wide, 3), check.names = FALSE)
}
options(width = 160)
cat("Highest cost, using the estimated effect ($)\n");  print(show("highest_cost"), row.names = FALSE)
cat("\nHighest cost, using the lower end of the 95% interval ($)\n")
print(show("highest_cost_cautious"), row.names = FALSE)
