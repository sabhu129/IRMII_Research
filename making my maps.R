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

# ============================================
# PART 1: LOAD AND PROCESS DATA
# ============================================

# 1.1 Load exposure and policy data
ca_exposure <- read_excel("/Users/sabrinahu/Downloads/IRMII Research/Data/Exposure_Growth_by_ZIP_2021-2025.xlsx")
ca_policy_counts <- read_excel("/Users/sabrinahu/Downloads/IRMII Research/Data/Residential_Count_Growth_by_ZIP_2021-2025.xlsx")

# 1.2 Load parcel data
ca_parcels <- open_dataset("/Users/sabrinahu/Downloads/IRMII Research/Data/Parcel data/CA_parcels.parquet")

# 1.3 Calculate ZIP centroids (raw)
zip_centroids <- ca_parcels %>%
  filter(statefp == "06") %>%
  filter(!is.na(parcelzip) & !is.na(centroidx) & !is.na(centroidy)) %>%
  group_by(parcelzip) %>%
  summarise(
    avg_centroidx        = mean(centroidx, na.rm = TRUE),
    avg_centroidy        = mean(centroidy, na.rm = TRUE),
    parcel_count         = n(),
    total_assessed_value = sum(totalvalue, na.rm = TRUE),
    avg_assessed_value   = mean(totalvalue, na.rm = TRUE),
    .groups = "drop"
  ) %>%
  collect()

# 1.4 Clean ZIP codes  ← this CREATES parcelzip_clean
zip_centroids <- zip_centroids %>%
  mutate(
    parcelzip_clean = str_extract(parcelzip, "\\d+"),
    parcelzip_clean = str_pad(parcelzip_clean, width = 5, side = "left", pad = "0")
  ) %>%
  filter(!is.na(parcelzip_clean) & nchar(parcelzip_clean) == 5)

# 1.5 dedupe by cleaned ZIP
zip_centroids <- zip_centroids %>%
  group_by(parcelzip_clean) %>%
  summarise(
    parcel_count         = sum(parcel_count, na.rm = TRUE),
    total_assessed_value = sum(total_assessed_value, na.rm = TRUE),
    avg_assessed_value   = mean(avg_assessed_value, na.rm = TRUE),
    avg_centroidx        = mean(avg_centroidx, na.rm = TRUE),
    avg_centroidy        = mean(avg_centroidy, na.rm = TRUE),
    .groups = "drop"
  )

# 1.6 Clean policy ZIPs
ca_policy_clean <- ca_policy_counts %>%
  mutate(
    ZIP_clean = str_extract(ZIP, "\\d+"),
    ZIP_clean = str_pad(ZIP_clean, width = 5, side = "left", pad = "0")
  ) %>%
  filter(!is.na(ZIP_clean) & nchar(ZIP_clean) == 5)


# 1.7 Join exposure data to centroids
exposure_with_centroids <- ca_exposure_clean %>%
  left_join(
    zip_centroids %>%
      select(parcelzip_clean, parcel_count, total_assessed_value, 
             avg_assessed_value, avg_centroidx, avg_centroidy),
    by = c("ZIP_clean" = "parcelzip_clean")
  )

# 1.8 Join policy data
exposure_with_centroids <- exposure_with_centroids %>%
  left_join(
    ca_policy_clean %>%
      select(ZIP_clean, Policies2025, Policies2021),
    by = "ZIP_clean"
  )

# ============================================
# PART 2: CLEAN AND CALCULATE METRICS
# ============================================

