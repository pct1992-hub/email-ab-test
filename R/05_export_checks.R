# 05_export_checks.R
# Saves the results of the data checks, so that the report and the dashboard can read
# them without connecting to the database.
#
# Each file is the result of one SQL query, unchanged:
#   data_quality.csv   sql/04_check_data_quality.sql
#   group_sizes.csv    sql/05_check_group_sizes.sql
#   balance.csv        sql/06_check_balance.sql
#   spend_summary.csv  sql/10_describe_spend.sql
#   label_checks.csv   sql/11_check_labels.sql

source("R/00_connect.R")   # run from the project folder

queries <- c(
  data_quality  = "sql/04_check_data_quality.sql",
  group_sizes   = "sql/05_check_group_sizes.sql",
  balance       = "sql/06_check_balance.sql",
  spend_summary = "sql/10_describe_spend.sql",
  label_checks  = "sql/11_check_labels.sql"
)

con <- connect_db()
for (name in names(queries)) {
  sql    <- paste(readLines(queries[[name]], encoding = "UTF-8"), collapse = "\n")
  result <- dbGetQuery(con, sql)
  write.csv(result, file.path("data/processed", paste0(name, ".csv")), row.names = FALSE)
  cat(name, ":", nrow(result), "rows\n")
}
dbDisconnect(con)
