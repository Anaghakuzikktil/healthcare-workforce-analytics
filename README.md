# Healthcare Workforce Analytics & Predictive Modeling

## Project Overview
An end-to-end data analytics project examining U.S. healthcare employment trends and their relationship with hospital employment to support workforce planning, staffing and budgeting decisions.

## Tools & Technologies
- Python, R and Tableau
- REST API and JSON
- Pandas, NumPy and Statsmodels
- SciPy, Matplotlib and Seaborn
- Jupyter Notebook

## Dataset
- Source: U.S. Bureau of Labor Statistics (BLS) API v2.0
- Time period: January 1990 – December 2025
- Monthly observations: 432
- Numerical variables: 6
- Missing values: 0
- Duplicate dates: 0

## Project Workflow
1. API authentication and automated data extraction
2. Data cleaning, transformation and validation
3. Regression assumption testing
4. Predictive modeling using Python and R
5. Interactive Tableau dashboard development
6. Business insights and recommendations

## Key Findings
- Hospital employment increased by approximately 66.7% over the study period.
- Home healthcare experienced the highest employment growth at approximately 599%.
- Regression diagnostics revealed severe multicollinearity and positive autocorrelation.
- Log-log regression achieved the lowest test MAPE of 3.98% among the three evaluated models.
- Negative test R² values highlighted limitations in predictive generalization.

## Model Performance Comparison

The models were evaluated using a chronological
80/20 training and testing split.

| Model | RMSE | MAE | MAPE | Test R² |
|---|---:|---:|---:|---:|
| Multiple Linear Regression | 730.00 | 625.61 | 11.79% | -12.4029 |
| Log-Log Regression | 242.62 | 209.76 | 3.98% | -0.4806 |
| Gamma Regression | 929.80 | 805.31 | 15.12% | -20.7441 |

Log-log regression achieved the lowest prediction
errors among the three models. However, negative
test R² values indicate limited generalization,
highlighting the need for further model improvement.

## Interactive Tableau Dashboards

### 1. Healthcare Workforce Trends

Analyzes long-term employment growth, sector comparisons, annual employment changes, and COVID-19 disruption and recovery.

![Healthcare Workforce Trends](Healthcare_Workforce_Analytics/04_Tableau_Dashboards/Healthcare_Workforce_Trends.png)

### 2. Regression and Predictive Performance

Compares regression models using evaluation metrics, actual versus predicted employment, and prediction errors.

![Predictive Performance](Healthcare_Workforce_Analytics/04_Tableau_Dashboards/Regression_Predictive_Performance.png)

### 3. Regression Diagnostics

Visualizes regression assumptions, multicollinearity, residual patterns, and statistical diagnostics.

![Regression Diagnostics](Healthcare_Workforce_Analytics/04_Tableau_Dashboards/Regression_Diagnostics.png)

[Download Tableau Packaged Workbook](Healthcare_Workforce_Analytics/04_Tableau_Dashboards/Q4_Healthcare_Dashboard_Final.twbx)


## How to Run the Project

### 1. Prerequisites

- Python 3
- Jupyter Notebook
- R and RStudio
- Tableau Public or Tableau Desktop
- Free BLS API registration key

### 2. Install Python Dependencies

```bash
pip install pandas numpy requests python-dotenv statsmodels scipy matplotlib seaborn
```

### 3. API Configuration

Register for a free API key at:
https://data.bls.gov/registrationEngine/

Create a local `.env` file in the data collection
folder and add:

```env
BLS_API_KEY=your_api_key_here
```

API credentials are intentionally excluded from
this repository for security purposes.

### 4. Execute the Analysis

- Run the data collection notebook to retrieve
  healthcare employment data.
- Use the provided CSV dataset for regression
  diagnostics and predictive modeling.
- Update the dataset paths in the notebooks and
  R script as necessary.
- Run the regression assumption notebook.
- Execute the Python and R regression models.
- Open the packaged Tableau workbook (.twbx)
  to explore the interactive dashboards.

The provided CSV allows the analysis to be
performed without requesting fresh API data.

## My Contributions
As team lead, I managed project coordination, API integration, automated data collection, data validation, statistical analysis and the development of three interactive Tableau dashboards.

## Academic Project
California State University, Sacramento

MSBA 214 | December 2026

## Data Source
https://www.bls.gov/developers/
