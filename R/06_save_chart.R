# 06_save_chart.R
# Saves the main chart as an image for the README.
# Reads data/processed/effects.csv, so run R/02_measure_effects.R first.

setwd("report")            # run from the project folder
source("common.R")
ggsave("effects.png", chart_effects(), width = 6.5, height = 2.3, dpi = 200, bg = "white")
setwd("..")