exposure_with_centroids <- exposure_with_centroids %>%
  mutate(
    # Clean exposure columns
    Exposure2025_clean = as.numeric(gsub("[$,]", "", Exposure2025)),
    Exposure2021_clean = as.numeric(gsub("[$,]", "", Exposure2021)),
    # Clean policy columns
    Policies2025_clean = as.numeric(gsub("[$,]", "", Policies2025)),
    Policies2021_clean = as.numeric(gsub("[$,]", "", Policies2021))
  ) %>%
  mutate(
    # Exposure growth
    exposure_growth = Exposure2025_clean - Exposure2021_clean,
    exposure_growth_pct = ifelse(
      Exposure2021_clean > 0 & !is.na(Exposure2021_clean),
      (Exposure2025_clean - Exposure2021_clean) / Exposure2021_clean * 100,
      NA
    ),
    # Policy growth
    policy_growth_abs = Policies2025_clean - Policies2021_clean,
    policy_growth_pct = ifelse(
      Policies2021_clean > 0 & !is.na(Policies2021_clean),
      (Policies2025_clean - Policies2021_clean) / Policies2021_clean * 100,
      NA
    ),
    # Capped versions for visualization
    exposure_growth_pct_capped = case_when(
      is.na(exposure_growth_pct) ~ NA_real_,
      exposure_growth_pct > 500 ~ 500,
      exposure_growth_pct < -100 ~ -100,
      TRUE ~ exposure_growth_pct
    ),
    policy_growth_pct_capped = case_when(
      is.na(policy_growth_pct) ~ NA_real_,
      policy_growth_pct > 500 ~ 500,
      policy_growth_pct < -100 ~ -100,
      TRUE ~ policy_growth_pct
    )
  )
print(paste("Match rate:", round(sum(!is.na(exposure_with_centroids$total_assessed_value)) / nrow(exposure_with_centroids) * 100, 1), "%"))

# ============================================
# PART 3: MAP VISUALIZATIONS
# ============================================

# 3.1 Download California ZCTA boundaries
print("Downloading California ZCTA boundaries... (this may take a minute the first time)")

ca_zctas <- zctas(year = 2010, cb = TRUE) %>%
  filter(
    substr(ZCTA5, 1, 1) == "9",
    as.numeric(ZCTA5) >= 90000 & as.numeric(ZCTA5) <= 96199
  ) %>%
  mutate(ZIP = ZCTA5)

print(paste("✅ Downloaded", nrow(ca_zctas), "ZCTA boundaries for California"))

# 3.2 Join data to map - include ALL columns needed for maps
ca_map_data <- ca_zctas %>%
  left_join(
    exposure_with_centroids %>%
      select(
        ZIP_clean, 
        Exposure2025_clean, Exposure2021_clean, 
        exposure_growth, exposure_growth_pct_capped,
        policy_growth_abs, policy_growth_pct, policy_growth_pct_capped,
        Policies2025_clean, Policies2021_clean
      ),
    by = c("ZIP" = "ZIP_clean")
  )

print(paste("ZIPs matched to map:", sum(!is.na(ca_map_data$Exposure2025_clean)), "out of", nrow(ca_map_data)))

# Verify policy columns exist in map data
print("Columns available in ca_map_data:")
print(names(ca_map_data))

# ============================================
# 3.3 MAP: EXPOSURE GROWTH (ABSOLUTE)
# ============================================

map_exposure_growth <- ggplot(ca_map_data) +
  geom_sf(aes(fill = exposure_growth), color = "white", size = 0.05) +
  scale_fill_gradient2(
    low = "#2c7bb6",
    mid = "#ffffbf",
    high = "#d7191c",
    midpoint = 0,
    name = "Exposure\nGrowth",
    na.value = "gray90",
    labels = dollar_format(scale = 1e-6, suffix = "M")
  ) +
  coord_sf(crs = 3310) +
  labs(
    title = "California FAIR Plan Exposure Growth by ZIP Code",
    subtitle = "Absolute growth in insured value (2021-2025)",
    caption = "Source: California FAIR Plan exposure data"
  ) +
  theme_void() +
  theme(
    plot.title = element_text(face = "bold", size = 16, margin = margin(b = 5)),
    plot.subtitle = element_text(size = 11, color = "gray40", margin = margin(b = 10)),
    plot.caption = element_text(size = 8, color = "gray50", margin = margin(t = 10)),
    legend.position = "right",
    legend.title = element_text(size = 10, face = "bold"),
    legend.text = element_text(size = 9),
    legend.key.height = unit(1.5, "cm")
  )

print(map_exposure_growth)

# ============================================
# 3.4 MAP: EXPOSURE GROWTH RATE (%)
# ============================================

