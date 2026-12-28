# 00_connect.R
# Opens a connection to the email_ab_test database. The other scripts use this.
#
# Add one line to the .Renviron file in your home folder, then restart R:
#   EMAIL_AB_PASSWORD=your_password
# The password never goes in code, and .gitignore keeps .Renviron off GitHub.

library(DBI)

connect_db <- function() {
  dbConnect(
    RPostgres::Postgres(),
    host     = Sys.getenv("EMAIL_AB_HOST", "localhost"),
    port     = as.integer(Sys.getenv("EMAIL_AB_PORT", "5432")),
    dbname   = Sys.getenv("EMAIL_AB_DB", "email_ab_test"),
    user     = Sys.getenv("EMAIL_AB_USER", "postgres"),
    password = Sys.getenv("EMAIL_AB_PASSWORD")
  )
}
