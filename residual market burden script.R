# ============================================================
# RESIDUAL MARKET BURDEN ANALYSIS
# California ZIP-level analysis, 2021-2025
# ============================================================
options(tigris_use_cache = TRUE)
options(tigris_class = "sf")

library(dplyr)
library(arrow)
library(sf)
library(stringr)
library(tigris)
library(ggplot2)
library(scales)
library(readxl)

# ============================================================
# PART 1: LOAD DATA
# ============================================================

# 1.1 Load exposure and policy data

ca_exposure <- read_excel(
  "/Users/sabrinahu/Downloads/IRMII Research/Data/Exposure_Growth_by_ZIP_2021-2025.xlsx"
)

ca_policy_counts <- read_excel(
  "/Users/sabrinahu/Downloads/IRMII Research/Data/Residential_Count_Growth_by_ZIP_2021-2025.xlsx"
)


# 1.2 Load parcel data

ca_parcels <- open_dataset(
  "/Users/sabrinahu/Downloads/IRMII Research/Data/Parcel data/CA_parcels.parquet"
)

# ============================================================
# PART 2: ASSIGN PARCELS TO ZIP CODES USING CENTROIDS
# ============================================================
# 2.1 Download California ZCTA boundaries
ca_zctas <- tigris::zctas(
  year = 2010,
  cb = TRUE,
  class = "sf"
)

print("Column names in ca_zctas:")
print(names(ca_zctas))

# 2.2 Filter to California using ZIP code ranges
ca_zctas <- ca_zctas %>%
  filter(
    # California ZIP codes start with 9
    substr(ZCTA5, 1, 1) == "9",
    # California ZIP codes are in the range 90000-96199
    as.numeric(ZCTA5) >= 90000 & as.numeric(ZCTA5) <= 96199
  )

# 2.3 Prepare parcel centroids
parcel_coordinates <- ca_parcels %>%
  filter(
    statefp == "06",
    !is.na(centroidx),
    !is.na(centroidy)
  ) %>%
  select(
    parcelid,
    totalvalue,
    centroidx,
    centroidy
  ) %>%
  collect()

parcel_coordinates <- parcel_coordinates %>%
  mutate(
    centroidx = as.numeric(centroidx),
    centroidy = as.numeric(centroidy),
    totalvalue = as.numeric(totalvalue)
  ) %>%
  filter(
    !is.na(centroidx),
    !is.na(centroidy)
  )

# 2.4 Convert to spatial points
parcel_sf <- st_as_sf(
  parcel_coordinates,
  coords = c("centroidx", "centroidy"),
  crs = 4326,
  remove = FALSE
)

# 2.5 Transform ZCTA to same CRS
ca_zctas <- st_transform(
  ca_zctas,
  crs = 4326
)

# 2.6 Perform spatial join to assign ZIP codes to parcels
parcel_with_zip <- st_join(
  parcel_sf,
  ca_zctas %>%
    select(ZCTA5),  
  join = st_within,
  left = TRUE
)

# 2.7 Rename the ZIP column for clarity
parcel_with_zip <- parcel_with_zip %>%
  rename(
    zip_assigned = ZCTA5
  )
zip_match_rate <- mean(
  !is.na(parcel_with_zip$ZCTA5)
) * 100

print(
  paste(
    "Parcel-to-ZCTA match rate:",
    round(zip_match_rate, 1),
    "%"
  )
)

parcel_value_by_zip <- parcel_with_zip %>%
  
  st_drop_geometry() %>%
  
  filter(
    !is.na(ZCTA5CE20)
  ) %>%
  
  mutate(
    ZIP_clean = str_pad(
      as.character(ZCTA5CE20),
      width = 5,
      side = "left",
      pad = "0"
    )
  ) %>%
  
  group_by(
    ZIP_clean
  ) %>%
  
  summarise(
    
    parcel_count =
      n(),
    
    total_assessed_value =
      sum(
        totalvalue,
        na.rm = TRUE
      ),
    
    avg_assessed_value =
      mean(
        totalvalue,
        na.rm = TRUE
      ),
    
    .groups = "drop"
  )

print(
  parcel_value_by_zip %>%
    arrange(desc(total_assessed_value)) %>%
    head(20)
)

# ============================================================
# PART 3: CLEAN EXPOSURE AND POLICY ZIP CODES
# ============================================================