map_exposure_growth_pct <- ggplot(ca_map_data) +
  geom_sf(aes(fill = exposure_growth_pct_capped), color = "white", size = 0.05) +
  scale_fill_gradient2(
    low = "#2c7bb6",
    mid = "#ffffbf",
    high = "#d7191c",
    midpoint = 0,
    name = "Growth\nRate (%)",
    na.value = "gray90",
    limits = c(-100, 500),
    labels = comma_format(accuracy = 1)
  ) +
  coord_sf(crs = 3310) +
  labs(
    title = "California FAIR Plan Exposure Growth Rate by ZIP Code",
    subtitle = "Percent change in insured value (2021-2025)",
    caption = "Note: Growth rates capped at 500% for visualization."
  ) +
  theme_void() +
  theme(
    plot.title = element_text(face = "bold", size = 16, margin = margin(b = 5)),
    plot.subtitle = element_text(size = 11, color = "gray40", margin = margin(b = 10)),
    plot.caption = element_text(size = 8, color = "gray50", margin = margin(t = 10)),
    legend.position = "right",
    legend.title = element_text(size = 10, face = "bold"),
    legend.text = element_text(size = 9),
    legend.key.height = unit(1.5, "cm")
  )

print(map_exposure_growth_pct)

# ============================================
# 3.5 MAP: CATEGORICAL EXPOSURE
# ============================================

ca_map_data <- ca_map_data %>%
  mutate(
    exposure_category = case_when(
      is.na(Exposure2025_clean) ~ "No Data",
      Exposure2025_clean < 1e6 ~ "< $1M",
      Exposure2025_clean < 10e6 ~ "$1M - $10M",
      Exposure2025_clean < 50e6 ~ "$10M - $50M",
      Exposure2025_clean < 100e6 ~ "$50M - $100M",
      Exposure2025_clean < 500e6 ~ "$100M - $500M",
      Exposure2025_clean < 1e9 ~ "$500M - $1B",
      TRUE ~ "> $1B"
    ),
    exposure_category = factor(
      exposure_category,
      levels = c("No Data", "< $1M", "$1M - $10M", "$10M - $50M", 
                 "$50M - $100M", "$100M - $500M", "$500M - $1B", "> $1B")
    )
  )

exposure_colors <- c(
  "No Data" = "gray90",
  "< $1M" = "#f7fcf5",
  "$1M - $10M" = "#ccebc5",
  "$10M - $50M" = "#a8ddb5",
  "$50M - $100M" = "#7bccc4",
  "$100M - $500M" = "#4eb3d3",
  "$500M - $1B" = "#2b8cbe",
  "> $1B" = "#084081"
)

map_exposure_categorical <- ggplot(ca_map_data) +
  geom_sf(aes(fill = exposure_category), color = "white", size = 0.05) +
  scale_fill_manual(
    values = exposure_colors,
    name = "Exposure (2025)",
    na.value = "gray90",
    drop = FALSE
  ) +
  coord_sf(crs = 3310) +
  labs(
    title = "California FAIR Plan Exposure by ZIP Code (2025)",
    subtitle = "Categorical view of total insured value in the residual market",
    caption = "Source: California FAIR Plan exposure data"
  ) +
  theme_void() +
  theme(
    plot.title = element_text(face = "bold", size = 16, margin = margin(b = 5)),
    plot.subtitle = element_text(size = 11, color = "gray40", margin = margin(b = 10)),
    plot.caption = element_text(size = 8, color = "gray50", margin = margin(t = 10)),
    legend.position = "right",
    legend.title = element_text(size = 10, face = "bold"),
    legend.text = element_text(size = 8),
    legend.key.height = unit(0.6, "cm")
  )

print(map_exposure_categorical)

# ============================================
# 3.6 MAP: POLICY GROWTH (ABSOLUTE)
# ============================================

map_policy_growth_abs <- ggplot(ca_map_data) +
  geom_sf(aes(fill = policy_growth_abs), color = "white", size = 0.05) +
  scale_fill_gradient2(
    low = "#2c7bb6",
    mid = "#ffffbf",
    high = "#d7191c",
    midpoint = 0,
    name = "Policy\nGrowth",
    na.value = "gray90",
    labels = comma_format(accuracy = 1)
  ) +
  coord_sf(crs = 3310) +
  labs(
    title = "California FAIR Plan Policy Growth by ZIP Code",
    subtitle = "Absolute growth in number of policies (2021-2025)",
    caption = "Source: California FAIR Plan policy count data"
  ) +
  theme_void() +
  theme(
    plot.title = element_text(face = "bold", size = 16, margin = margin(b = 5)),
    plot.subtitle = element_text(size = 11, color = "gray40", margin = margin(b = 10)),
    plot.caption = element_text(size = 8, color = "gray50", margin = margin(t = 10)),
    legend.position = "right",
    legend.title = element_text(size = 10, face = "bold"),
    legend.text = element_text(size = 9),
    legend.key.height = unit(1.5, "cm")
  )

