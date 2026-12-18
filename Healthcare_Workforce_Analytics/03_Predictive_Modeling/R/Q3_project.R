# =========================================================
# Healthcare employment regression analysis
#
# Models:
#   1. Multiple linear regression
#   2. Log-log regression with Duan's smearing correction
#   3. Gamma regression with a log link
#
# The script uses the same chronological 80/20 split and metric
# definitions as the Python notebook. All CSV and PNG outputs are
# saved in the Q3_Output folder.
# =========================================================

# ---------------------------------------------------------
# STEP 1: Load packages and data
# ---------------------------------------------------------

required_packages <- c("ggplot2", "dplyr", "tidyr")

for (package_name in required_packages) {
     if (!requireNamespace(package_name, quietly = TRUE)) {
          install.packages(package_name)
     }
}

library(ggplot2)
library(dplyr)
library(tidyr)

data_path <- "/Users/aprilpackard/MSBA_Eryilmaz_Evren/healthcare_employment_1990_2025.csv"

healthcare_data <- read.csv(
     data_path,
     stringsAsFactors = FALSE
)

healthcare_data$date <- as.Date(healthcare_data$date)

healthcare_data <- healthcare_data[
     order(healthcare_data$date),
]

row.names(healthcare_data) <- NULL

predictors <- c(
     "physician_offices",
     "outpatient_care",
     "home_health",
     "nursing_care",
     "ambulatory_care"
)

# All employment values must be positive for log-log and Gamma models.
stopifnot(
     all(healthcare_data$hospital > 0),
     all(as.matrix(healthcare_data[, predictors]) > 0)
)


# ---------------------------------------------------------
# STEP 2: Create the same chronological 80/20 split as Python
# ---------------------------------------------------------

# The Python notebook uses the first 80% of sorted observations
# for training and the final 20% for holdout testing.
cutoff <- as.integer(
     0.80 * nrow(healthcare_data)
)

training.df <- healthcare_data[
     1:cutoff,
]

holdout.df <- healthcare_data[
     (cutoff + 1):nrow(healthcare_data),
]

print(paste("Training rows:", nrow(training.df)))
print(paste("Holdout rows:", nrow(holdout.df)))


# ---------------------------------------------------------
# STEP 3: Create design matrices and OLS function
# ---------------------------------------------------------

# This matches Python's design() function:
# np.column_stack([np.ones(len(frame)), frame.to_numpy()])
x_training <- cbind(
     Intercept = 1,
     as.matrix(training.df[, predictors])
)

x_holdout <- cbind(
     Intercept = 1,
     as.matrix(holdout.df[, predictors])
)

y_training <- training.df$hospital
y_holdout <- holdout.df$hospital

# This approximates Python's np.linalg.lstsq().
ols <- function(matrix, outcome) {
     qr.solve(matrix, outcome)
}


# ---------------------------------------------------------
# STEP 4: Metric function
# ---------------------------------------------------------

# These formulas exactly match the Python notebook.
calculate_metrics <- function(actual, predicted) {

     residuals <- actual - predicted

     data.frame(
          RMSE = sqrt(mean(residuals^2)),
          MAE = mean(abs(residuals)),
          MAPE = 100 * mean(abs(residuals / actual)),
          R_squared = 1 -
               sum(residuals^2) /
               sum((actual - mean(actual))^2)
     )
}


# =========================================================
# MODEL 1: MULTIPLE LINEAR REGRESSION
# =========================================================

linear_coefficients <- ols(
     x_training,
     y_training
)

linear_training_predictions <- as.vector(
     x_training %*% linear_coefficients
)

linear_holdout_predictions <- as.vector(
     x_holdout %*% linear_coefficients
)


# =========================================================
# MODEL 2: LOG-LOG REGRESSION WITH DUAN'S SMEARING
# =========================================================

# Both the dependent variable and predictors are transformed with log().
log_x_training <- cbind(
     Intercept = 1,
     log(as.matrix(training.df[, predictors]))
)

log_x_holdout <- cbind(
     Intercept = 1,
     log(as.matrix(holdout.df[, predictors]))
)

log_y_training <- log(y_training)

log_coefficients <- ols(
     log_x_training,
     log_y_training
)