ca_exposure_clean <- ca_exposure %>%
  mutate(
    ZIP_clean = str_extract(
      as.character(ZIP),
      "\\d+"
    ),
    ZIP_clean = str_pad(
      ZIP_clean,
      width = 5,
      side = "left",
      pad = "0"
    )
  ) %>%
  filter(
    !is.na(ZIP_clean),
    nchar(ZIP_clean) == 5
  )


ca_policy_clean <- ca_policy_counts %>%
  mutate(
    ZIP_clean = str_extract(
      as.character(ZIP),
      "\\d+"
    ),
    ZIP_clean = str_pad(
      ZIP_clean,
      width = 5,
      side = "left",
      pad = "0"
    )
  ) %>%
  filter(
    !is.na(ZIP_clean),
    nchar(ZIP_clean) == 5
  )

# ============================================================
# PART 4: CLEAN EXPOSURE/POLICY VALUES
# ============================================================

ca_exposure_clean <- ca_exposure_clean %>%
  mutate(
    Exposure2025_clean =
      as.numeric(
        gsub(
          "[$,]",
          "",
          Exposure2025
        )
      ),
    
    Exposure2021_clean =
      as.numeric(
        gsub(
          "[$,]",
          "",
          Exposure2021
        )
      )
  )


ca_policy_clean <- ca_policy_clean %>%
  mutate(
    Policies2025_clean =
      as.numeric(
        gsub(
          "[$,]",
          "",
          Policies2025
        )
      ),
    
    Policies2021_clean =
      as.numeric(
        gsub(
          "[$,]",
          "",
          Policies2021
        )
      )
  )


# ============================================================
# PART 5: COMBINE DATASETS
# ============================================================

ca_combined <- ca_exposure_clean %>%
  
  left_join(
    ca_policy_clean %>%
      select(
        ZIP_clean,
        Policies2025_clean,
        Policies2021_clean
      ),
    by = "ZIP_clean"
  ) %>%
  
  left_join(
    parcel_value_by_zip,
    by = "ZIP_clean"
  )


# Check result

print(
  paste(
    "Total ZIP observations:",
    nrow(ca_combined)
  )
)

print(
  paste(
    "ZIPs with parcel data:",
    sum(
      !is.na(
        ca_combined$total_assessed_value
      )
    )
  )
)

print(
  paste(
    "Parcel-data match rate:",
    round(
      mean(
        !is.na(
          ca_combined$total_assessed_value
        )
      ) * 100,
      1
    ),
    "%"
  )
)

# ============================================================
# PART 6: CREATE ZIP-LEVEL PARCEL VALUE DATA
# ============================================================

parcel_value_by_zip <- parcel_zip_data %>%
  filter(!is.na(ZIP_clean)) %>%
  group_by(ZIP_clean) %>%
  summarise(
    
    parcel_count = n(),
    
    total_assessed_value =
      sum(totalvalue, na.rm = TRUE),
    
    avg_assessed_value =
      mean(totalvalue, na.rm = TRUE),
    
    .groups = "drop"
  )


# ============================================================
# PART 7: COMBINE THE THREE DATASETS
# ============================================================

ca_combined <- ca_exposure_clean %>%
  
  left_join(
    ca_policy_clean %>%
      select(
        ZIP_clean,
        Policies2025_clean,
        Policies2021_clean
      ),
    by = "ZIP_clean"
  ) %>%
  
  left_join(
    parcel_value_by_zip,
    by = "ZIP_clean"
  )


# ============================================================
# PART 8: CALCULATE RESIDUAL MARKET BURDEN
# ============================================================

