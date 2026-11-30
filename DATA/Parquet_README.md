# California Parcel Data: Access and Preparation

## Source

The parcel dataset used in this project is associated with the Land-Record Parcel Standard project:

https://github.com/land-record/parcel-standard

The dataset contains parcel-level property and geographic information. It is used in this project to construct ZIP-code-level property-value measures that can be compared with California FAIR Plan exposure and residential policy data.

## Accessing the California Dataset

The California parcel Parquet file is too large to include in this GitHub repository.

The original data may be accessed through the Longleaf research computing environment at UNC:

```text
/proj/zefflab/projects/parcel_data/landrecords/by_state
```

Access to this location may require appropriate Longleaf permissions. Researchers should request access or obtain the California dataset from the project maintainer if they cannot access the directory.

The original dataset repository is:

https://github.com/land-record/parcel-standard

**Recommendation:** Download or obtain only the California parcel dataset rather than the full nationwide collection. The full dataset may require substantial storage and processing time.

## File Format

The parcel data are stored in Parquet format. The R package `arrow` can read Parquet datasets without first converting them to Excel or CSV.

Example:

```r
library(arrow)

parcel_data <- open_dataset(
  here::here("DATA", "Parcel data", "CA_parcels.parquet")
)
```

The example assumes that the file is stored in a folder named `Parcel data` inside `DATA`. If the file is stored elsewhere, update the path accordingly.

## Variables Used in This Project

The analysis uses parcel-level information related to:

- **Parcel identifiers:** Used to identify individual parcel records.
- **Geographic coordinates:** `centroidx` and `centroidy` are used to represent parcel centroid locations for geographic matching.
- **ZIP-code information:** Parcel ZIP-code fields may be available in the source data.
- **Assessed property value:** The `totalvalue` field is used to construct aggregate assessed-value measures.

The analysis aggregates parcel-level assessed values and parcel counts to ZIP-code-like geographic areas for comparison with insurance data.

Researchers should inspect the original dataset's metadata and variable definitions before using these fields in a new analysis. Field names and definitions should be verified against the version of the dataset being downloaded.

## Geographic Matching

The project uses parcel centroid coordinates to assign parcels to Census ZIP Code Tabulation Areas (ZCTAs). This approach was used to improve the geographic matching of parcel records to the ZIP-code-level insurance datasets.

Important geographic limitations:

- Census ZCTAs approximate USPS ZIP codes but are not identical to them.
- Centroid-based spatial matching assigns a parcel based on the location of its centroid.
- Some parcels may not match a ZCTA, particularly if coordinates are missing or outside the selected geographic boundaries.
- Matching rates and unmatched records should be checked whenever the parcel dataset or geographic boundaries are updated.

## Interpretation of Assessed Values

Parcel assessed values are used as a proxy for the underlying property-value base in each geographic area.

They should not be interpreted as:

- Homeowners insurance coverage or insured value.
- Property replacement cost.
- Total residential market exposure.
- The total value of properties eligible for FAIR Plan coverage.

As a result, ratios comparing FAIR Plan exposure with parcel assessed value are descriptive intensity measures, not direct measures of FAIR Plan market share.

## Reproducibility Notes

Researchers using this dataset should document:

1. The version or download date of the parcel dataset.
2. The source and access method.
3. The exact California file used.
4. The parcel fields included in the analysis.
5. The geographic boundary dataset and vintage used for matching.
6. The number and percentage of parcels successfully matched.
7. Any records excluded because of missing coordinates, missing assessed values, or geographic mismatches.

The original parcel dataset is not redistributed in this repository because of its size. Researchers must obtain their own copy before running scripts that depend on it.