print(map_policy_growth_abs)

# ============================================
# 3.7 MAP: POLICY GROWTH RATE (%)
# ============================================

map_policy_growth_pct <- ggplot(ca_map_data) +
  geom_sf(aes(fill = policy_growth_pct_capped), color = "white", size = 0.05) +
  scale_fill_gradient2(
    low = "#2c7bb6",
    mid = "#ffffbf",
    high = "#d7191c",
    midpoint = 0,
    name = "Policy\nGrowth\nRate (%)",
    na.value = "gray90",
    labels = comma_format(accuracy = 1),
    limits = c(-100, 500)
  ) +
  coord_sf(crs = 3310) +
  labs(
    title = "California FAIR Plan Policy Growth Rate by ZIP Code",
    subtitle = "Percent change in number of policies (2021-2025)",
    caption = "Note: Growth rates capped at 500% for visualization."
  ) +
  theme_void() +
  theme(
    plot.title = element_text(face = "bold", size = 16, margin = margin(b = 5)),
    plot.subtitle = element_text(size = 11, color = "gray40", margin = margin(b = 10)),
    plot.caption = element_text(size = 8, color = "gray50", margin = margin(t = 10)),
    legend.position = "right",
    legend.title = element_text(size = 10, face = "bold"),
    legend.text = element_text(size = 9),
    legend.key.height = unit(1.5, "cm")
  )

print(map_policy_growth_pct)

# ============================================
# 3.8 MAP: CATEGORICAL POLICY GROWTH RATE
# ============================================

ca_map_data <- ca_map_data %>%
  mutate(
    policy_growth_category = case_when(
      is.na(policy_growth_pct) ~ "No Data",
      policy_growth_pct < 0 ~ "Negative",
      policy_growth_pct < 50 ~ "0-50%",
      policy_growth_pct < 100 ~ "50-100%",
      policy_growth_pct < 200 ~ "100-200%",
      policy_growth_pct < 500 ~ "200-500%",
      TRUE ~ ">500%"
    ),
    policy_growth_category = factor(
      policy_growth_category,
      levels = c("No Data", "Negative", "0-50%", "50-100%", 
                 "100-200%", "200-500%", ">500%")
    )
  )

policy_colors <- c(
  "No Data" = "gray90",
  "Negative" = "#2c7bb6",
  "0-50%" = "#abd9e9",
  "50-100%" = "#ffffbf",
  "100-200%" = "#fdae61",
  "200-500%" = "#d7191c",
  ">500%" = "#800000"
)

map_policy_categorical <- ggplot(ca_map_data) +
  geom_sf(aes(fill = policy_growth_category), color = "white", size = 0.05) +
  scale_fill_manual(
    values = policy_colors,
    name = "Policy\nGrowth\nRate",
    na.value = "gray90",
    drop = FALSE
  ) +
  coord_sf(crs = 3310) +
  labs(
    title = "California FAIR Plan Policy Growth Rate by ZIP Code",
    subtitle = "Categorical view of percent change in policies (2021-2025)",
    caption = "Source: California FAIR Plan policy count data"
  ) +
  theme_void() +
  theme(
    plot.title = element_text(face = "bold", size = 16, margin = margin(b = 5)),
    plot.subtitle = element_text(size = 11, color = "gray40", margin = margin(b = 10)),
    plot.caption = element_text(size = 8, color = "gray50", margin = margin(t = 10)),
    legend.position = "right",
    legend.title = element_text(size = 10, face = "bold"),
    legend.text = element_text(size = 8),
    legend.key.height = unit(0.6, "cm")
  )

print(map_policy_categorical)

# ============================================
# PART 4: SAVE ALL MAPS
# ============================================

all_maps <- list(
  exposure_growth = map_exposure_growth,
  exposure_growth_pct = map_exposure_growth_pct,
  exposure_categorical = map_exposure_categorical,
  policy_growth_abs = map_policy_growth_abs,
  policy_growth_pct = map_policy_growth_pct,
  policy_categorical = map_policy_categorical
)

