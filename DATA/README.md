# Data Directory Guide

This folder contains the datasets and data-access instructions used in the California FAIR Plan residual-market research project.

The project combines ZIP-code-level insurance information with parcel-level property assessment and geographic information. The purpose is to examine the geographic distribution of residual-market policies and exposure and compare those measures with property-value proxies.

## Files in This Folder

| File | Description | Role in the analysis |
|---|---|---|
| `Exposure_Growth_by_ZIP_2021-2025.xlsx` | ZIP-code-level exposure data and year-over-year growth measures for 2021–2025. | Used to examine the geographic distribution and growth of exposure. |
| `Residential_Count_Growth_by_ZIP_2021-2025.xlsx` | ZIP-code-level residential policy counts and growth measures for 2021–2025. | Used to examine policy-count distribution and growth. |
| `CA Residential Total Exposure + Year over year growth.xlsx` | Additional California residential exposure workbook. | Retained as a supporting exposure dataset; verify the relevant sheets, definitions, and reporting period before using. |
| `CAFAIR_Exposure.xlsx` | California FAIR Plan exposure workbook. | Supporting FAIR Plan exposure information; verify the source, reporting date, and definitions in the workbook. |
| `California FAIR Plan` | Text instructions for locating and downloading FAIR Plan statistics. | Explains how to obtain source data and work with PDF releases. |
| `Parquet File` | Text instructions for obtaining the large California parcel dataset. | Explains where to obtain the parcel data used in the analysis. |

## Data Sources

### California FAIR Plan

The California FAIR Plan publishes key statistics and data on its website:

https://www.cfpnet.com/key-statistics-data/

The website should be checked for the most recent available data. Some materials are distributed as PDF files and may need to be converted into a tabular format before analysis.

### Parcel Data

The parcel dataset is associated with the Land-Record Parcel Standard project:

https://github.com/land-record/parcel-standard

The California Parquet file is too large to store in this repository. See the `Parquet File` instructions for access information. Researchers should obtain only the California dataset when possible.

## Important Data Considerations

- **Reporting periods may differ.** Confirm the reporting date and coverage period for each source before combining datasets.
- **Geographic identifiers need cleaning.** ZIP codes should be consistently formatted as five-character strings before joining datasets.
- **ZIP codes and ZCTAs are not identical.** Spatial matching may assign parcels to Census ZCTAs, which approximate but do not exactly reproduce USPS ZIP-code boundaries.
- **Assessed value is not insured value.** Parcel assessed values are used as a property-value proxy, not as a direct measure of insured exposure or replacement cost.
- **Parcel counts are not residential policy counts.** A parcel does not necessarily represent one insured residence or household.
- **Source data can change.** Record the date downloaded, original source URL, reporting period, and any transformations applied when using updated data.

Code and Analysis

All analysis is written in R and was developed using RStudio.

The scripts are retained in their current form and are intended to document the development of the project. Some scripts represent earlier approaches or unfinished extensions.

Script

Purpose

residual market burden script.R

Main ZIP-code-level analysis combining FAIR Plan exposure, residential policy counts, and parcel-level assessed property values to construct descriptive burden measures.

making my maps.R

Produces geographic visualizations of exposure, policy growth, and related ZIP-code-level measures.

parcel data (better).R

Earlier parcel-matching and aggregation approach retained for reference and comparison.

loss frequency curve (unfinished).R

Preliminary framework for a loss-frequency analysis. It requires historical claims and exposure data before it can produce a defensible loss-frequency curve.

Codes

Additional notes describing the scripts and future research needs.

Main analytical measures

The residual-market analysis explores measures such as:

FAIR Plan exposure relative to parcel-level assessed property value.

FAIR Plan policy counts relative to parcel counts.

Exposure per policy.

Changes in exposure and policy counts over time.

Standardized measures that can be combined into an exploratory burden index.

These measures are descriptive proxies. For example, policies divided by parcel count should not be interpreted as the percentage of homeowners insured by the FAIR Plan: parcels are not equivalent to households, owner-occupied homes, or eligible insurance properties. Similarly, FAIR Plan exposure divided by assessed property value is an intensity comparison, not the FAIR Plan's share of total homeowners insurance market exposure.

The project does not currently contain statewide total homeowners-market policy counts and total homeowners-market exposure at the same geographic and temporal level. Consequently, it cannot calculate a true residual-market share of the overall homeowners insurance market.

Getting Started

Requirements

The scripts use R and packages including:

dplyr

arrow

readxl

tidyr

ggplot2

sf

stringr

tigris

scales

here

Install any missing packages in R with:

install.packages(c(
  "dplyr", "arrow", "readxl", "tidyr", "ggplot2",
  "sf", "stringr", "tigris", "scales", "here"
))

Download or clone the repository

Clone the repository or download it from GitHub:

IRMII_Research GitHub Repository

Open the project folder in RStudio. For reliable file paths across computers, use project-relative paths with the here package rather than personal computer-specific paths.

For example:

library(here)

exposure_data <- readxl::read_excel(
  here("DATA", "Exposure_Growth_by_ZIP_2021-2025.xlsx")
)

The parcel Parquet file must be obtained separately and placed in the location described in DATA/Parquet File. Update the here() path in the scripts if the file is stored in a different subfolder.

## Recommended Documentation for New Data

When adding a dataset to this folder, record:

1. Dataset name and original filename.
2. Publisher or data provider.
3. Direct source URL.
4. Date accessed or downloaded.
5. Reporting period.
6. Geographic coverage and unit of observation.
7. Important variables and their definitions.
8. Any cleaning, conversion, or aggregation performed.
9. Known limitations and restrictions on redistribution.

Do not assume that a file's name fully describes its contents. Check the workbook sheets, column headers, metadata, and original source documentation before incorporating it into the analysis.
