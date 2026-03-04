library(dplyr)
library(stringr)

clean_up_spectra <- function(spectra_df, type = "nir", remove_waterband = FALSE) {
  reference <- spectra_df %>% dplyr::select(starts_with("reference"))
  spectra <- spectra_df %>% dplyr::select(starts_with("spectra"))

  wavenumbers <- as.numeric(sub("spectra\\.", "", colnames(spectra)))
  # Limit spectral area
  if (type == "nir") {
    columns_to_keep <- (wavenumbers >= 3787.81 & wavenumbers <= 7876.49)
  } else if (type == "mir") {
    columns_to_keep <- (wavenumbers >= 1801.44478 & wavenumbers <= 2798.60426)
  } else {
    stop(str_glue("Type {type} is not supported"))
  }
  if (remove_waterband) {
    if (type == "nir") {
      water_band <- (wavenumbers >= 4798.40825 & wavenumbers <= 5396.28066)
    } else if (type == "mir") {
      water_band <- (wavenumbers >= 1600.85564 & wavenumbers <= 1651.00293)
    }
    columns_to_keep <- columns_to_keep & !water_band
  }
  filtered_spectra <- spectra[, columns_to_keep]
  # Recreate data frame
  clean_df <- data.frame(reference, filtered_spectra)
  return(clean_df)
}

fix_cotton_content_old <- function(spectra_df_clean) {
  cotton_frame <- data.frame(
    samples = c("RN", "RW","R1", "R2","R3", "R4","R5", "R6","R7", 
                115, 124, 114, 110, 58, 117, 76, 116, 129, 106,
                138, 78, 82, 81, 80, 77, 88,
                121, 118, 66, 120, 68),
    cotton = c(50, 50, 50, 50, 50, 50, 50, 50, 50,
               45.71, 45.11, 44.62, 44.07, 43.31, 42.76, 42.28, 41.79, 41.14, 40.58,
               40.89, 40.40, 39.45, 37.50, 38.29, 37.09, 37.63,
               41.03, 40.99, 40.69, 40.60, 39.47
               )
  )
  print(cotton_frame)
  spectra_df_clean$reference.cotton <- spectra_df_clean$reference.sample
  
  for (i in seq_len(nrow(cotton_frame))) {
    samples <- cotton_frame[i, ]$samples
    cotton <- cotton_frame[i, ]$cotton
    selected_rows <- which(spectra_df_clean$reference.cotton == samples)
    spectra_df_clean$reference.cotton[selected_rows] <- cotton
    #spectra_df_clean$reference.pet[selected_rows] <- 100 - cotton
    msg <- str_glue("{length(selected_rows)} rows with cotton content {samples} were changed to {cotton}") 
    print(msg)
  }
  return(spectra_df_clean)
}

fix_cotton_content <- function(spectra_df_clean) {
  new_cotton_dir <- "~/restex/restex_spectra_analysis/input_data/new_cotton_ratios.csv"
  new_cotton <- read.csv(new_cotton_dir, header = TRUE, sep = ",")
  
  spectra_df_clean$reference.cotton <- 50
  
  joined_df <- left_join(spectra_df_clean, new_cotton, by=c("reference.sample","reference.specimen"))
  joined_df$reference.cotton <- ifelse(
    joined_df$reference.sample %in% c("RW", "RN", "R1", "R2", "R3", "R4", "R5", "R6", "R7"),
    joined_df$reference.cotton,
    joined_df$reference.ratio
  )
  spectra_df_clean <- joined_df %>% dplyr::select (-c("reference.weight","reference.cottonweight","reference.ratio"))
  return(spectra_df_clean)
}