for (name in names(all_maps)) {
  ggsave(
    filename = paste0("ca_", name, "_map.png"),
    plot = all_maps[[name]],
    width = 12,
    height = 10,
    dpi = 300,
    bg = "white"
  )
  print(paste("✅ Saved: ca_", name, "_map.png", sep = ""))
}

print("All maps saved successfully!")


# ============================================
# TOP 10 ZIP CODE RISK ANALYSIS
# ============================================

# This script builds on your existing pipeline:
# - ca_exposure_clean (cleaned exposure data)
# - ca_policy_clean (cleaned policy data)
# - exposure_with_centroids (joined data with centroids)
# - ca_map_data (spatial data)

library(dplyr)
library(ggplot2)
library(scales)
library(sf)
library(tidyr)
library(knitr)
library(kableExtra)

# ============================================
# PART 1: BUILD A COMPREHENSIVE ANALYSIS DATASET
# ============================================

# Use the already-joined data and select relevant columns
top10_analysis <- exposure_with_centroids %>%
  select(
    ZIP = ZIP_clean,
    Exposure2025 = Exposure2025_clean,
    Exposure2021 = Exposure2021_clean,
    exposure_growth,
    exposure_growth_pct,
    Policies2025 = Policies2025_clean,
    Policies2021 = Policies2021_clean,
    policy_growth_abs,
    policy_growth_pct,
    parcel_count,
    total_assessed_value,
    avg_assessed_value
  ) %>%
  filter(!is.na(Exposure2025) & Exposure2025 > 0) %>%
  mutate(
    # Derived risk metrics
    exposure_per_policy = ifelse(
      Policies2025 > 0, Exposure2025 / Policies2025, NA_real_
    ),
    # "Risk concentration" = how much of the ZIP's total assessed value
    # is in the FAIR Plan (a proxy for residual market dependence)
    fair_plan_share = ifelse(
      total_assessed_value > 0,
      Exposure2025 / total_assessed_value * 100,
      NA_real_
    )
  )

# ============================================
# PART 2: DEFINE THE TOP-10 "AT RISK" MEASURES
# ============================================

# Helper: pull top N by a given column, with a descriptive label
get_top10 <- function(df, col, label, n = 10) {
  df %>%
    filter(!is.na(.data[[col]])) %>%
    arrange(desc(.data[[col]])) %>%
    slice_head(n = n) %>%
    mutate(rank = row_number(), measure = label) %>%
    select(rank, measure, ZIP, value = all_of(col),
           Exposure2025, Policies2025, exposure_growth,
           policy_growth_abs, exposure_growth_pct, policy_growth_pct)
}

top10_list <- list(
  # Absolute exposure: where the most money is at risk right now
  "Largest 2025 Exposure ($)"      = get_top10(top10_analysis, "Exposure2025",
                                               "Largest 2025 Exposure ($)"),
  # Absolute growth: where exposure grew the most in dollars
  "Largest Absolute Exposure Growth ($)" = get_top10(top10_analysis, "exposure_growth",
                                                     "Largest Absolute Exposure Growth ($)"),
  # Percentage growth: fastest-growing exposure (min baseline to avoid noise)
  "Fastest Exposure Growth (%)"    = {
    top10_analysis %>%
      filter(Exposure2021 >= 1e6) %>%          # require $1M baseline
      filter(!is.na(exposure_growth_pct)) %>%
      arrange(desc(exposure_growth_pct)) %>%
      slice_head(n = 10) %>%
      mutate(rank = row_number(),
             measure = "Fastest Exposure Growth (%)") %>%
      select(rank, measure, ZIP, value = exposure_growth_pct,
             Exposure2025, Policies2025, exposure_growth,
             policy_growth_abs, exposure_growth_pct, policy_growth_pct)
  },
  # Largest policy count: most households in the residual market
  "Largest 2025 Policy Count"      = get_top10(top10_analysis, "Policies2025",
                                               "Largest 2025 Policy Count"),
  # Largest absolute policy growth
  "Largest Policy Count Growth"    = get_top10(top10_analysis, "policy_growth_abs",
                                               "Largest Policy Count Growth"),
  # Fastest policy growth (%)
  "Fastest Policy Growth (%)"      = {
    top10_analysis %>%
      filter(Policies2021 >= 100) %>%           # require 100 baseline policies
      filter(!is.na(policy_growth_pct)) %>%
      arrange(desc(policy_growth_pct)) %>%
      slice_head(n = 10) %>%
      mutate(rank = row_number(),
             measure = "Fastest Policy Growth (%)") %>%
      select(rank, measure, ZIP, value = policy_growth_pct,
             Exposure2025, Policies2025, exposure_growth,
             policy_growth_abs, exposure_growth_pct, policy_growth_pct)
  },
  # Highest exposure per policy (severity / high-value concentration)
  "Highest Exposure per Policy ($)" = get_top10(top10_analysis, "exposure_per_policy",
                                                "Highest Exposure per Policy ($)"),
  # Highest FAIR Plan share of local assessed value (residual dependence)
  "Highest FAIR Plan Share of Local Value (%)" = {
    top10_analysis %>%
      filter(!is.na(fair_plan_share)) %>%
      filter(parcel_count >= 100) %>%           # require decent sample
      arrange(desc(fair_plan_share)) %>%
      slice_head(n = 10) %>%
      mutate(rank = row_number(),
             measure = "Highest FAIR Plan Share of Local Value (%)") %>%
      select(rank, measure, ZIP, value = fair_plan_share,
             Exposure2025, Policies2025, exposure_growth,
             policy_growth_abs, exposure_growth_pct, policy_growth_pct)
  }
)