log_training_fitted <- as.vector(
     log_x_training %*% log_coefficients
)

log_training_residuals <- log_y_training - log_training_fitted

# Duan's smearing factor corrects retransformation bias when
# exponentiating log-scale predictions back to the original scale.
duan_smearing_factor <- mean(
     exp(log_training_residuals)
)

log_training_predictions <- exp(log_training_fitted) *
     duan_smearing_factor

log_holdout_predictions <- exp(
     as.vector(log_x_holdout %*% log_coefficients)
) * duan_smearing_factor

print(paste(
     "Duan smearing factor:",
     round(duan_smearing_factor, 6)
))


# =========================================================
# MODEL 3: GAMMA REGRESSION WITH LOG LINK
# =========================================================

# The Python notebook uses custom Gamma iteratively reweighted
# least squares. The original predictors are used here, not log
# predictors. This reproduces the Python Gamma calculation.
gamma_coefficients <- ols(
     x_training,
     log_y_training
)

for (iteration in 1:100) {

     eta <- as.vector(
          x_training %*% gamma_coefficients
     )

     gamma_mean <- exp(eta)

     working_outcome <- eta +
          (y_training - gamma_mean) / gamma_mean

     updated_coefficients <- ols(
          x_training,
          working_outcome
     )

     change <- max(
          abs(
               x_training %*%
                    (updated_coefficients - gamma_coefficients)
          )
     )

     gamma_coefficients <- updated_coefficients

     if (change < 1e-11) {
          break
     }
}

gamma_training_predictions <- exp(
     as.vector(x_training %*% gamma_coefficients)
)

gamma_holdout_predictions <- exp(
     as.vector(x_holdout %*% gamma_coefficients)
)

print(paste("Gamma iterations:", iteration))


# =========================================================
# TRAINING AND HOLDOUT METRICS
# =========================================================

training_metrics <- rbind(
     Linear_OLS = calculate_metrics(
          y_training,
          linear_training_predictions
     ),
     Log_log_OLS = calculate_metrics(
          y_training,
          log_training_predictions
     ),
     Gamma_GLM = calculate_metrics(
          y_training,
          gamma_training_predictions
     )
)

holdout_metrics <- rbind(
     Linear_OLS = calculate_metrics(
          y_holdout,
          linear_holdout_predictions
     ),
     Log_log_OLS = calculate_metrics(
          y_holdout,
          log_holdout_predictions
     ),
     Gamma_GLM = calculate_metrics(
          y_holdout,
          gamma_holdout_predictions
     )
)

training_metrics <- round(training_metrics, 4)
holdout_metrics <- round(holdout_metrics, 4)

print("Training metrics:")
print(training_metrics)

print("Holdout metrics:")
print(holdout_metrics)


# =========================================================
# VIF ANALYSIS
# =========================================================

# VIF measures how much the variance of a coefficient is inflated
# because a predictor can be explained by the other predictors.
#
# VIF = 1 / (1 - R-squared)
#
# A VIF near 1 indicates little multicollinearity.
# A VIF above 5 suggests possible multicollinearity.
# A VIF above 10 indicates severe multicollinearity.
#
# High VIF values do not automatically make prediction impossible.
# They do mean that individual coefficients should be interpreted
# cautiously because the predictors contain overlapping information.
#
# These healthcare employment variables have strong shared time trends.
# Therefore, the very high VIF scores are expected: increases in one
# healthcare employment category tend to occur alongside increases in
# the other categories. This makes individual predictor effects unstable
# even when the overall model has a high in-sample R-squared.

calculate_vif <- function(data, predictors) {

     vif_values <- numeric(length(predictors))
     names(vif_values) <- predictors

     for (target in predictors) {

          other_predictors <- predictors[
               predictors != target
          ]

          x_other <- cbind(
               Intercept = 1,
               as.matrix(data[, other_predictors])
          )

          y_target <- data[[target]]

          other_coefficients <- ols(
               x_other,
               y_target
          )

          residuals <- y_target -
               as.vector(x_other %*% other_coefficients)

          vif_values[target] <-
               sum((y_target - mean(y_target))^2) /
               sum(residuals^2)
     }

     vif_values
}

full_vif <- calculate_vif(
     healthcare_data,
     predictors
)

