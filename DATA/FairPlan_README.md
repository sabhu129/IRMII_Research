# California FAIR Plan Data: Access and Preparation

## Source

The California FAIR Plan publishes key statistics and data through its website:

https://www.cfpnet.com/key-statistics-data/

These materials provide publicly available information about the California FAIR Plan, the state's residual property insurance market.

## Accessing the Data

1. Visit the California FAIR Plan data page.
2. Locate the relevant statistical report or dataset.
3. Download the most recent release appropriate for the research period.
4. Record the report title, reporting date, download date, and source URL.
5. Check whether the information is distributed as a PDF or spreadsheet.

Some FAIR Plan materials are published as PDFs rather than directly downloadable spreadsheets. PDF tables may need to be extracted and converted into CSV or Excel format before they can be used in R.

The project includes code developed for converting PDF-based information into a tabular format. Researchers should check the extracted data against the original PDF to ensure that rows, columns, labels, and numerical values were captured correctly.

## Data Used in This Project

The project includes FAIR Plan-related exposure workbooks in the `DATA/` folder, including:

- `CAFAIR_Exposure.xlsx`
- `CA Residential Total Exposure + Year over year growth.xlsx`

The ZIP-code-level exposure analysis also uses:

- `Exposure_Growth_by_ZIP_2021-2025.xlsx`

Before using any workbook, inspect its sheet names, column headers, units, reporting dates, and source notes. The exact meaning of an exposure variable should be taken from the original FAIR Plan documentation or workbook metadata, not inferred from the filename alone.

## Important Considerations

- FAIR Plan statistics may be updated periodically. A newer release may revise previously reported values.
- Different reports may use different reporting dates, geographic coverage, or definitions of exposure.
- A PDF-to-CSV conversion can introduce extraction errors. Always validate converted values against the source document.
- Keep the original downloaded report where permitted so that future researchers can verify the extracted data.
- Record any manual corrections or transformations in the analysis code or a separate data-processing note.

## Suggested Citation and Data Log

For each downloaded release, record:

| Field | Information to record |
|---|---|
| Publisher | California FAIR Plan |
| Dataset/report title | Exact title shown on the source |
| Source URL | Direct webpage or download link |
| Reporting date | Date or period represented by the report |
| Download date | Date the researcher retrieved the file |
| Original format | PDF, XLSX, CSV, etc. |
| Processing | Any extraction, cleaning, or conversion steps |
| Notes | Definitions, revisions, or known limitations |

Researchers should consult the FAIR Plan website for current releases and cite the specific report actually used in their analysis.
