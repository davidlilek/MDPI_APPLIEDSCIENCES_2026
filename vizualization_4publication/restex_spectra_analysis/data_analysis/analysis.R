
Packages <- c("tidyverse","glue","tidyr","dplyr","prospectr","RColorBrewer","baseline", "plotly", "ggplot2", "ggiraph")

for (p in Packages) {
  library(p, character.only = TRUE)
}


work_dir <- "~/restex/data_mul/Sensorstand csv-files"
csv_file1 <- file.path(work_dir, "RN_1_E.csv")
csv_file2 <- file.path(work_dir, "RW_1_E.csv")

Data_Raw1 <- read.csv(csv_file1, header = TRUE, sep = ",", dec=",")
Data_Raw2 <- read.csv(csv_file2, header = TRUE, sep = ",", dec=",")

Data_Raw1$sample <- "RN"
Data_Raw2$sample <- "RW"
Data_Raw <- rbind(Data_Raw1, Data_Raw2)
step_size <- floor(nrow(Data_Raw) / 60000)
downsampled_df <- Data_Raw[seq(1, nrow(Data_Raw), by = step_size), ]
rm(Data_Raw1)
rm(Data_Raw2)
rm(Data_Raw)
sample <- downsampled_df$sample


data_filtered2 <- downsampled_df[1:220]

# Wavenumber filtering
wavenumbers <- as.numeric(sub("X", "", colnames(data_filtered2)))
#columns_to_keep <- (wavenumbers >= 3787.81 & wavenumbers <= 7876.49)
filtered_spectra <- data_filtered2 #[, columns_to_keep]
wavenumbers_filtered <- as.numeric(sub("X", "", colnames(filtered_spectra)))


## Pretreatment Parameters
p = 3

## Savitzky-Golay
### m=differentiation order, p= polynomial order, w= window size
m = 0
p = 3
w =21


## Select Pretreatment
pretreatment.detrendsnv <- function(spectra_df, p = 3)
{
  wavenumbers_detrend <- as.numeric(sub("X", "", colnames(spectra_df)))
  spectra_detrend <- prospectr::detrend(spectra_df, wav = wavenumbers_detrend, p = 3)
  spectra_SNV <- standardNormalVariate(spectra_detrend)
  return(spectra_SNV)
}

pretreatment.fillpeaks <- function(spectra_df, lambda_fp = 1, hwi_fp = 10 , it_fp = 6, int_fp = 200)
{
  spectra_fillpeaks <- baseline.fillPeaks(spectra = spectra_df, 
                                          lambda = lambda_fp,        # 2nd derivative penalty for primary smoothing
                                          hwi = hwi_fp,           # Half width of local windows
                                          it = it_fp,            # Number of iterations in suppression loop
                                          int = int_fp)         # Number of buckets to divide spectra into
  corrected_spectra <- spectra_fillpeaks$corrected
  return(corrected_spectra)
}
pretreatment.snvsavgol <- function(spectra_df, m = 1, p = 3, w =21)
{
  spectra_SNV <- standardNormalVariate(spectra_df)
  spectra_SG <- savitzkyGolay(spectra_SNV, m , p , w )
  # m=differentiation order, p= polynomial order, w= window size
  return(spectra_SG)
}



# ## Dynamic Plotting with Plotly
# plotly.spectra <- function(spectra, sample, plt_title = "Spectra Plot") {
#   wavenumbers <- as.numeric(sub("X", "", colnames(filtered_spectra)))
#   
#   filtered_spectra <- filtered_spectra %>%
#     mutate(SampleID = row_number(),
#            SampleGroup = sample)
#   
#   # Long format
#   spectra_long <- filtered_spectra %>%
#     pivot_longer(
#       cols = starts_with("X"),
#       names_to = "Wavenumber",
#       values_to = "Absorbance"
#     ) %>%
#     mutate(Wavenumber = as.numeric(sub("X", "", Wavenumber)))
#   
#   # Unique groups and palette
#   unique_groups <- unique(spectra_long$SampleGroup)
#   n_colors <- length(unique_groups)
#   color_palette <- brewer.pal(n_colors, "Set1")
#   
#   # Initialize plot
#   fig <- plot_ly()
#   
#   for (grp in unique_groups) {
#     df_group <- spectra_long %>% filter(SampleGroup == grp)
#     sample_ids <- unique(df_group$SampleID)
#     
#     for (i in seq_along(sample_ids)) {
#       df_sample <- df_group %>% filter(SampleID == sample_ids[i])
#       
#       fig <- fig %>% add_trace(
#         data = df_sample,
#         x = ~Wavenumber,
#         y = ~Absorbance,
#         type = 'scatter',
#         mode = 'lines',
#         line = list(width = 1,
#                     color = color_palette[match(grp, unique_groups)]),
#         name = grp,
#         showlegend = (i == 1),  # Only one legend entry per group
#         opacity = 0.5,
#         hoverinfo = 'text',
#         text = paste0("Wavenumber: ", df_sample$Wavenumber,
#                       "<br>Absorbance: ", round(df_sample$Absorbance, 4),
#                       "<br>Group: ", grp)
#       )
#     }
#   }
#   
#   fig <- fig %>%
#     layout(
#       title = list(text = paste0(plt_title, "<br><sup>Wavenumber range: ", max(wavenumbers), " – ", min(wavenumbers), " 1/cm</sup>")),
#       xaxis = list(title = "Wavenumber [1/cm]", autorange = "reversed"),
#       yaxis = list(title = "Absorbance [-]"),
#       legend = list(title = list(text = "Sample Group")),
#       plot_bgcolor = 'rgba(240,240,240,0.95)'
#     )
#   
#   fig
# }
# 
# start.time <- Sys.time()
# #wavenumbers_to_plot <- as.numeric(sub("X", "", colnames(filtered_spectra)))
# sample <- downsampled_df$sample
# plotly.spectra(filtered_spectra, sample, plt_title=" Limited Spectra ")
# end.time <- Sys.time()
# time.taken <- end.time - start.time
# print(time.taken)

