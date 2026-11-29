# ============================================
# SECTION 1: LOAD PACKAGES
# ============================================
library(arrow)
library(dplyr)
library(readxl)
library(tidyr)
library(ggplot2)

# ============================================
# SECTION 2: LOAD DATA
# ============================================

# 2.1 Load exposure and policy data
ca_exposure <- read_excel("/Users/sabrinahu/Downloads/IRMII Research/Data/Exposure_Growth_by_ZIP_2021-2025.xlsx")
ca_policy_counts <- read_excel("/Users/sabrinahu/Downloads/IRMII Research/Data/Residential_Count_Growth_by_ZIP_2021-2025.xlsx")

# 2.2 Load and aggregate parcel data
ca_parcels <- open_dataset("/Users/sabrinahu/Downloads/IRMII Research/Data/Parcel data/CA_parcels.parquet")

ca_parcel_value_by_zip <- ca_parcels %>%
  filter(statefp == "06") %>%
  group_by(parcelzip) %>%
  summarise(
    total_assessed_value = sum(totalvalue, na.rm = TRUE),
    parcel_count = n(),
    avg_assessed_value = mean(totalvalue, na.rm = TRUE)
  ) %>%
  collect()

ca_parcel_value_by_zip <- ca_parcel_value_by_zip %>%
  filter(!is.na(parcelzip)) %>%
  mutate(
    parcelzip = sprintf("%05d", as.integer(parcelzip)),
    zip = parcelzip
  ) %>%
  select(zip, total_assessed_value, parcel_count, avg_assessed_value)

# ============================================
# SECTION 3: CREATE COMBINED DATASET
# ============================================

ca_combined <- ca_exposure %>%
  left_join(ca_policy_counts, by = "ZIP") %>%
  left_join(ca_parcel_value_by_zip, by = c("ZIP" = "zip"))

print(paste("Rows in combined data:", nrow(ca_combined)))

# ============================================
# SECTION 4: CLEAN AND CONVERT TO NUMERIC
# ============================================

ca_combined <- ca_combined %>%
  mutate(
    # Clean exposure and policy columns
    Exposure2025_clean = as.numeric(gsub("[$,]", "", Exposure2025)),
    Exposure2021_clean = as.numeric(gsub("[$,]", "", Exposure2021)),
    Policies2025_clean = as.numeric(gsub("[$,]", "", Policies2025)),
    Policies2021_clean = as.numeric(gsub("[$,]", "", Policies2021)),
    TotalAssessedValue_clean = as.numeric(gsub("[$,]", "", total_assessed_value))
  )

# ============================================
# SECTION 5: CALCULATE METRICS (WITH FIXES)
# ============================================

ca_combined <- ca_combined %>%
  mutate(
    # Growth in absolute dollars
    exposure_growth = Exposure2025_clean - Exposure2021_clean,
    policy_growth = Policies2025_clean - Policies2021_clean,
    
    # Growth percentages (avoid division by zero)
    exposure_growth_pct = ifelse(
      Exposure2021_clean > 0 & !is.na(Exposure2021_clean),
      (Exposure2025_clean - Exposure2021_clean) / Exposure2021_clean * 100,
      NA
    ),
    policy_growth_pct = ifelse(
      Policies2021_clean > 0 & !is.na(Policies2021_clean),
      (Policies2025_clean - Policies2021_clean) / Policies2021_clean * 100,
      NA
    ),
    
    # Residual market share (avoid division by zero)
    residual_market_share_2025 = ifelse(
      TotalAssessedValue_clean > 0 & !is.na(TotalAssessedValue_clean),
      Exposure2025_clean / TotalAssessedValue_clean,
      NA
    ),
    residual_market_share_2021 = ifelse(
      TotalAssessedValue_clean > 0 & !is.na(TotalAssessedValue_clean),
      Exposure2021_clean / TotalAssessedValue_clean,
      NA
    )
  )

