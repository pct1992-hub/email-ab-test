# 03_test_segments.R
# Question: Do the emails work better for some customers than for others?
#
# Follows section 5 of analysis_plan.md. For each segment type, one joint test asks
# whether the email effects on spend differ between its groups. Holm adjusts across
# the four types. Only a type that passes can support targeting.
#
# Run sql/08_define_segments.sql first.
# Writes data/processed/segments.csv and data/processed/segment_tests.csv.

library(sandwich)
source("R/00_connect.R")   # run from the project folder

con <- connect_db()
data <- dbGetQuery(con, "
  SELECT s.type_order, s.segment_type, s.segment_order, s.segment, a.email_group, o.spend
  FROM customer_segments AS s
  JOIN email_assignments AS a ON a.customer_id = s.customer_id
  JOIN outcomes          AS o ON o.customer_id = s.customer_id
  ORDER BY s.type_order, s.segment_order, s.customer_id
")
from_sql <- dbGetQuery(con, paste(readLines("sql/09_measure_segments.sql"), collapse = "\n"))
dbDisconnect(con)
data$email_group <- relevel(factor(data$email_group), ref = "No E-Mail")
types <- unique(data$segment_type)
stopifnot(length(types) == 4, all(table(data$segment_type) == 64000))

# --- 1. Do the effects differ between groups? One joint test per segment type -------
joint_test <- function(type) {
  rows <- data[data$segment_type == type, ]
  model <- lm(spend ~ email_group * segment, data = rows)
  terms <- grep(":", names(coef(model)), value = TRUE)   # the email-by-segment terms
  b <- coef(model)[terms]
  v <- vcovHC(model, type = "HC2")[terms, terms]
  f <- as.numeric(t(b) %*% solve(v) %*% b) / length(b)
  data.frame(segment_type = type, f_statistic = f, terms_tested = length(b),
             p_value = pf(f, length(b), model$df.residual, lower.tail = FALSE))
}
tests <- do.call(rbind, lapply(types, joint_test))
tests$adjusted_p_value <- p.adjust(tests$p_value, method = "holm")
tests$result <- ifelse(tests$adjusted_p_value < 0.05, "Effects differ", "Inconclusive")

# --- 2. The effect within each segment, with 95% intervals --------------------------
comparisons <- data.frame(
  comparison = c("Men's email vs no email", "Women's email vs no email",
                 "Men's email vs women's email"),
  a = c("Mens E-Mail", "Womens E-Mail", "Mens E-Mail"),
  b = c("No E-Mail", "No E-Mail", "Womens E-Mail")
)
cells <- merge(unique(data[c("type_order", "segment_type", "segment_order", "segment")]),
               comparisons, by = NULL)
effect <- function(i) {
  rows <- data[data$segment_type == cells$segment_type[i] & data$segment == cells$segment[i], ]
  a <- rows$spend[rows$email_group == cells$a[i]]
  b <- rows$spend[rows$email_group == cells$b[i]]
  test <- t.test(a, b)
  data.frame(customers = length(a) + length(b), difference = mean(a) - mean(b),
             lower_95 = test$conf.int[1], upper_95 = test$conf.int[2], p_value = test$p.value)
}
segments <- cbind(cells, do.call(rbind, lapply(seq_len(nrow(cells)), effect)))
segments <- segments[order(segments$type_order, segments$segment_order,
                           match(segments$comparison, comparisons$comparison)), ]

# Only for a type that passed: Holm across all of its within-segment comparisons
segments$adjusted_p_value <- NA
for (type in tests$segment_type[tests$result == "Effects differ"]) {
  rows <- segments$segment_type == type
  segments$adjusted_p_value[rows] <- p.adjust(segments$p_value[rows], method = "holm")
}
segments$planned <- "planned"

# --- 3. SQL and R must agree ---------------------------------------------------------
sql_column <- c("mens_vs_none", "womens_vs_none", "mens_vs_womens")
for (k in 1:3) {
  r_rows <- segments[segments$comparison == comparisons$comparison[k], ]
  s_rows <- from_sql[match(paste(r_rows$segment_type, r_rows$segment),
                           paste(from_sql$segment_type, from_sql$segment)), ]
  stopifnot(max(abs(r_rows$difference - s_rows[[sql_column[k]]])) < 0.00001)
}

dir.create("data/processed", recursive = TRUE, showWarnings = FALSE)
columns <- c("segment_type", "segment", "comparison", "customers", "difference",
             "lower_95", "upper_95", "adjusted_p_value", "planned")
write.csv(segments[columns], "data/processed/segments.csv", row.names = FALSE)
write.csv(tests, "data/processed/segment_tests.csv", row.names = FALSE)

options(width = 180, digits = 3)
print(tests, row.names = FALSE)
cat("\n")
print(segments[columns], row.names = FALSE)
cat("\nSQL and R agree on every segment difference.\n")
