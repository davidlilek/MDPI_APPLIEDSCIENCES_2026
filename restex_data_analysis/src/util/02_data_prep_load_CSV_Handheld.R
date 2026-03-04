library(dplyr)

load_csv <- function(csv_path) {
  # Load CSV file
  csv_raw <- read.csv(csv_path, header = TRUE, sep = ",", dec=".")
  
  # Extract experiment numbers
  exp_no <- sub("_.*", "", csv_raw[,1])
  unique(exp_no)
  
  # Check for missing values
  print(sum(is.na(csv_raw)))
  
  csv_raw$specimen <- ave(seq_len(nrow(csv_raw)), csv_raw$Method, FUN = function(x) rep(1:(length(x) %/% 5 + as.integer(length(x) %% 5 > 0)), each = 5)[1:length(x)])
  
  columns_to_remove <- c("Measurement","X")
  csv_raw <- dplyr::select(csv_raw, -columns_to_remove)
  names(csv_raw)[1] = paste("sample")
  
  feature_names <- c("pet", "cotton", "specimen", "sample", "spot", "measuring_date")
  feature_col <- which(names(csv_raw) %in% feature_names)
  spectra_raw <- csv_raw[, -feature_col]
  features <- csv_raw[, feature_col]
  # Fix wave number naming
  names(spectra_raw) <- as.numeric(sub("X", "0", names(spectra_raw)))
  # Convert spectra to matrix
  spectra_matrix <- data.matrix(spectra_raw)
  # Create data frame (full spectral area and with outliers)
  spectra_df <- data.frame(reference = features, spectra = spectra_matrix)
  
  return(spectra_df)
}

save_csv <- function(spectra_df, csv_path, digits = 5) {
  df_decimals_truncated <- format(spectra_df, digits)
  write.csv(df_decimals_truncated, file=csv_path)
}

load_saved_csv <- function(csv_path) {
  return(read.csv(csv_path, row.names = 1))
}