ca_combined <- ca_combined %>%
  
  mutate(
    
    # --------------------------------------------------------
    # RESIDUAL EXPOSURE GROWTH
    # --------------------------------------------------------
    
    exposure_growth =
      Exposure2025_clean -
      Exposure2021_clean,
    
    exposure_growth_pct =
      ifelse(
        Exposure2021_clean > 0 &
          !is.na(Exposure2021_clean),
        
        (Exposure2025_clean /
           Exposure2021_clean - 1) * 100,
        
        NA_real_
      ),
    
    
    # --------------------------------------------------------
    # RESIDUAL POLICY GROWTH
    # --------------------------------------------------------
    
    policy_growth =
      Policies2025_clean -
      Policies2021_clean,
    
    policy_growth_pct =
      ifelse(
        Policies2021_clean > 0 &
          !is.na(Policies2021_clean),
        
        (Policies2025_clean /
           Policies2021_clean - 1) * 100,
        
        NA_real_
      ),
    
    
    # ========================================================
    # 1. RESIDUAL POLICY BURDEN
    # ========================================================
    #
    # Because you do NOT have total homeowners policies,
    # this is NOT "market share."
    #
    # It measures residual policies relative to the
    # underlying parcel base.
    #
    # Expressed as residual policies per 100 parcels.
    # ========================================================
    
    residual_policy_burden =
      ifelse(
        parcel_count > 0 &
          !is.na(parcel_count),
        
        Policies2025_clean /
          parcel_count,
        
        NA_real_
      ),
    
    residual_policies_per_100_parcels =
      residual_policy_burden * 100,
    
    
    # ========================================================
    # 2. RESIDUAL EXPOSURE INTENSITY
    # ========================================================
    #
    # Residual exposure relative to assessed property value.
    #
    # NOT a true insurance market share.
    #
    # It measures how large residual-market exposure is
    # relative to the underlying property-value base.
    # ========================================================
    
    residual_exposure_intensity_2021 =
      ifelse(
        total_assessed_value > 0,
        
        Exposure2021_clean /
          total_assessed_value,
        
        NA_real_
      ),
    
    residual_exposure_intensity_2025 =
      ifelse(
        total_assessed_value > 0,
        
        Exposure2025_clean /
          total_assessed_value,
        
        NA_real_
      ),
    
    
    # ========================================================
    # 3. RESIDUAL EXPOSURE PER $1 MILLION OF ASSESSED VALUE
    # ========================================================
    
    residual_exposure_per_million_2021 =
      residual_exposure_intensity_2021 *
      1000000,
    
    residual_exposure_per_million_2025 =
      residual_exposure_intensity_2025 *
      1000000,
    
    
    # ========================================================
    # 4. RESIDUAL EXPOSURE PER POLICY
    # ========================================================
    #
    # This measures the average exposure associated with
    # each residual-market policy.
    # ========================================================
    
    exposure_per_policy_2021 =
      ifelse(
        Policies2021_clean > 0,
        
        Exposure2021_clean /
          Policies2021_clean,
        
        NA_real_
      ),
    
    exposure_per_policy_2025 =
      ifelse(
        Policies2025_clean > 0,
        
        Exposure2025_clean /
          Policies2025_clean,
        
        NA_real_
      ),
    
    
    # ========================================================
    # 5. CHANGE IN EXPOSURE INTENSITY
    # ========================================================
    
    exposure_intensity_change =
      residual_exposure_intensity_2025 -
      residual_exposure_intensity_2021,
    
    
    exposure_intensity_growth_pct =
      ifelse(
        residual_exposure_intensity_2021 > 0,
        
        (
          residual_exposure_intensity_2025 /
            residual_exposure_intensity_2021 - 1
        ) * 100,
        
        NA_real_
      ),
    
    
    # ========================================================
    # 6. CHANGE IN EXPOSURE PER POLICY
    # ========================================================
    
    exposure_per_policy_growth_pct =
      ifelse(
        exposure_per_policy_2021 > 0,
        
        (
          exposure_per_policy_2025 /
            exposure_per_policy_2021 - 1
        ) * 100,
        
        NA_real_
      )
    
  )


# ============================================================
# PART 9: CREATE STANDARDIZED BURDEN INDEX
# ============================================================

# The index combines:
#
# 1. Residual policy burden
# 2. Residual exposure intensity
# 3. Residual exposure growth
#
# Higher values = greater relative residual-market burden.

ca_combined <- ca_combined %>%
  
  mutate(
    
    policy_burden_z =
      as.numeric(
        scale(
          residual_policies_per_100_parcels
        )
      ),
    
    exposure_burden_z =
      as.numeric(
        scale(
          residual_exposure_intensity_2025
        )
      ),
    
    exposure_growth_z =
      as.numeric(
        scale(
          exposure_growth_pct
        )
      ),
    
    residual_market_burden_index =
      rowMeans(
        cbind(
          policy_burden_z,
          exposure_burden_z,
          exposure_growth_z
        ),
        na.rm = FALSE
      )
    
  )


