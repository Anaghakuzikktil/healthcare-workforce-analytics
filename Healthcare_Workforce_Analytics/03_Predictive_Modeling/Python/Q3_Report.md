# Question 3. Predicting U.S. hospital employment

MSBA 214 group project

## Data and evaluation

The supplied U.S. Bureau of Labor Statistics CSV contains 432 monthly observations from January 1990 through December 2025. Hospital employment is the dependent variable. The predictors are employment in physician offices, outpatient care, home health, nursing care, and ambulatory care. Every employment series is measured in thousands.

Python and R fit each model on the first 345 months (January 1990–September 2018) and evaluate it on the final 87 months (October 2018–December 2025). This chronological split keeps later observations out of training and gives every model the same test period. Predictions use the observed values of the five predictors for each test month. A forecast made ahead of time would require those predictor values to be available or forecast separately.

## Variance inflation factors

To calculate the VIF for each predictor, we regressed it on the other four predictors with an intercept and calculated 1 / (1 − R²) from that auxiliary regression.

| Predictor | Full dataset VIF | Training VIF |
| --- | ---: | ---: |
| Physician offices | 761.39 | 7,750.50 |
| Outpatient care | 211.40 | 1,298.19 |
| Home health | 382.31 | 3,072.20 |
| Nursing care | 37.30 | 810.26 |
| Ambulatory care | 2,286.22 | 24,762.62 |

Every VIF exceeds the common rule-of-thumb threshold of 10 in both samples. Ambulatory care has the greatest overlap with the other predictors. The degree of overlap makes individual coefficients sensitive to the sample and to which predictors are included. We retained all five predictors in each model to meet the project requirements.

## Models and test accuracy

- **Multiple linear regression** used ordinary least squares with hospital employment and all five predictors in their original units.
- **Logarithmic regression** used ordinary least squares with the natural logarithm of hospital employment and the natural logarithms of all five predictors. Predictions were exponentiated and multiplied by the mean of the exponentiated training residuals (Duan’s smearing factor) to return to the original employment scale.
- **Gamma regression** used a generalized linear model with a log link for positive hospital employment. The five predictors entered the model in their original units, and the log link produced positive predictions on the employment scale.

| Model | RMSE (thousands) | MAE (thousands) | MAPE | Test R² |
| --- | ---: | ---: | ---: | ---: |
| Multiple linear regression | 730.00 | 625.61 | 11.79% | −12.4029 |
| Logarithmic regression | 242.62 | 209.76 | 3.98% | −0.4806 |
| Gamma regression | 929.80 | 805.31 | 15.12% | −20.7441 |

RMSE puts more weight on large errors. MAE gives the average absolute error, and MAPE gives that error relative to each month's observed employment. Test R² compares the sum of squared prediction errors with the sum of squared deviations from the observed test-period mean.

The logarithmic model had the lowest RMSE, MAE, and MAPE and the highest test R². Its predictions were off by about 210,000 jobs on average in absolute terms. All three test R² values were negative, meaning that each model had more squared error than the retrospective benchmark of predicting the observed test-period mean for every month. The plot shows that the linear and Gamma models substantially overpredicted hospital employment in the later test years. The evaluation covers one historical holdout and does not establish that this ranking will hold in another period. The severe multicollinearity and the residual autocorrelation found in Question 2 also call for caution when interpreting individual coefficients.

![Observed and predicted hospital employment in the test period](Q3_Actual_vs_Predicted.png)

## Part 3 video notes

Open the notebook, show the VIF table, and point to ambulatory care as the highest VIF. Then show the three model specifications and explain that each one used January 1990 through September 2018 for training and the same 87 later months for testing. On the results table, point to logarithmic regression’s RMSE of 242.62 thousand and MAPE of 3.98%, both the lowest of the three. Show how the plot supports the ranking and mention that every model had a negative test R².

## Reproduce the results

Keep the CSV alongside the code. Run all cells in `Q3_Regression.ipynb` with a Python 3 kernel and NumPy, pandas, and Matplotlib installed. Run `Rscript Q3_Regression.R` from this folder. The R script uses base R. Both implementations export VIFs, test metrics, and month-by-month predictions.
