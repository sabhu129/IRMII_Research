# IRMII Research Project: Quantifying Financial Risk from California FAIR Plan for Risk Pool Analysis

# Project Overview

This repository contains research code, data documentation, and supporting readings for an undergraduate research project examining the financial risk and geographic concentration of California's residual homeowners insurance market, with a specific focus on the California FAIR Plan. It explores how its exposure and policy distribution vary across ZIP-code-level geographic areas. The broader research goal is to understand how a national risk pool for state residual insurance markets might distribute financial risk and potentially affect homeowners insurance premiums.

The current analysis establishes a foundation for that broader question by combining California FAIR Plan data, residential policy and exposure data, and parcel-level property assessment information. The analysis is intended to help investigate:

- How are California FAIR Plan policies and insured exposure distributed geographically?
- Which ZIP-code-level areas have relatively high concentrations of FAIR Plan policies or exposure?
- How do FAIR Plan exposure and policy counts compare with parcel-level assessed property values?
- What additional historical loss data would be needed to estimate loss frequency, severity, and return periods?
- How could these findings inform future research on pooling residual-market risk across states?

The main geographic focus is California. The ZIP-code-level exposure and residential policy datasets cover 2021–2025. Parcel data are used to construct geographic property-value measures that can be compared with the insurance data. The analysis uses ZIP-code-like geographic areas and Census ZIP Code Tabulation Areas (ZCTAs) for spatial matching and mapping. ZCTAs are Census approximations of USPS ZIP codes; they are not identical to postal ZIP-code boundaries. This is an important limitation when interpreting geographic matches.

The `READINGS/` folder contains research articles and background materials on residual insurance markets, risk pooling, insurance design, and related policy questions. See the folder for the supporting literature used to develop the project's research framework. The `DATA/` folder contains the datasets used in the analysis and instructions for obtaining larger or externally maintained data. All code is written in R and was developed using RStudio. The `CODE/` folder contains all of the scripts I've been working are, which are retained in their current form and are intended to document the development of the project - thus, some of them may be unfinished until another researcher decides to pick it up and continue on with the analysis.

# Future Research Directions

Potential extensions include:

- Obtaining historical California FAIR Plan claims and loss data.
- Building a defensible loss-frequency and loss-severity analysis using consistent historical exposure denominators.
- Incorporating wildfire burn perimeters and other hazard information where appropriate.
- Comparing California results with residual insurance markets in states such as Florida and Texas.
- Investigating how a national risk pool could allocate losses, capital requirements, and reinsurance costs across states.
- Evaluating how alternative risk-pooling structures could affect residual-market assessments and homeowners premiums.

These codes are provided as a research foundation and may require adjustment as data sources are updated or additional data become available. For questions about the original project, feel free to contact me (hsab@unc.edu) for more.
