# NIR Spectroscopy and Machine Learning for Textile Blend Analysis

Research code, analysis workflows, and evaluation outputs accompanying the **MDPI Applied Sciences (2026)** textile spectroscopy study. This repository brings together spectral preprocessing in R, machine-learning experiments in Python, and notebooks used to visualize results for publication.

> **Reproducibility note:** This is a research snapshot, not a turnkey software package. The original input spectra are not included in the supplied repository archive. Some scripts contain absolute paths from the original computing environment and must be adapted before they can run on another machine.

## Overview

The project investigates near-infrared (NIR) spectral measurements of textile samples and machine-learning approaches for analyzing textile composition, including cotton-content prediction. The repository contains analyses associated with three measurement setups:

- **Bruker** (Bruker MPA; some input paths use the spelling `BruckerMPA`)
- **Handheld** spectrometer
- **Sensorstand** measurement setup

The workflows cover spectral cleaning and baseline correction, optional feature scaling and dimensionality reduction, regression and classification model selection, hyperparameter searches, evaluation, and publication figures.

## Repository structure

```text
.
├── restex_data_analysis/
│   ├── restex_env.yml             # Conda environment for Python analysis
│   ├── src/
│   │   ├── scripts/
│   │   │   ├── clean_up_spectra.R
│   │   │   ├── clean_up_spectra_handheld.R
│   │   │   ├── clean_up_spectra_sensorstand.R
│   │   │   ├── baseline_correction.R
│   │   │   ├── create_subsets.R
│   │   │   ├── run_hyper_param_search.py
│   │   │   └── classification_run_hyper_param_search.py
│   │   └── util/
│   │       ├── m00_general_util.py
│   │       ├── m06_model_prep.py
│   │       ├── m06_regression_models.py
│   │       ├── m06_classification_models.py
│   │       ├── m06_lssvm_model.py
│   │       ├── m06_cnn_model.py
│   │       ├── m06_model_plotting.py
│   │       └── *.R                # Spectral import/preprocessing helpers
│   └── output/
│       ├── Bruker/               # Stored model evaluations and Savitzky–Golay tests
│       ├── Handheld/             # Stored model evaluations and Savitzky–Golay tests
│       ├── Sensorstand/          # Stored model evaluations and repeated CV results
│       └── plots/                # Generated plots
└── vizualization_4publication/   # Directory name as stored in repository
    ├── feature_importance.ipynb
    ├── model_evaluation.ipynb
    ├── vizualization_time.ipynb
    ├── vizualization_spectra.ipynb
    ├── cotton_ratios.ipynb
    ├── loadings.ipynb
    ├── archive/                   # Earlier visualization notebooks
    └── restex_spectra_analysis/
        └── data_analysis/        # R analysis and Bruker R Markdown report
```

## Methods implemented

### Spectral preprocessing

The R scripts provide instrument-specific spectral cleanup (`clean_up_spectra_XXX.R`), data selection/subsetting, and baseline correction. The stored results also include comparisons of Savitzky–Golay preprocessing configurations. Exact preprocessing settings should be checked in the corresponding scripts and result files rather than assumed to be identical across instruments.

#### Baseline correction and spectral preprocessing

Baseline correction and related spectral transformations are implemented in `restex_data_analysis/src/util/04_data_prep_baseline_correction.R` and invoked by `restex_data_analysis/src/scripts/baseline_correction.R`.

| Method | R implementation | Parameters used by the wrapper | Purpose |
| --- | --- | --- | --- |
| Standard Normal Variate (SNV) | `stdnormalvariate()` / `prospectr::standardNormalVariate()` | — | Per-spectrum centering and scaling to reduce scatter-related variation. |
| Detrending | `detrend()` / `prospectr::detrend()` | Polynomial order `2` | Removes polynomial spectral trends. |
| Asymmetric Least Squares (ALS) | `als()` / `baseline::baseline.als()` | `lambda=2`, `p=0.05`, `maxit=20` | Estimates and subtracts a smooth baseline. |
| FillPeaks | `fillpeaks()` / `baseline::baseline.fillPeaks()` | `lambda=1`, `hwi=10`, `it=6`, `int=400` | Estimates and subtracts a baseline using peak suppression. |
| Multiplicative Scatter Correction (MSC) | `msc()` / `prospectr::msc()` | Mean of input spectra as reference | Reduces additive and multiplicative scatter effects. |
| Savitzky–Golay | `savitzky_golay()` / `prospectr::savitzkyGolay()` | Derivative order `m=1`, polynomial order `p=2`, window `w=11` | First-derivative spectral transformation; may reduce baseline offsets. |

The parameters above reflect the calls in `save_csv_with_baseline_corr()`, not necessarily every experiment in the repository. The utility functions also expose their own defaults (e.g., `savitzky_golay(m=0, p=3, w=21)`), which differ from the wrapper call. These techniques are grouped in the code under *baseline correction*, although SNV, MSC, and Savitzky–Golay are more broadly considered spectral preprocessing methods.

**Current script configuration:** `baseline_correction.R` loads a Sensorstand CSV named `enzyme_samples_savgol11.csv` and applies **SNV only** (`baseline_corr_types <- list("snv")`). The other methods can be selected by editing that list. The script writes the resulting spectral data and `reference*` columns to a CSV whose filename ends in the method name. The input/output paths and `source()` statements currently point to the original research environment and must be updated before running.