training_vif <- calculate_vif(
     training.df,
     predictors
)

vif_table <- data.frame(
     Predictor = predictors,
     Full_Data_VIF = as.numeric(full_vif),
     Training_VIF = as.numeric(training_vif)
)

vif_table$Full_Data_VIF <- round(
     vif_table$Full_Data_VIF,
     4
)

vif_table$Training_VIF <- round(
     vif_table$Training_VIF,
     4
)

print("VIF scores:")
print(vif_table)


# =========================================================
# CREATE CSV EXPORT TABLES
# =========================================================

holdout_predictions <- data.frame(
     date = holdout.df$date,
     Actual = y_holdout,
     Linear_OLS = linear_holdout_predictions,
     Log_log_OLS = log_holdout_predictions,
     Gamma_GLM = gamma_holdout_predictions
)

training_predictions <- data.frame(
     date = training.df$date,
     Actual = y_training,
     Linear_OLS = linear_training_predictions,
     Log_log_OLS = log_training_predictions,
     Gamma_GLM = gamma_training_predictions
)

holdout_residuals <- data.frame(
     date = holdout.df$date,
     Actual = y_holdout,
     Linear_Residual = y_holdout - linear_holdout_predictions,
     Log_log_Residual = y_holdout - log_holdout_predictions,
     Gamma_Residual = y_holdout - gamma_holdout_predictions
)

training_residuals <- data.frame(
     date = training.df$date,
     Actual = y_training,
     Linear_Residual = y_training - linear_training_predictions,
     Log_log_Residual = y_training - log_training_predictions,
     Gamma_Residual = y_training - gamma_training_predictions
)

coefficient_table <- rbind(
     Linear_OLS = linear_coefficients,
     Log_log_OLS = log_coefficients,
     Gamma_GLM = gamma_coefficients
)

coefficient_table <- data.frame(
     Model = row.names(coefficient_table),
     coefficient_table,
     row.names = NULL
)


# =========================================================
# CREATE OUTPUT FOLDER AND SAVE CSV FILES
# =========================================================

output_dir <- "Q3_Output"

if (!dir.exists(output_dir)) {
     dir.create(output_dir, recursive = TRUE)
}

write.csv(
     training_predictions,
     file.path(output_dir, "Q3_Training_Predictions.csv"),
     row.names = FALSE
)

write.csv(
     holdout_predictions,
     file.path(output_dir, "Q3_Holdout_Predictions.csv"),
     row.names = FALSE
)

write.csv(
     training_metrics,
     file.path(output_dir, "Q3_Training_Metrics.csv"),
     row.names = TRUE
)

write.csv(
     holdout_metrics,
     file.path(output_dir, "Q3_Holdout_Metrics.csv"),
     row.names = TRUE
)

write.csv(
     training_residuals,
     file.path(output_dir, "Q3_Training_Residuals.csv"),
     row.names = FALSE
)

write.csv(
     holdout_residuals,
     file.path(output_dir, "Q3_Holdout_Residuals.csv"),
     row.names = FALSE
)

write.csv(
     vif_table,
     file.path(output_dir, "Q3_VIF_Scores.csv"),
     row.names = FALSE
)

write.csv(
     coefficient_table,
     file.path(output_dir, "Q3_Model_Coefficients.csv"),
     row.names = FALSE
)

smearing_table <- data.frame(
     Correction = "Duan smearing factor",
     Value = duan_smearing_factor
)

write.csv(
     smearing_table,
     file.path(output_dir, "Q3_Duan_Smearing.csv"),
     row.names = FALSE
)


# =========================================================
# CREATE PNG PLOTS
# =========================================================

prediction_long <- holdout_predictions %>%
     pivot_longer(
          cols = c(Linear_OLS, Log_log_OLS, Gamma_GLM),
          names_to = "Model",
          values_to = "Predicted"
     )

actual_prediction_plot <- ggplot(
     prediction_long,
     aes(x = Actual, y = Predicted)
) +
     geom_point(color = "steelblue", size = 2, alpha = 0.75) +
     geom_abline(
          slope = 1,
          intercept = 0,
          color = "red",
          linetype = "dashed"
     ) +
     facet_wrap(~ Model, scales = "free") +
     labs(
          title = "Holdout Actual Versus Predicted Values",
          x = "Actual Hospital Employment",
          y = "Predicted Hospital Employment"
     ) +
     theme_minimal()

