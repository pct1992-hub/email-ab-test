# 07_dashboard_data.R
# Prepares three small files for the Tableau dashboard. It only selects and labels the
# saved results. Nothing is recalculated.
#
# Reads effects.csv, segments.csv, and segment_tests.csv from data/processed/.
# Writes to dashboard/data/:
#   comparisons.csv  the three spend comparisons
#   emails.csv       each email against no email, for the break-even calculator
#   segments.csv     each email against no email, by segment, with the result of the
#                    test for that segment type

effects  <- read.csv("data/processed/effects.csv")   # run from the project folder
segments <- read.csv("data/processed/segments.csv")
tests    <- read.csv("data/processed/segment_tests.csv")

# Title Case for the labels that head the dashboard's rows and columns
title_case <- function(x) {
  x <- gsub("(^|[ -])([a-z])", "\\1\\U\\2", x, perl = TRUE)
  gsub(" (Or|Vs)\\b", " \\L\\1", x, perl = TRUE)
}

spend <- effects[effects$measure == "spend_per_customer", ]
comparisons <- data.frame(
  sort_order           = seq_len(nrow(spend)),
  comparison           = spend$comparison,
  first_group_average  = spend$first_group_average,
  second_group_average = spend$second_group_average,
  difference           = spend$difference,
  lower_95             = spend$lower_95,
  upper_95             = spend$upper_95,
  adjusted_p_value     = spend$adjusted_p_value,
  result               = spend$result
)

emails <- comparisons[grepl("vs no email", comparisons$comparison),
                      c("sort_order", "comparison", "difference", "lower_95", "upper_95")]
names(emails)[2] <- "email"
emails$email <- sub(" vs no email", "", emails$email)

by_segment <- segments[grepl("vs no email", segments$comparison), ]
test <- tests[match(by_segment$segment_type, tests$segment_type), ]
by_segment <- data.frame(
  sort_order   = match(paste(by_segment$segment_type, by_segment$segment),
                       unique(paste(by_segment$segment_type, by_segment$segment))),
  segment_type = by_segment$segment_type,
  type_result  = sprintf("%s: %s (p = %.2f)", test$segment_type, tolower(test$result),
                         test$adjusted_p_value),
  segment      = by_segment$segment,
  email        = sub(" vs no email", "", by_segment$comparison),
  customers    = by_segment$customers,
  difference   = by_segment$difference,
  lower_95     = by_segment$lower_95,
  upper_95     = by_segment$upper_95,
  planned      = by_segment$planned
)

comparisons$comparison  <- title_case(comparisons$comparison)
emails$email            <- title_case(emails$email)
by_segment$segment_type <- title_case(by_segment$segment_type)
by_segment$segment      <- title_case(by_segment$segment)
by_segment$email        <- title_case(by_segment$email)
by_segment$type_result  <- sub(": i", ": I", title_case(by_segment$type_result))

stopifnot(nrow(comparisons) == 3, nrow(emails) == 2, nrow(by_segment) == 20,
          !anyNA(by_segment))

dir.create("dashboard/data", recursive = TRUE, showWarnings = FALSE)
write.csv(comparisons, "dashboard/data/comparisons.csv", row.names = FALSE)
write.csv(emails,      "dashboard/data/emails.csv",      row.names = FALSE)
write.csv(by_segment,  "dashboard/data/segments.csv",    row.names = FALSE)
cat("Wrote 3 files to dashboard/data/\n")
