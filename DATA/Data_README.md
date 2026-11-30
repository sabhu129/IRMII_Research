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
