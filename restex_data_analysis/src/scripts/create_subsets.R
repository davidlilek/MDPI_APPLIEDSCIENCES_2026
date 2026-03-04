# Before running script always set the work directory to top-level of the repository.
#setwd(".")
library(stringr)
library(dplyr)

source("~/restex/restex_spectra_analysis/src/util/02_data_prep_load_CSV.R")
source("~/restex/restex_spectra_analysis/src/util/03_data_prep_limit_spectra.R")

input_path <- "~/restex/restex_spectra_analysis/input_data/input_data_for_algorithms/cleaned_data/Sensorstand_mean.csv"

spectra_df_full <- read.csv(input_path, header = TRUE, sep = ",", dec = ".", row.names = 1)

### Enzyme Samples
sample_set <- c("RW", 115, 124, 114, 110, 58, 117, 76, 116, 129, 106)
#feature_col <- which(spectra_df_full$reference.sample %in% sample_set)
spectra_df_1 <- spectra_df_full[spectra_df_full$reference.sample %in% sample_set, ]

### Enzyme&Alkali Samples
sample_set <- c("R1", "R2", "R3", "R4", "R5", "R6", "R7", 138, 78, 82, 81, 80, 77, 88)
#feature_col <- which(spectra_df_full$reference.sample %in% sample_set)
spectra_df_2 <- spectra_df_full[spectra_df_full$reference.sample %in% sample_set, ]

### Enzyme Type Samples
sample_set <- c(121, 118, 66, 120, 68)
#feature_col <- which(spectra_df_full$reference.sample %in% sample_set)
spectra_df_3 <- spectra_df_full[spectra_df_full$reference.sample %in% sample_set, ]

spectra_df_3 <- spectra_df_3 %>%
  mutate(reference.enzyme_type = case_when(
    reference.sample == 121 ~ 1,
    reference.sample == 118 ~ 2,
    reference.sample == 66  ~ 3,
    reference.sample == 120 ~ 4,
    reference.sample == 68 ~ 5
  ))

output_path1 <- "~/restex/restex_spectra_analysis/input_data/input_data_for_algorithms/cleaned_subsets/Sensorstand/enzyme_samples.csv"
save_csv(spectra_df_1, output_path1)

output_path2 <- "~/restex/restex_spectra_analysis/input_data/input_data_for_algorithms/cleaned_subsets/Sensorstand/enzyme_alkali_samples.csv"
save_csv(spectra_df_2, output_path2)

output_path3 <- "~/restex/restex_spectra_analysis/input_data/input_data_for_algorithms/cleaned_subsets/Sensorstand/enzyme_type_samples.csv"
save_csv(spectra_df_3, output_path3)