# Combine into a single data frame
top10_all <- bind_rows(top10_list)

# ============================================
# PART 3: PRINT TOP-10 TABLES (console view)
# ============================================

options(scipen = 999)

for (m in unique(top10_all$measure)) {
  cat("\n============================================\n")
  cat(m, "\n")
  cat("============================================\n")
  print(
    top10_all %>%
      filter(measure == m) %>%
      select(rank, ZIP, value) %>%
      mutate(value = round(value, 2)) %>%
      as.data.frame()
  )
}

# ============================================
# PART 4: THE "MASTER" AT-RISK TOP 10
# ============================================
# Composite risk score: standardize each metric, average, take top 10.
# This surfaces ZIPs that are simultaneously large, growing, and dense.

risk_metrics <- top10_analysis %>%
  filter(Policies2025 > 0, Exposure2021 >= 1e6) %>%
  mutate(
    z_exposure_2025   = scale(Exposure2025)[, 1],
    z_exposure_growth = scale(exposure_growth)[, 1],
    z_policy_growth   = scale(policy_growth_abs)[, 1],
    z_policy_2025     = scale(Policies2025)[, 1],
    z_exp_per_policy  = scale(exposure_per_policy)[, 1]
  ) %>%
  mutate(
    composite_risk = rowMeans(
      cbind(z_exposure_2025, z_exposure_growth, z_policy_growth,
            z_policy_2025, z_exp_per_policy),
      na.rm = TRUE
    )
  )

top10_master <- risk_metrics %>%
  arrange(desc(composite_risk)) %>%
  slice_head(n = 10) %>%
  mutate(rank = row_number()) %>%
  select(
    rank, ZIP, composite_risk,
    Exposure2025, exposure_growth, exposure_growth_pct,
    Policies2025, policy_growth_abs, policy_growth_pct,
    exposure_per_policy, fair_plan_share
  )

cat("\n\n============================================\n")
cat("MASTER TOP 10: COMPOSITE RISK SCORE\n")
cat("============================================\n")
print(
  top10_master %>%
    mutate(across(where(is.numeric), ~ round(.x, 2))) %>%
    as.data.frame()
)

# ============================================
# PART 5: VISUALIZE THE MASTER TOP 10
# ============================================

# 5.1 Horizontal bar: exposure growth (absolute $M)
plot_top10_exposure_growth <- top10_master %>%
  mutate(ZIP = factor(ZIP, levels = rev(ZIP))) %>%
  ggplot(aes(x = ZIP, y = exposure_growth / 1e6)) +
  geom_col(fill = "#4472C4", width = 0.7) +
  geom_text(aes(label = dollar(exposure_growth / 1e6, suffix = "M")),
            hjust = -0.1, size = 3.5) +
  coord_flip() +
  scale_y_continuous(
    labels = dollar_format(suffix = "M"),
    expand = expansion(mult = c(0, 0.15))
  ) +
  labs(
    title = "Top 10 At-Risk ZIP Codes: Absolute Exposure Growth (2021-2025)",
    subtitle = "Ranked by composite risk score (size + growth + density + severity)",
    x = NULL, y = "Exposure Growth ($)",
    caption = "Source: California FAIR Plan exposure data"
  ) +
  theme_minimal(base_size = 12) +
  theme(
    plot.title = element_text(face = "bold", size = 14),
    plot.subtitle = element_text(color = "gray40", size = 10),
    panel.grid.major.y = element_blank()
  )

