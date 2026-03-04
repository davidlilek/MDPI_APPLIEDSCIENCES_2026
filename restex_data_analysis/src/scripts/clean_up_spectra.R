# Before running script always set the work directory to top-level of the repository.
#setwd(".")
library(stringr)

source("~/restex/restex_spectra_analysis/src/util/02_data_prep_load_CSV.R")
source("~/restex/restex_spectra_analysis/src/util/03_data_prep_limit_spectra.R")
source("~/restex/restex_spectra_analysis/src/util/04_data_prep_baseline_correction.R")

#input_path <- "~/restex/data_mul/Handheld Alle Proben_April_2025_MULfürFH.csv"                     
input_path <- "~/restex/restex_spectra_analysis/input_data/spectra_all.csv"
output_path <- "~/restex/restex_spectra_analysis/input_data/input_data_for_algorithms/cleaned_data/spectra_clean_bruker_mpa.csv"
type <- "nir"

spectra_df_full <- load_csv(input_path)
spectra_df_clean <- clean_up_spectra(spectra_df_full, type, remove_waterband = FALSE)

## Filter as needed (cotton content, date etc)
# spectra_df_clean <- spectra_df_clean %>% filter(!(reference.cotton == 17) & 
#                                                 !(reference.cotton == 39.47 & reference.measuring_date == 250122) &
#                                                   !(reference.cotton == 30 & reference.specimen == 3)&
#                                                   !(reference.cotton == 50 & reference.specimen > 5))



#spectra_df_clean$reference.pet <- as.numeric(spectra_df_clean$reference.pet)
#spectra_df_clean$reference.cotton <- as.numeric(spectra_df_clean$reference.cotton)

spectra_df_clean <- fix_cotton_content(spectra_df_clean)

save_csv(spectra_df_clean, output_path)