# ============================================
# SECTION 6: QUALITY CHECKS
# ============================================

# 6.1 Check for Inf values
inf_check <- ca_combined %>%
  summarise(
    inf_in_residual = sum(is.infinite(residual_market_share_2025), na.rm = TRUE),
    inf_in_exposure_pct = sum(is.infinite(exposure_growth_pct), na.rm = TRUE),
    inf_in_policy_pct = sum(is.infinite(policy_growth_pct), na.rm = TRUE)
  )
print("Inf check:")
print(inf_check)

# 6.2 Check match rate
match_rate <- sum(!is.na(ca_combined$total_assessed_value)) / nrow(ca_combined) * 100
print(paste("Match rate with parcel data:", round(match_rate, 1), "%"))

# 6.3 Summary of key metrics
summary(ca_combined[, c("exposure_growth", "exposure_growth_pct", 
                        "policy_growth", "policy_growth_pct", 
                        "residual_market_share_2025", "TotalAssessedValue_clean")])

# ============================================
# SECTION 7: SAVE CLEANED DATA
# ============================================

saveRDS(ca_combined, "ca_combined_enriched.rds")
write.csv(ca_combined, "ca_combined_enriched.csv", row.names = FALSE)

print("Done! California data successfully enriched and cleaned.")

# ============================================
# SECTION 8: EXPLORATORY ANALYSIS
# ============================================

# 8.1 Top 10 ZIP codes by exposure growth
ca_combined %>%
  arrange(desc(exposure_growth)) %>%
  select(ZIP, exposure_growth, exposure_growth_pct, residual_market_share_2025) %>%
  head(10)

# 8.2 Top 10 ZIP codes by residual market share
ca_combined %>%
  arrange(desc(residual_market_share_2025)) %>%
  select(ZIP, residual_market_share_2025, exposure_growth, TotalAssessedValue_clean) %>%
  head(10)

# 8.3 Correlation between property value and growth
cor_test <- cor(ca_combined$TotalAssessedValue_clean, 
                ca_combined$exposure_growth, 
                use = "complete.obs")
print(paste("Correlation between property value and exposure growth:", round(cor_test, 3)))

# ============================================
# SECTION 9: QUANTIFY THE RESIDUAL MARKET BURDEN
# ============================================

# 9.1 Calculate total exposure and growth at state level
ca_state_summary <- ca_combined %>%
  summarise(
    total_exposure_2021 = sum(Exposure2021_clean, na.rm = TRUE),
    total_exposure_2025 = sum(Exposure2025_clean, na.rm = TRUE),
    total_policies_2021 = sum(Policies2021_clean, na.rm = TRUE),
    total_policies_2025 = sum(Policies2025_clean, na.rm = TRUE),
    total_assessed_value = sum(TotalAssessedValue_clean, na.rm = TRUE),
    total_exposure_growth = total_exposure_2025 - total_exposure_2021,
    exposure_growth_pct = (total_exposure_2025 / total_exposure_2021 - 1) * 100,
    avg_residual_share = mean(residual_market_share_2025, na.rm = TRUE),
    median_residual_share = median(residual_market_share_2025, na.rm = TRUE)
  )

print("California State Summary:")
print(ca_state_summary)

# 9.2 Identify high-burden ZIP codes (top 10% by residual market share)
burden_threshold <- quantile(ca_combined$residual_market_share_2025, 0.90, na.rm = TRUE)

high_burden_zips <- ca_combined %>%
  filter(residual_market_share_2025 >= burden_threshold) %>%
  arrange(desc(residual_market_share_2025)) %>%
  select(ZIP, residual_market_share_2025, exposure_growth, exposure_growth_pct, 
         TotalAssessedValue_clean, Exposure2025_clean)

print(paste("High-burden threshold (top 10%):", round(burden_threshold * 100, 1), "%"))
print("High-burden ZIP codes:")
print(head(high_burden_zips, 20))