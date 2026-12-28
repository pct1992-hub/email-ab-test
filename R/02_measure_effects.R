# 02_measure_effects.R
# Question: Did either email change spending, and did one beat the other?
#
# Follows sections 2 to 4 of analysis_plan.md. The Welch t-test on spend, after the
# Holm adjustment, decides each result. Everything else is a check on that result
# or supporting evidence.
#
# Writes data/processed/effects.csv and data/processed/effects_checks.csv.

library(sandwich)
source("R/00_connect.R")   # run from the project folder

con <- connect_db()
customers <- dbGetQuery(con, "
  SELECT a.email_group, c.recency, c.history, c.mens, c.womens, c.zip_code,
         c.newbie, c.channel, o.visit, o.conversion, o.spend
  FROM customers AS c
  JOIN email_assignments AS a ON a.customer_id = c.customer_id
  JOIN outcomes          AS o ON o.customer_id = c.customer_id
  ORDER BY c.customer_id
")
from_sql <- dbGetQuery(con, paste(readLines("sql/07_measure_effects.sql"), collapse = "\n"))
dbDisconnect(con)
stopifnot(nrow(customers) == 64000)

comparisons <- data.frame(
  comparison = c("Men's email vs no email", "Women's email vs no email",
                 "Men's email vs women's email"),
  a = c("Mens E-Mail", "Womens E-Mail", "Mens E-Mail"),
  b = c("No E-Mail", "No E-Mail", "Womens E-Mail")
)
values_for <- function(column, group) customers[[column]][customers$email_group == group]

# --- 1. The deciding test: Welch t-test on spend -----------------------------------
welch_row <- function(i, column) {
  a <- values_for(column, comparisons$a[i])
  b <- values_for(column, comparisons$b[i])
  test <- t.test(a, b)   # Welch is R's default
  data.frame(comparison = comparisons$comparison[i],
             first_group_average = mean(a), second_group_average = mean(b),
             difference = mean(a) - mean(b),
             lower_95 = test$conf.int[1], upper_95 = test$conf.int[2],
             p_value = test$p.value)
}
spend <- do.call(rbind, lapply(1:3, welch_row, column = "spend"))
spend$measure <- "spend_per_customer"

# --- 2. Supporting evidence: visit and conversion rates ----------------------------
rate_row <- function(i, column) {
  a <- values_for(column, comparisons$a[i])
  b <- values_for(column, comparisons$b[i])
  test <- prop.test(c(sum(a), sum(b)), c(length(a), length(b)), correct = FALSE)
  data.frame(comparison = comparisons$comparison[i],
             first_group_average = mean(a), second_group_average = mean(b),
             difference = mean(a) - mean(b),
             lower_95 = test$conf.int[1], upper_95 = test$conf.int[2],
             p_value = test$p.value)
}
visits <- do.call(rbind, lapply(1:3, rate_row, column = "visit"))
visits$measure <- "visit_rate"
conversions <- do.call(rbind, lapply(1:3, rate_row, column = "conversion"))
conversions$measure <- "conversion_rate"

# Holm is applied within each measure, across its three comparisons
adjust <- function(rows) {
  rows$adjusted_p_value <- p.adjust(rows$p_value, method = "holm")
  rows$result <- ifelse(rows$adjusted_p_value >= 0.05, "Inconclusive",
                        ifelse(rows$difference > 0, "Clear, higher", "Clear, lower"))
  rows
}
effects <- rbind(adjust(spend), adjust(visits), adjust(conversions))
effects$role <- ifelse(effects$measure == "spend_per_customer", "main", "supporting")

# --- 3. Checks on the spend result --------------------------------------------------
# Bootstrap: redraw each group from itself 10,000 times and see how the averages move
set.seed(20261227)
groups <- c("No E-Mail", "Mens E-Mail", "Womens E-Mail")
resampled <- sapply(groups, function(g) {
  x <- values_for("spend", g)
  replicate(10000, mean(x[sample.int(length(x), replace = TRUE)]))
})
boot_row <- function(i) {
  difference <- resampled[, comparisons$a[i]] - resampled[, comparisons$b[i]]
  data.frame(check = "bootstrap", comparison = comparisons$comparison[i],
             difference = spend$difference[i],
             lower_95 = unname(quantile(difference, 0.025)),
             upper_95 = unname(quantile(difference, 0.975)))
}

# Regression: adjust for everything known before the email, robust standard errors
adjusted_row <- function(i) {
  customers$group <- relevel(factor(customers$email_group), ref = comparisons$b[i])
  model <- lm(spend ~ group + recency + history + mens + womens + zip_code + newbie +
                channel, data = customers)
  term <- paste0("group", comparisons$a[i])
  estimate <- unname(coef(model)[term])
  error <- sqrt(vcovHC(model, type = "HC2")[term, term])
  margin <- qt(0.975, model$df.residual) * error
  data.frame(check = "adjusted_regression", comparison = comparisons$comparison[i],
             difference = estimate, lower_95 = estimate - margin,
             upper_95 = estimate + margin)
}

# Cap: limit very large orders to the 99th percentile of buyers' spend
cap <- unname(quantile(customers$spend[customers$spend > 0], 0.99))
customers$capped_spend <- pmin(customers$spend, cap)
capped_row <- function(i) {
  row <- welch_row(i, "capped_spend")
  data.frame(check = "capped_spend", row[c("comparison", "difference", "lower_95", "upper_95")])
}

checks <- rbind(do.call(rbind, lapply(1:3, boot_row)),
                do.call(rbind, lapply(1:3, adjusted_row)),
                do.call(rbind, lapply(1:3, capped_row)))

# Does each check agree with the Welch 95% interval about whether zero is included?
welch <- spend[match(checks$comparison, spend$comparison), ]
includes_zero <- function(lower, upper) lower <= 0 & upper >= 0
checks$agrees_about_zero <- includes_zero(checks$lower_95, checks$upper_95) ==
  includes_zero(welch$lower_95, welch$upper_95)

# For the bootstrap only: how far does either end move, as a share of Welch's width?
width <- welch$upper_95 - welch$lower_95
moved <- pmax(abs(checks$lower_95 - welch$lower_95), abs(checks$upper_95 - welch$upper_95)) / width
checks$largest_move <- ifelse(checks$check == "bootstrap", moved, NA)

# --- Exploratory, not in the plan ---------------------------------------------------
# Added after seeing that the planned cap equals the largest spend and so changes
# nothing. Lower caps show whether the largest orders drive the answer.
lower_caps <- do.call(rbind, lapply(c(0.95, 0.90), function(level) {
  lower_cap <- unname(quantile(customers$spend[customers$spend > 0], level))
  customers$capped_spend <<- pmin(customers$spend, lower_cap)
  data.frame(cap_percentile = level, cap = lower_cap,
             do.call(rbind, lapply(1:3, function(i) {
               welch_row(i, "capped_spend")[c("comparison", "difference", "lower_95", "upper_95", "p_value")]
             })))
}))
lower_caps$adjusted_p_value <- ave(lower_caps$p_value, lower_caps$cap_percentile,
                                   FUN = function(p) p.adjust(p, method = "holm"))

# --- 4. SQL and R must agree --------------------------------------------------------
both <- merge(effects, from_sql, by = c("measure", "comparison"), suffixes = c("_r", "_sql"))
stopifnot(nrow(both) == 9,
          max(abs(both$difference_r - both$difference_sql)) < 0.00001,
          max(abs(both$first_group_average_r - both$first_group_average_sql)) < 0.00001)

dir.create("data/processed", recursive = TRUE, showWarnings = FALSE)
columns <- c("role", "measure", "comparison", "first_group_average", "second_group_average",
             "difference", "lower_95", "upper_95", "p_value", "adjusted_p_value", "result")
write.csv(effects[columns], "data/processed/effects.csv", row.names = FALSE)
write.csv(checks, "data/processed/effects_checks.csv", row.names = FALSE)
write.csv(lower_caps, "data/processed/effects_exploratory.csv", row.names = FALSE)

options(width = 200, digits = 4)
print(effects[columns[-1]], row.names = FALSE)
cat(sprintf("\nChecks on spend (cap = $%.2f)\n", cap))
if (cap >= max(customers$spend)) {
  cat("Note: the cap equals the largest spend, so the capped check changes nothing.\n")
}
print(checks, row.names = FALSE)
cat("\nExploratory: spend with lower caps\n")
print(lower_caps, row.names = FALSE)
cat("\nSQL and R agree on all nine differences.\n")
