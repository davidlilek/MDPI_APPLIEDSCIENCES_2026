# Before running script always set the work directory to top-level of the repository.
#setwd(".")
library(stringr)

source("~/restex/restex_spectra_analysis/src/util/02_data_prep_load_CSV_Handheld.R")
source("~/restex/restex_spectra_analysis/src/util/03_data_prep_limit_spectra.R")
source("~/restex/restex_spectra_analysis/src/util/04_data_prep_baseline_correction.R")

input_path <- "~/restex/data_mul/Handheld Alle Proben_April_2025_MULfürFH.csv"                     
output_path <- "~/restex/restex_spectra_analysis/spectra_clean_handheld.csv"
type <- "nir"

spectra_df_full <- load_csv(input_path)
#spectra_df_clean <- clean_up_spectra(spectra_df_full, type, remove_waterband = FALSE)


spectra_df_clean <- fix_cotton_content(spectra_df_full)

save_csv(spectra_df_clean, output_path)