# pretreated_spectra_detrend_snv <- pretreatment.detrendsnv(filtered_spectra, p=3)
# plotly.spectra(pretreated_spectra_detrend_snv, sample, plt_title= "Detrend - SNV ")
# 
# pretreated_spectra_fillpeaks <- pretreatment.fillpeaks(filtered_spectra)
# plotly.spectra(pretreated_spectra_fillpeaks, sample, plt_title= "Fillpeaks ")
# 
# pretreated_spectra_snv_savgol <- pretreatment.snvsavgol(filtered_spectra)
# plotly.spectra(pretreated_spectra_snv_savgol, sample, plt_title= "SNV-SavGol 1st Deriv ")




plot.spectra.ggiraph <- function(spectra, sample, title = "Spectra Plot") {

  # Extract wavenumbers
  x_vals <- as.numeric(sub("X", "", colnames(spectra)))
  colnames(spectra) <- x_vals
  
  # Add identifiers
  spectra$SampleID <- seq_len(nrow(spectra))
  spectra$SampleGroup <- sample
  
  # Pivot longer
  spectra_long <- spectra %>%
    pivot_longer(
      cols = -c(SampleID, SampleGroup),
      names_to = "Wavenumber",
      values_to = "Absorbance"
    ) %>%
    mutate(
      Wavenumber = as.numeric(Wavenumber),
      tooltip = paste0("Sample: ", SampleGroup, 
                       "<br>Wavenumber: ", Wavenumber, 
                       "<br>Absorbance: ", round(Absorbance, 4))
    )
  
  # Color palette
  unique_sample <- unique(sample)
  color_palette <- if (length(unique_sample) < 3) {
    c("red", "blue")[1:length(unique_sample)]
  } else {
    brewer.pal(min(length(unique_sample), 11), "Set1")
  }
  
  color_map <- setNames(color_palette, unique_sample)
  
  # Plot with ggiraph
  gg <- ggplot(spectra_long, aes(x = Wavenumber, y = Absorbance, group = SampleID, color = SampleGroup)) +
    geom_line_interactive(aes(tooltip = tooltip), alpha = 0.4, linewidth = 0.7) +
    scale_color_manual(values = color_map) +
    scale_x_reverse() +
    labs(
      title = paste0(title, " (", max(x_vals), "–", min(x_vals), " 1/cm)"),
      x = "Wavenumber [1/cm]",
      y = "Absorbance [-]",
      color = "Sample"
    ) +
    theme_minimal(base_family = "sans") +
    theme(
      plot.title = element_text(size = 14, face = "bold"),
      legend.position = "right"
    )
  
  girafe(ggobj = gg, width_svg = 8, height_svg = 4)
}

start.time <- Sys.time()
#plot.spectra.ggiraph(filtered_spectra, sample = downsampled_df$sample, title = "Interactive Spectra")
end.time <- Sys.time()
time.taken <- end.time - start.time
print(time.taken)



pretreated_spectra_detrend_snv <- pretreatment.detrendsnv(filtered_spectra, p=3)
start.time <- Sys.time()
plot.spectra.ggiraph(df_detrend_snv, sample = downsampled_df$sample, title= "Detrend - SNV ")
end.time <- Sys.time()
time.taken <- end.time - start.time
print(time.taken)

pretreated_spectra_fillpeaks <- pretreatment.fillpeaks(filtered_spectra)
plot.spectra.ggiraph(pretreated_spectra_fillpeaks, sample = downsampled_df$sample, title= "Fillpeaks ")

pretreated_spectra_snv_savgol <- pretreatment.snvsavgol(filtered_spectra)
plot.spectra.ggiraph(pretreated_spectra_snv_savgol, sample = downsampled_df$sample, title= "SNV-SavGol 1st Deriv ")



















# Parameters
PC <- 10           # Number of components available
PCs <- 4           # How many PCs to show
# Define color map manually
group_labels <- unique(sample)
color_map <- setNames(c("blue", "red"), group_labels)

# Assign colors to each point
point_colors <- color_map[as.character(sample)]

# Plot pairwise PC scatterplots
pairs(PCA$x[, 1:PCs],
      col = point_colors,
      pch = 19,
      main = paste("Method: ", sep = ""))

# Add legend outside the plot
par(xpd = TRUE)
legend("bottomright",
       legend = group_labels,
       col = color_map,
       pch = 19,
       inset = 0.05,
       cex = 0.7,
       horiz = TRUE,
       bty = "n")
par(xpd = TRUE)

