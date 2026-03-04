library(dplyr)
library(stringr)

folder_path <- "/proj/restex/restex_spectra_analysis/input_data/Quantifizierung FH csv"
csv_files <- list.files(path = folder_path, pattern = "\\.csv$", full.names = TRUE)

means_list <- list()

# Loop over all files and calculate column means
for (file in csv_files) {
  csv_data <- read.csv(file, header = TRUE, sep = ",")
  csv_data <- na.omit(csv_data)
  col_means <- colMeans(csv_data)
  means_list[[file]] <- col_means
}

# Combine all means into a data frame
final_df <- do.call(rbind, means_list)

# Check for missing values
print(sum(is.na(final_df)))

# Remove X from the column names
colnames(final_df) <- as.character(sub("X", "spectra.", colnames(final_df)))

# Extract the sample names
file_names <- basename(csv_files)
short_names <- sub(".csv", "", file_names)
final_df <- cbind(reference.sample = short_names, final_df)
rownames(final_df) <- NULL
final_df <- as.data.frame(final_df)

# Split into sample and specimen columns 
final_df_sample_specimen <- str_split_fixed(final_df$reference.sample, "_", 2)
final_df$reference.sample <- final_df_sample_specimen[,1]
final_df$reference.specimen <- final_df_sample_specimen[,2]

# Add the cotton ratios
cotton_path <- "/proj/restex/restex_spectra_analysis/input_data/new_cotton_ratios.csv"
cotton_ratios <- read.csv(cotton_path, header = TRUE, sep = ",", dec=".")

# cotton_ratios_agg = cotton_ratios %>%
#   dplyr::group_by(reference.sample) %>%
#   dplyr::summarise(
#     reference.ratio = mean(reference.ratio),
#     .groups = 'drop' 
#   )

# Join the cotton ratios
final_df$reference.cotton <- as.numeric(50)
final_df$reference.specimen <- as.numeric(final_df$reference.specimen)

joined_df <- left_join(final_df, cotton_ratios, by=c("reference.sample", "reference.specimen"))
joined_df$reference.cotton <- ifelse(
  joined_df$reference.sample %in% c("RW", "RN", "R1", "R2", "R3", "R4", "R5", "R6", "R7"),
  joined_df$reference.cotton,
  joined_df$reference.ratio
)
joined_df <- joined_df %>% dplyr::select (-c("reference.ratio","reference.weight","reference.cottonweight"))

sensorstand_final <- joined_df %>%
  dplyr::select(reference.cotton, reference.specimen,  everything())

csv_path<- "/proj/restex/restex_spectra_analysis/input_data/Sensorstand_mean.csv"
save_csv <- function(spectra_df, csv_path, digits = 5) {
  df_decimals_truncated <- format(spectra_df, digits)
  write.csv(df_decimals_truncated, file=csv_path)
}

save_csv(sensorstand_final, csv_path, digits = 5)