print(plot_top10_exposure_growth)

# 5.2 Horizontal bar: policy growth (count)
plot_top10_policy_growth <- top10_master %>%
  mutate(ZIP = factor(ZIP, levels = rev(ZIP))) %>%
  ggplot(aes(x = ZIP, y = policy_growth_abs)) +
  geom_col(fill = "#4472C4", width = 0.7) +
  geom_text(aes(label = comma(policy_growth_abs)),
            hjust = -0.1, size = 3.5) +
  coord_flip() +
  scale_y_continuous(
    labels = comma_format(),
    expand = expansion(mult = c(0, 0.15))
  ) +
  labs(
    title = "Top 10 At-Risk ZIP Codes: Policy Count Growth (2021-2025)",
    subtitle = "Same composite-risk ranking",
    x = NULL, y = "New Policies Added",
    caption = "Source: California FAIR Plan policy count data"
  ) +
  theme_minimal(base_size = 12) +
  theme(
    plot.title = element_text(face = "bold", size = 14),
    plot.subtitle = element_text(color = "gray40", size = 10),
    panel.grid.major.y = element_blank()
  )

print(plot_top10_policy_growth)

# 5.3 Side-by-side: exposure vs. policy growth (%)
plot_top10_pct <- top10_master %>%
  select(ZIP, exposure_growth_pct, policy_growth_pct) %>%
  pivot_longer(
    cols = c(exposure_growth_pct, policy_growth_pct),
    names_to = "metric", values_to = "pct"
  ) %>%
  mutate(
    metric = recode(metric,
                    "exposure_growth_pct" = "Exposure Growth (%)",
                    "policy_growth_pct"   = "Policy Growth (%)"
    ),
    ZIP = factor(ZIP, levels = rev(top10_master$ZIP))
  ) %>%
  ggplot(aes(x = ZIP, y = pct, fill = metric)) +
  geom_col(position = position_dodge(width = 0.75), width = 0.7) +
  coord_flip() +
  scale_fill_manual(values = c("Exposure Growth (%)" = "#d7191c",
                               "Policy Growth (%)"   = "#2b8cbe")) +
  scale_y_continuous(labels = comma_format(suffix = "%")) +
  labs(
    title = "Top 10 At-Risk ZIP Codes: Percent Growth (2021-2025)",
    subtitle = "Exposure vs. policy count growth",
    x = NULL, y = "Percent Growth", fill = NULL,
    caption = "Note: Percentages capped for visualization clarity."
  ) +
  theme_minimal(base_size = 12) +
  theme(
    plot.title = element_text(face = "bold", size = 14),
    plot.subtitle = element_text(color = "gray40", size = 10),
    legend.position = "top",
    panel.grid.major.y = element_blank()
  )

print(plot_top10_pct)

# ============================================
# PART 6: MAP THE MASTER TOP 10
# ============================================

# Highlight the top-10 ZIPs on the California map
ca_map_top10 <- ca_map_data %>%
  mutate(
    is_top10 = ifelse(ZIP %in% top10_master$ZIP, "Top 10 At-Risk", "Other"),
    is_top10 = factor(is_top10, levels = c("Top 10 At-Risk", "Other"))
  )

map_top10 <- ggplot(ca_map_top10) +
  geom_sf(aes(fill = is_top10), color = "white", size = 0.05) +
  scale_fill_manual(
    values = c("Top 10 At-Risk" = "#d7191c", "Other" = "gray85"),
    name = NULL
  ) +
  coord_sf(crs = 3310) +
  labs(
    title = "California's Top 10 At-Risk ZIP Codes for FAIR Plan Exposure",
    subtitle = "Composite risk score = size + growth + density + severity",
    caption = "Source: California FAIR Plan exposure & policy data (2021-2025)"
  ) +
  theme_void() +
  theme(
    plot.title = element_text(face = "bold", size = 16, margin = margin(b = 5)),
    plot.subtitle = element_text(size = 11, color = "gray40", margin = margin(b = 10)),
    plot.caption = element_text(size = 8, color = "gray50", margin = margin(t = 10)),
    legend.position = "bottom",
    legend.text = element_text(size = 11)
  )

