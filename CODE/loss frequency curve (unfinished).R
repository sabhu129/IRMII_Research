
# ============================================================
# INSURANCE LOSS FREQUENCY CURVE
# Reusable framework for residual insurance market research
#
# Purpose:
#   1. Calculate claim exceedance frequencies at different
#      loss thresholds.
#   2. Normalize claim frequency by policy-years.
#   3. Calculate return periods.
#   4. Plot an empirical loss frequency curve.
#
# Required inputs:
#   claims.csv:
#       year, claim_id, incurred_loss
#
#   annual_exposure.csv:
#       year, policies_in_force
#
# IMPORTANT:
#   This script requires actual claims data to estimate an
#   empirical loss frequency curve. Synthetic data should
#   only be used to test the code.
# ============================================================

library(tidyverse)

# ------------------------------------------------------------
# 1. IMPORT DATA
# ------------------------------------------------------------

claims <- read_csv("claims.csv")
exposure <- read_csv("annual_exposure.csv")

# Check required columns
stopifnot(all(
  c("year", "claim_id", "incurred_loss") %in% names(claims)
))

stopifnot(all(
  c("year", "policies_in_force") %in% names(exposure)
))

# Clean and validate data
claims <- claims %>%
  mutate(
    year = as.integer(year),
    incurred_loss = as.numeric(incurred_loss)
  ) %>%
  filter(
    !is.na(year),
    !is.na(incurred_loss),
    incurred_loss >= 0
  )

exposure <- exposure %>%
  mutate(
    year = as.integer(year),
    policies_in_force = as.numeric(policies_in_force)
  ) %>%
  filter(
    !is.na(year),
    !is.na(policies_in_force),
    policies_in_force > 0
  )

# ------------------------------------------------------------
# 2. CHECK DATA COVERAGE
# ------------------------------------------------------------

# Check that every claims year has exposure data
missing_exposure_years <- setdiff(
  unique(claims$year),
  unique(exposure$year)
)

if (length(missing_exposure_years) > 0) {
  stop("Missing exposure data for claims years: ",
       paste(missing_exposure_years, collapse = ", "))
}

# Ensure one exposure observation per year
if (anyDuplicated(exposure$year)) {
  stop("Exposure data must have one row per year.")
}

# Ensure claim IDs are unique
if (anyDuplicated(claims$claim_id)) {
  stop("Claim IDs must be unique in this example.")
}

# ------------------------------------------------------------
# 3. CALCULATE TOTAL POLICY-YEARS
# ------------------------------------------------------------

total_policy_years <- sum(exposure$policies_in_force)

total_observation_years <- nrow(exposure)

# ------------------------------------------------------------
# 4. DEFINE LOSS THRESHOLDS
# ------------------------------------------------------------

# Thresholds can be changed depending on the market.
# All amounts should be expressed in consistent dollars.

loss_thresholds <- c(
  10000,
  25000,
  50000,
  100000,
  250000,
  500000,
  1000000,
  2500000,
  5000000
)

# ------------------------------------------------------------
# 5. CALCULATE EXCEEDANCE FREQUENCY
# ------------------------------------------------------------

loss_frequency <- tibble(
  loss_threshold = loss_thresholds
) %>%
  rowwise() %>%
  mutate(
    claims_exceeding = sum(
      claims$incurred_loss > loss_threshold
    ),
    
    # Annual claim frequency per policy-year
    frequency_per_policy_year =
      claims_exceeding / total_policy_years,
    
    # Portfolio-wide annual claim frequency
    frequency_per_year =
      claims_exceeding / total_observation_years,
    
    # Return period for an individual policy-year
    policy_return_period = ifelse(
      frequency_per_policy_year > 0,
      1 / frequency_per_policy_year,
      NA_real_
    ),
    
    # Average interval between portfolio claims above threshold
    portfolio_return_period = ifelse(
      frequency_per_year > 0,
      1 / frequency_per_year,
      NA_real_
    )
  ) %>%
  ungroup()

# Display results
print(loss_frequency)

# ------------------------------------------------------------
# 6. PLOT EMPIRICAL LOSS FREQUENCY CURVE
# ------------------------------------------------------------

frequency_plot <- ggplot(
  loss_frequency,
  aes(
    x = loss_threshold,
    y = frequency_per_policy_year
  )
) +
  geom_line() +
  geom_point() +
  scale_x_log10() +
  scale_y_log10() +
  labs(
    title = "Empirical Insurance Loss Frequency Curve",
    subtitle = "Claim exceedance frequency per policy-year",
    x = "Loss Threshold ($)",
    y = "Annual Frequency per Policy-Year"
  ) +
  theme_minimal()

print(frequency_plot)

# ------------------------------------------------------------
# 7. EXPORT RESULTS
# ------------------------------------------------------------

write_csv(
  loss_frequency,
  "loss_frequency_results.csv"
)

ggsave(
  "loss_frequency_curve.png",
  frequency_plot,
  width = 9,
  height = 6
)

# ------------------------------------------------------------
# END OF ANALYSIS
# ------------------------------------------------------------