**R dependencies:** The utility script loads `plyr`, `dplyr`, `IDPmisc`, `prospectr`, `dendextend`, `baseline`, `pls`, `plotrix`, `knitr`, `ggplot2`, `gridExtra`, `ChemoSpec`, `matrixStats`, `stringr`, `MASS`, `caret`, and `reshape2`. The runner also loads `stringr`. These are script-level imports, not a minimal dependency specification.

### Machine learning

The Python regression utilities include implementations/configurations for:

- Partial least squares regression (PLS)
- Random forest regression
- XGBoost regression
- Kernel ridge regression
- Support vector regression (SVR)
- Least-squares support vector machines (LS-SVM)

Additional modules implement classification models and experimental CNN-related code which were not part of the publication. **The presence of a model in the utilities does not imply that it was used for every reported experiment.** Refer to the individual JSON outputs for the recorded comparisons.

The regression runner supports optional `StandardScaler` preprocessing and PCA inside a scikit-learn pipeline, followed by model hyperparameter search. Its current checked-in configuration selects `PLS New`, uses a random 25% test split, enables scaling, disables PCA, and specifies four cross-validation splits repeated ten times. These are **script defaults**, not necessarily the settings for every saved experiment.

### Model evaluation

Regression output records include training and test RMSE and R², cross-validation R², selected hyperparameters, training/prediction times, and experiment settings. The classification runner records accuracy, F1 scores, cross-validation scores, and timing information. The `output/` directory contains JSON files for the different instruments and model/preprocessing comparisons.

## Installation

Use conda or miniconda to creata a python environemnt using the yml-File e.g.:

```bash
cd restex_data_analysis
conda env create -f restex_env.yml
conda activate restex
```

The provided environment specifies Python 3.10 and includes NumPy, pandas, SciPy, scikit-learn (>=1.3), matplotlib, seaborn, XGBoost, and scikit-optimize.

The preprocessing scripts additionally require **R** and the R packages used by the individual scripts (for example, `stringr`). No complete R environment lockfile is supplied; install any additional R dependencies indicated by the relevant scripts.

For the publication notebooks, install Jupyter in an appropriate environment if it is not already available.

## Running the analysis

### Connecting baseline-corrected spectra to regression

The regression workflow uses the **preprocessed spectral CSV files as its input**, rather than applying baseline correction within the Python regression script. First, run the relevant R preprocessing workflow to generate the corrected spectra (e.g., SNV, MSC, ALS, or detrending) and place the resulting CSV files in the directory configured as `input_dir` in `src/scripts/run_hyper_param_search.py`.

The regression runner uses `util.get_files(input_dir)` to discover CSV files and loops over them individually. For each file, `prep_util.get_baseline_corr_type(csv_file)` extracts the preprocessing label from the filename, and `prep_util.load_feature_set_from_csv(csv_path)` loads the features and targets. The script then runs the configured regression model and hyperparameter search and records the preprocessing label alongside the evaluation results. Thus, different spectral preprocessing variants can be compared using the same regression workflow, provided the files follow the expected naming and data-format conventions.

**Important:** `input_dir` must point to the folder containing the **already preprocessed** CSV files. The checked-in default points to a Bruker MPA `enzyme_samples` preprocessing directory; it is not a portable path. Additional scaling and optional PCA configured in the Python pipeline are separate from the earlier R-based spectral preprocessing.


1. **Provide the input data.** Obtain the spectral datasets through the study's designated data-access route and place them in the directories expected by the scripts, or update the input paths to your local dataset locations. The supplied archive does not contain the original input datasets.
2. **Preprocess spectra.** Review the R scripts in `restex_data_analysis/src/scripts/` and their `source()` statements. Several use machine-specific paths such as `~/restex/...`; update these paths before running.
3. **Configure model experiments.** Open `restex_data_analysis/src/scripts/run_hyper_param_search.py` and edit `input_dir`, `output_file`, `plot_path`, `models`, and `settings`. The checked-in regression script currently uses an absolute `/proj/restex/...` path that will not work on most computers.
4. **Run the regression experiment** from the `restex_data_analysis` directory:

   ```bash
   python src/scripts/run_hyper_param_search.py
   ```
5. **Inspect results** in `output/` and use the notebooks in `vizualization_4publication/` to explore model comparisons, spectral visualizations, feature importance, loadings, cotton ratios, and timing results. Notebook file paths may also require local adjustment.

> The commands above describe the intended entry points; successful end-to-end execution has **not** been verified without the original datasets and path configuration. The scripts also append `1` to an output filename if that file already exists, rather than overwriting it.

## Reusing the stored results

The `restex_data_analysis/output/` directory contains model-evaluation JSON files organized by instrument, including preprocessing experiments and some historical results. These files can be inspected without retraining the models. Results in `old/`, `archive/`, or checkpoint directories should not automatically be interpreted as final publication results.

## Citation

If you use this repository, please cite the associated article:

*NIR Spectroscopy and Machine Learning for the Quantification of Blended Textiles: Towards Improved Understanding for Textile Recycling.* **Applied Sciences** (2026), 16(7), 3242. https://doi.org/10.3390/app16073242