print(map_top10)

# ============================================
# PART 7: MAP THE MASTER TOP 10 WITH LABELS
# ============================================

# Add centroid coordinates for the top-10 ZIPs to label them on the map
top10_labels <- ca_map_data %>%
  filter(ZIP %in% top10_master$ZIP) %>%
  st_centroid() %>%
  st_coordinates() %>%
  as.data.frame() %>%
  bind_cols(
    ca_map_data %>%
      filter(ZIP %in% top10_master$ZIP) %>%
      st_drop_geometry() %>%
      select(ZIP)
  ) %>%
  left_join(
    top10_master %>% select(ZIP, rank, composite_risk),
    by = "ZIP"
  )

map_top10_labeled <- ggplot(ca_map_top10) +
  geom_sf(aes(fill = is_top10), color = "white", size = 0.05) +
  geom_sf(
    data = ca_map_data %>% filter(ZIP %in% top10_master$ZIP),
    fill = NA, color = "black", size = 0.4
  ) +
  geom_text(
    data = top10_labels,
    aes(x = X, y = Y, label = paste0("#", rank, " ", ZIP)),
    size = 2.8, fontface = "bold", color = "black",
    nudge_y = 8000
  ) +
  scale_fill_manual(
    values = c("Top 10 At-Risk" = "#d7191c", "Other" = "gray85"),
    name = NULL
  ) +
  coord_sf(crs = 3310) +
  labs(
    title = "California's Top 10 At-Risk ZIP Codes (Labeled)",
    subtitle = "Ranked by composite risk score",
    caption = "Source: California FAIR Plan exposure & policy data (2021-2025)"
  ) +
  theme_void() +
  theme(
    plot.title = element_text(face = "bold", size = 16, margin = margin(b = 5)),
    plot.subtitle = element_text(size = 11, color = "gray40", margin = margin(b = 10)),
    plot.caption = element_text(size = 8, color = "gray50", margin = margin(t = 10)),
    legend.position = "bottom",
    legend.text = element_text(size = 11)
  )

print(map_top10_labeled)

# ============================================
# PART 8: EXPORT RESULTS
# ============================================

# Save the master top-10 table
write.csv(
  top10_master,
  "top10_at_risk_zips_master.csv",
  row.names = FALSE
)

# Save all top-10 category tables
write.csv(
  top10_all,
  "top10_at_risk_zips_by_measure.csv",
  row.names = FALSE
)

# Save the full ranked dataset (useful for further analysis)
write.csv(
  risk_metrics %>%
    arrange(desc(composite_risk)) %>%
    mutate(across(where(is.numeric), ~ round(.x, 4))),
  "all_zips_composite_risk_ranked.csv",
  row.names = FALSE
)

# Save plots
ggsave("top10_exposure_growth.png", plot_top10_exposure_growth,
       width = 10, height = 7, dpi = 300, bg = "white")
ggsave("top10_policy_growth.png", plot_top10_policy_growth,
       width = 10, height = 7, dpi = 300, bg = "white")
ggsave("top10_pct_growth.png", plot_top10_pct,
       width = 10, height = 7, dpi = 300, bg = "white")
ggsave("top10_map.png", map_top10,
       width = 12, height = 10, dpi = 300, bg = "white")
ggsave("top10_map_labeled.png", map_top10_labeled,
       width = 12, height = 10, dpi = 300, bg = "white")

cat("\n✅ All top-10 analysis outputs saved.\n")
cat("   - top10_at_risk_zips_master.csv\n")
cat("   - top10_at_risk_zips_by_measure.csv\n")
cat("   - all_zips_composite_risk_ranked.csv\n")
cat("   - top10_exposure_growth.png\n")
cat("   - top10_policy_growth.png\n")
cat("   - top10_pct_growth.png\n")
cat("   - top10_map.png\n")
cat("   - top10_map_labeled.png\n")