# ============================================================
# PART 10: QUALITY CHECKS
# ============================================================

print("==========================================")
print("QUALITY CHECKS")
print("==========================================")


# Number of ZIP codes

print(
  paste(
    "Number of ZIP codes:",
    nrow(ca_combined)
  )
)


# Parcel match rate

parcel_match_rate <-
  sum(
    !is.na(ca_combined$total_assessed_value)
  ) /
  nrow(ca_combined) *
  100

print(
  paste(
    "Parcel/property-value match rate:",
    round(parcel_match_rate, 1),
    "%"
  )
)


# Policy match rate

policy_match_rate <-
  sum(
    !is.na(ca_combined$Policies2025_clean)
  ) /
  nrow(ca_combined) *
  100

print(
  paste(
    "Policy match rate:",
    round(policy_match_rate, 1),
    "%"
  )
)


# Exposure match rate

exposure_match_rate <-
  sum(
    !is.na(ca_combined$Exposure2025_clean)
  ) /
  nrow(ca_combined) *
  100

print(
  paste(
    "Exposure match rate:",
    round(exposure_match_rate, 1),
    "%"
  )
)


# ============================================================
# PART 11: SUMMARY OF BURDEN MEASURES
# ============================================================

ca_combined %>%
  
  summarise(
    
    median_policy_burden =
      median(
        residual_policies_per_100_parcels,
        na.rm = TRUE
      ),
    
    mean_policy_burden =
      mean(
        residual_policies_per_100_parcels,
        na.rm = TRUE
      ),
    
    median_exposure_intensity =
      median(
        residual_exposure_intensity_2025,
        na.rm = TRUE
      ),
    
    median_exposure_per_million =
      median(
        residual_exposure_per_million_2025,
        na.rm = TRUE
      ),
    
    median_exposure_per_policy =
      median(
        exposure_per_policy_2025,
        na.rm = TRUE
      ),
    
    median_exposure_growth =
      median(
        exposure_growth_pct,
        na.rm = TRUE
      ),
    
    median_policy_growth =
      median(
        policy_growth_pct,
        na.rm = TRUE
      )
    
  )


# ============================================================
# PART 12: TOP 20 ZIP CODES BY RESIDUAL POLICY BURDEN
# ============================================================

top_policy_burden <- ca_combined %>%
  
  arrange(
    desc(residual_policies_per_100_parcels)
  ) %>%
  
  select(
    ZIP_clean,
    parcel_count,
    Policies2025_clean,
    residual_policies_per_100_parcels,
    policy_growth_pct,
    Exposure2025_clean
  ) %>%
  
  head(20)

print(top_policy_burden)


# ============================================================
# PART 13: TOP 20 ZIP CODES BY EXPOSURE INTENSITY
# ============================================================

top_exposure_burden <- ca_combined %>%
  
  arrange(
    desc(residual_exposure_intensity_2025)
  ) %>%
  
  select(
    ZIP_clean,
    parcel_count,
    total_assessed_value,
    Exposure2025_clean,
    residual_exposure_intensity_2025,
    residual_exposure_per_million_2025,
    exposure_growth_pct
  ) %>%
  
  head(20)

print(top_exposure_burden)


# ============================================================
# PART 14: TOP 20 ZIP CODES BY OVERALL BURDEN INDEX
# ============================================================

top_overall_burden <- ca_combined %>%
  
  filter(
    !is.na(residual_market_burden_index)
  ) %>%
  
  arrange(
    desc(residual_market_burden_index)
  ) %>%
  
  select(
    ZIP_clean,
    parcel_count,
    total_assessed_value,
    Policies2025_clean,
    Exposure2025_clean,
    residual_policies_per_100_parcels,
    residual_exposure_intensity_2025,
    exposure_growth_pct,
    residual_market_burden_index
  ) %>%
  
  head(20)

print(top_overall_burden)


# ============================================================
# PART 15: SAVE FINAL DATASET
# ============================================================

write.csv(
  ca_combined,
  "/Users/sabrinahu/Downloads/IRMII Research/Data/CA_residual_market_burden_2021_2025.csv",
  row.names = FALSE
)

saveRDS(
  ca_combined,
  "/Users/sabrinahu/Downloads/IRMII Research/Data/CA_residual_market_burden_2021_2025.rds"
)


print("==========================================")
print("DONE")
print("==========================================")