residual_long <- holdout_residuals %>%
     pivot_longer(
          cols = c(
               Linear_Residual,
               Log_log_Residual,
               Gamma_Residual
          ),
          names_to = "Model",
          values_to = "Residual"
     )

residual_plot <- ggplot(
     residual_long,
     aes(x = date, y = Residual, color = Model)
) +
     geom_line(linewidth = 0.8) +
     geom_hline(
          yintercept = 0,
          color = "black",
          linetype = "dashed"
     ) +
     facet_wrap(~ Model, scales = "free_y") +
     labs(
          title = "Holdout Residuals by Model",
          x = "Date",
          y = "Residual"
     ) +
     theme_minimal() +
     theme(legend.position = "none")

rmse_plot_data <- data.frame(
     Model = c("Linear", "Log-log", "Gamma"),
     RMSE = c(
          holdout_metrics["Linear_OLS", "RMSE"],
          holdout_metrics["Log_log_OLS", "RMSE"],
          holdout_metrics["Gamma_GLM", "RMSE"]
     )
)

rmse_plot <- ggplot(
     rmse_plot_data,
     aes(x = Model, y = RMSE, fill = Model)
) +
     geom_col(width = 0.65) +
     geom_text(
          aes(label = round(RMSE, 2)),
          vjust = -0.4
     ) +
     labs(
          title = "Holdout Model Accuracy",
          x = NULL,
          y = "Holdout RMSE"
     ) +
     theme_minimal() +
     theme(legend.position = "none")

vif_long <- vif_table %>%
     pivot_longer(
          cols = c(Full_Data_VIF, Training_VIF),
          names_to = "Dataset",
          values_to = "VIF"
     )

vif_plot <- ggplot(
     vif_long,
     aes(x = Predictor, y = VIF, fill = Dataset)
) +
     geom_col(position = "dodge") +
     geom_hline(
          yintercept = 10,
          color = "red",
          linetype = "dashed"
     ) +
     labs(
          title = "Variance Inflation Factor Scores",
          subtitle = "VIF above 10 indicates severe multicollinearity",
          x = "Predictor",
          y = "VIF"
     ) +
     theme_minimal() +
     theme(
          axis.text.x = element_text(angle = 30, hjust = 1)
     )

ggsave(
     file.path(output_dir, "Q3_Holdout_Actual_vs_Predicted.png"),
     actual_prediction_plot,
     width = 12,
     height = 6,
     dpi = 300
)

ggsave(
     file.path(output_dir, "Q3_Holdout_Residuals.png"),
     residual_plot,
     width = 12,
     height = 6,
     dpi = 300
)

ggsave(
     file.path(output_dir, "Q3_Holdout_RMSE_Comparison.png"),
     rmse_plot,
     width = 8,
     height = 6,
     dpi = 300
)

ggsave(
     file.path(output_dir, "Q3_VIF_Scores.png"),
     vif_plot,
     width = 10,
     height = 6,
     dpi = 300
)


# =========================================================
# FINAL INTERPRETATION COMMENTS
# =========================================================

# VIF interpretation:
# The VIF scores are high because the healthcare employment categories
# share strong time trends and therefore contain overlapping information.
# This creates multicollinearity. High VIF scores make individual
# coefficients less stable and make coefficient-level interpretation
# difficult, but they do not by themselves prevent prediction.
#
# Negative holdout R-squared interpretation:
# A negative holdout R-squared means the model made larger squared errors
# than a baseline that predicts the average hospital employment in the
# holdout period. It does not mean the calculation is invalid.
#
# Model selection:
# The model with the lowest holdout RMSE and MAE should be preferred for
# prediction. Based on the Python comparison, the log-log model with
# Duan's smearing correction is preferred because its holdout RMSE is
# approximately 242.6236, compared with approximately 729.9964 for the
# linear model and approximately 929.8039 for the Gamma model.
#
# The log-log model can still have a negative holdout R-squared because
# the holdout period has a different time pattern from the training period.
# Therefore, model selection should prioritize holdout prediction error,
# not training R-squared alone.

print("Saved files:")
print(list.files(output_dir))

