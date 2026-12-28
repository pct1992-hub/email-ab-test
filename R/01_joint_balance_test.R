# 01_joint_balance_test.R
# Question: Taken together, do the characteristics known before the email predict
# which group a customer was put in? If the split was random, they shouldn't.
#
# This compares two models of email group:
#   - one that knows nothing about the customer
#   - one that knows every characteristic recorded before the email
# The likelihood ratio test asks whether the second model does better than chance.
#
# Rule from the analysis plan: a p-value below 0.01 means stop and investigate.
# This script does not read the outcomes table.
# Writes data/processed/joint_balance_test.csv.

library(nnet)
source("R/00_connect.R")   # run from the project folder

con <- connect_db()

customers <- dbGetQuery(con, "
  SELECT a.email_group, c.recency, c.history_segment, c.history, c.mens, c.womens,
         c.zip_code, c.newbie, c.channel
  FROM customers AS c
  JOIN email_assignments AS a ON a.customer_id = c.customer_id
  ORDER BY c.customer_id
")
dbDisconnect(con)

customers$email_group <- relevel(factor(customers$email_group), ref = "No E-Mail")

# Put months and dollars on a common scale so that the model fits reliably
customers$recency <- as.numeric(scale(customers$recency))
customers$history <- as.numeric(scale(customers$history))

knows_nothing <- multinom(email_group ~ 1, data = customers, trace = FALSE)
knows_all <- multinom(
  email_group ~ recency + history + history_segment + mens + womens +
    zip_code + newbie + channel,
  data = customers, trace = FALSE, maxit = 500
)
stopifnot(knows_all$convergence == 0)

chi_square <- deviance(knows_nothing) - deviance(knows_all)
df         <- knows_all$edf - knows_nothing$edf
p_value    <- pchisq(chi_square, df, lower.tail = FALSE)

cat(sprintf("Customers: %d\n", nrow(customers)))
cat(sprintf("Chi-square: %.2f on %d degrees of freedom\n", chi_square, df))
cat(sprintf("p-value: %.3f\n", p_value))
cat(if (p_value < 0.01) "Result: STOP AND INVESTIGATE\n" else "Result: OK\n")

write.csv(
  data.frame(customers = nrow(customers), chi_square = chi_square, degrees_of_freedom = df,
             p_value = p_value),
  "data/processed/joint_balance_test.csv", row.names = FALSE
)
