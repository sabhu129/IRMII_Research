# Code Directory Guide

## Overview

This folder contains the R scripts developed for the California FAIR Plan residual-market research project. The code combines parcel-level property information with ZIP-code-level insurance data to examine the geographic distribution of FAIR Plan policies and exposure across California. It also includes geographic visualizations and an exploratory framework for future loss-frequency analysis.

All scripts were developed in R using RStudio.

The scripts are retained in their current form to document the development of the research. Some represent earlier analytical approaches, while others are intended as foundations for future extensions.

## Scripts

### 1. `residual market burden script.R`

**Purpose: Main ZIP-code-level residual-market analysis**

This script combines three primary sources of information:

- California FAIR Plan exposure data.
- ZIP-code-level residential policy count data.
- Parcel-level property assessed values and geographic information.

The parcel dataset is geographically matched to Census ZIP Code Tabulation Areas (ZCTAs) using parcel centroid coordinates. Parcel information is then aggregated to construct ZIP-code-level property-value and parcel-count measures.

The script calculates several descriptive measures, including:

- FAIR Plan policies relative to parcel counts.
- FAIR Plan exposure relative to total parcel assessed value.
- Exposure per policy.
- Changes in exposure and policy counts.
- Standardized measures used to construct an exploratory residual-market burden index.

**Research application:** This analysis provides a foundation for identifying geographic areas with relatively high concentrations of residual-market policies and exposure. These measures may help inform future research on the allocation of financial risk across state residual insurance markets.

**Important limitations:** Policy counts divided by parcel counts do not represent the percentage of homeowners insured by the FAIR Plan. Similarly, FAIR Plan exposure divided by assessed property value is an intensity proxy, not a direct measure of statewide homeowners insurance market share. The available data do not include complete statewide homeowners-market policy counts and exposure.

### 2. `making my maps.R`

**Purpose: Geographic visualization**

This script creates maps and other visualizations of the California ZIP-code-level insurance and parcel data.

The visualizations are intended to help communicate:

- Geographic differences in FAIR Plan exposure.
- Residential policy count growth.
- Exposure growth across geographic areas.
- Areas with relatively high or low exposure and policy concentrations.

The script uses geographic boundary data from the Census Bureau and spatial packages in R to display the results.

**Research application:** The maps provide a visual complement to the numerical analysis and help identify geographic patterns that may be relevant to residual-market risk concentration.

**Geographic consideration:** Census ZCTAs are approximations of USPS ZIP codes and do not perfectly correspond to postal ZIP-code boundaries.

### 3. `parcel data (better).R`

**Purpose: Earlier parcel matching and aggregation approach**

This script documents an earlier approach to combining parcel-level property information with ZIP-code-level insurance data.

It uses parcel ZIP-code information to aggregate assessed property values and compare those values with FAIR Plan exposure and policy information.

This approach is retained for reference and comparison with the later centroid-based geographic matching approach.

**Research application:** The script documents the development of the parcel-matching methodology and provides a reference for researchers who may want to compare alternative geographic assignment methods.

### 4. `loss frequency curve (unfinished).R`

**Purpose: Preliminary loss-frequency analysis framework**

This script provides a preliminary framework for constructing a loss-frequency curve using historical insurance claims and exposure information.

The intended inputs are:

- `claims.csv`: Historical claim-level information, including year, claim identifier, and incurred loss.
- `annual_exposure.csv`: Annual exposure or policies-in-force information used to construct exposure denominators.

The script includes preliminary data cleaning, validation, loss-threshold calculations, frequency estimates, return-period calculations, and visualization.

**Current status: Unfinished.**

The framework requires a consistent historical claims dataset and corresponding exposure information before it can produce a defensible loss-frequency analysis.

A more complete analysis should distinguish between:

- Individual claim frequency and severity.
- Claim exceedance frequency above specified loss thresholds.
- Annual aggregate portfolio losses.
- Return periods for annual aggregate losses.

These are different insurance risk measures and should not be treated as interchangeable.

**Future application:** A completed loss-frequency analysis could help characterize the financial risk of the California FAIR Plan and support future comparisons with other state residual markets.

## Required R Packages

The scripts use packages including:

```r
install.packages(c(
  "dplyr",
  "arrow",
  "readxl",
  "tidyr",
  "ggplot2",
  "sf",
  "stringr",
  "tigris",
  "scales",
  "here"
))
```

Not every script requires every package. Load the packages needed by the individual script.

## File Paths and Project Setup

Scripts should use project-relative paths rather than file paths specific to an individual researcher's computer.

The `here` package is recommended for locating files within the repository.

Example:

```r
library(here)

exposure_data <- readxl::read_excel(
  here("DATA", "Exposure_Growth_by_ZIP_2021-2025.xlsx")
)
```

For the parcel Parquet dataset, the path must reflect where the researcher has saved the downloaded California file.

Example:

```r
parcel_data <- arrow::open_dataset(
  here("DATA", "Parcel data", "CA_parcels.parquet")
)
```

See the main repository README and the `DATA/` documentation for instructions on obtaining the datasets.

## Recommended Running Order

For researchers interested in reproducing or extending the main analysis, the suggested order is:

1. **Parcel matching and aggregation:** Understand how parcel-level property information is assigned to geographic areas and aggregated.
2. **Residual-market burden analysis:** Examine the combined FAIR Plan exposure, policy count, and parcel-value measures.
3. **Geographic visualization:** Generate maps and figures to communicate the geographic patterns.
4. **Loss-frequency framework:** Use this as a starting point for future work once suitable historical claims and exposure data have been obtained.

The scripts are not necessarily fully automated as a single pipeline. Researchers should inspect the data inputs and object dependencies within each script before running it independently.

## Outputs

Depending on the script and the researcher's working environment, outputs may include:

- ZIP-code-level analytical datasets.
- Summary statistics and descriptive measures.
- Geographic maps.
- Loss-frequency tables and visualizations.
- Saved R objects and CSV files.

Researchers should document the location and format of any new outputs they generate.

## Future Development

Potential improvements and extensions to the code include:

- Incorporating additional historical California FAIR Plan loss data.
- Completing the loss-frequency and return-period framework.
- Adding wildfire burn perimeter information.
- Comparing California with other state residual insurance markets, particularly Florida and Texas.
- Developing a more comprehensive framework for evaluating how a national residual-market risk pool could distribute financial risk and affect homeowners insurance premiums.

## Reproducibility Notes

When extending the scripts, researchers should document:

- The datasets and reporting periods used.
- Any changes to geographic matching methods.
- Data cleaning and exclusion decisions.
- The definitions of calculated measures.
- R package versions and software requirements.
- Any changes to assumptions or analytical methods.

The scripts are provided as a research foundation. They may require adjustments to accommodate updated datasets, different computing environments, or future research questions.
