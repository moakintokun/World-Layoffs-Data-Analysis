# World Layoffs Data Analysis | SQL Server & Power BI

**An end-to-end analytics project covering data cleaning, exploratory data analysis, statistical modelling, model validation and business intelligence.**

## 1. Project Overview

This project investigates reported workforce layoffs across companies, industries, countries, funding stages and time periods. It uses Microsoft SQL Server to transform raw records into an analytical dataset, examine historical patterns, assess the relationship between company funding and workforce reductions, and develop an exploratory regression model. Power BI provides the foundation for presenting the analysis to business stakeholders.

The project follows four complementary approaches to analytics:

| Analytics type | Application |
|---|---|
| Descriptive | Summarise reported layoffs, company rankings, industry contributions and historical trends. |
| Diagnostic | Explore associations between funding, company stage and layoff severity. |
| Predictive | Estimate the percentage of employees laid off using a univariate ordinary least squares (OLS) regression model. |
| Prescriptive | Evaluate model performance by company stage and identify when further evidence or a simpler baseline is preferable. |

## 2. Business Problem

Workforce reductions can indicate financial pressure, restructuring or changing market conditions. However, raw layoff records are often difficult to compare because of duplicate entries, inconsistent category labels, missing values and non-standard data types.

Business leaders, HR teams, workforce planners and market researchers require a reliable reporting framework to answer questions such as:

- Which companies and industries recorded the greatest number of layoffs?
- How have reported layoffs changed over time?
- Are funding levels associated with the number or proportion of employees laid off?
- How do workforce reductions differ across company funding stages?
- Can a simple regression model provide useful exploratory estimates compared with a baseline?

The analysis is intended to support evidence-based workforce planning, not to establish causation or predict whether an individual company will announce layoffs.

## 3. Project Objectives

- Preserve raw data and prepare a clean, consistently typed analytical dataset.
- Identify and remove duplicate records, standardise categories and address missing values.
- Apply completeness, validity and uniqueness checks.
- Analyse reported layoffs by company, industry, funding stage and time period.
- Calculate monthly trends, cumulative totals, growth rates and moving averages.
- Assess funding-related associations using Pearson correlation and logarithmic transformation.
- Build and evaluate an OLS regression model using a chronological training and testing split.
- Compare model performance against a baseline and produce stage-specific recommendations.
- Establish a Power BI semantic model for business reporting and visual communication.

## 4. Dataset Description

The dataset contains reported company layoff records with nine original fields. Each row represents a reported layoff record rather than a unique employee or necessarily a unique company.

| Field | Description | Cleaned SQL data type |
|---|---|---|
| `company` | Company name | NVARCHAR(MAX) |
| `location` | Location associated with the layoff | NVARCHAR(MAX) |
| `industry` | Industry classification | NVARCHAR(MAX) |
| `total_laid_off` | Reported number of employees laid off | INT |
| `percentage_laid_off` | Reported proportion of the workforce laid off, on a 0–1 scale | DECIMAL(18,10) |
| `date` | Date of the reported layoffs | DATE |
| `stage` | Company funding or development stage | NVARCHAR(MAX) |
| `country` | Country associated with the record | NVARCHAR(MAX) |
| `funds_raised_millions` | Reported funding raised, expressed in millions | DECIMAL(19,6) |

The database is named `world_layoffs`.

**Data provenance:** The original dataset, its licence and exact reporting period should be documented alongside the repository when the source is available. The exploratory SQL script calculates the number of records, distinct companies, countries and industries, and the earliest and latest dates.

## 5. Tools and Technologies

| Technology | Purpose |
|---|---|
| Microsoft SQL Server | Relational database, data transformation and analytical queries |
| SQL Server Management Studio (SSMS) | Query development, database management and validation |
| Transact-SQL (T-SQL) | CTEs, window functions, joins, aggregations, statistical calculations and reusable views |
| Power BI Desktop | Semantic modelling and business intelligence reporting |
| DAX | Business metric calculation, including total reported layoffs |
| GitHub | Project documentation, version control and portfolio presentation |

## 6. Project Architecture

```mermaid
flowchart TD
    A[Raw layoffs table] --> B[Staging and data cleaning]
    B --> C[Data quality checks]
    C --> D[Cleaned layoffs analysis view]
    D --> E[Exploratory data analysis]
    D --> F[OLS model training and testing]
    F --> G[Model evaluation and bounded predictions]
    G --> H[Stage-based decision support]
    D --> I[Power BI semantic model]
    G --> I
    H --> I
```

## 7. Data Cleaning Methodology

The [data cleaning script](World_Layoffs_Data_Cleaning.SQLQuery.sql) prepares the analytical dataset through the following steps.

### 7.1 Staging and duplicate removal

The workflow uses staging tables to separate transformations from the original `dbo.layoffs` table. A common table expression (CTE) assigns row numbers using `ROW_NUMBER()` and partitions records across all nine original fields. Records with a row number above one are identified as duplicates, and one copy of each distinct record is retained.

### 7.2 Standardisation

- Removed leading and trailing spaces from company names using `TRIM()`.
- Consolidated industry labels beginning with **Crypto** into a single category.
- Standardised the inconsistent country label **United States.** to **United States**.
- Examined distinct industry and country values to validate consistency.

### 7.3 Data type conversion

- Used `TRY_CONVERT()` to identify invalid date and numeric values.
- Converted dates from the expected US-format source strings into SQL Server's `DATE` type.
- Converted layoff counts to integers and percentages and funding amounts to decimals.
- Used `INFORMATION_SCHEMA.COLUMNS` to inspect the resulting schema.

### 7.4 Handling missing values

Blank strings and textual NULL markers in relevant fields are converted into genuine SQL NULL values. Missing industry classifications are populated only when records for the same company and country have exactly one known distinct industry. Where reliable information is unavailable, missing values remain unknown rather than being replaced with zero or an assumed category.

Records missing both the number and percentage of employees laid off are excluded from the analytical view.

### 7.5 Data quality testing

| Test | Validation rule |
|---|---|
| Completeness | Each analytical record has a reported layoff count, a reported percentage, or both. |
| Validity | Check for negative layoff counts, percentages outside 0–1, and negative funding amounts. |
| Uniqueness | Check for duplicate combinations across all nine original fields after cleaning. |
| Schema validation | Inspect data types and identify values that cannot be converted. |

The final reusable view, `dbo.layoffs_analysis`, provides a consistent foundation for downstream analysis. The validity and uniqueness queries are checks; passing results should be confirmed after executing the script.

## 8. Exploratory Data Analysis (EDA)

The [exploratory analysis script](World_Layoffs_Exploratory_Analysis.sql) investigates the scale, concentration, timing and financial characteristics of reported layoffs.

### 8.1 Descriptive analysis

- Dataset summary: total records, distinct companies, countries and industries.
- Total reported layoffs and largest individual reported layoff.
- Top ten companies by total reported layoffs.
- Industry-level totals and each industry's percentage contribution.
- Top five company ranks for each year, using `DENSE_RANK()` (ties may produce more than five companies).
- Annual and monthly reported layoff totals.

### 8.2 Time-series analysis

| Metric | Analytical purpose |
|---|---|
| Monthly and annual totals | Identify changes in reported workforce reductions over time. |
| Cumulative total | Track the accumulation of reported layoffs. |
| Month-on-month change | Compare totals with the immediately preceding calendar month. |
| Year-on-year change | Compare a month with the corresponding month one year earlier. |
| Three-month moving average | Smooth short-term fluctuations across three consecutive months. |

The SQL logic checks month continuity where appropriate and uses `NULLIF()` to avoid division by zero. Missing monthly observations are not automatically interpreted as zero layoffs.

### 8.3 Funding and company-stage analysis

Companies are grouped by funding stage and reported capital raised. Funding bands range from under 10 million to 1,000 million and above. The queries examine total layoffs, average layoffs per record, number of companies and average percentage of reported workforce reductions.

Pearson correlation is calculated for two outcomes:

- Total employees laid off.
- Percentage of employees laid off.

The analysis compares correlations using original funding amounts and log-transformed funding amounts, `LN(1 + funding)`, to explore whether the transformation helps describe relationships in a potentially skewed funding distribution.

## 9. Predictive Analytics and Model Evaluation

A simple OLS regression is implemented directly in SQL Server to estimate the percentage of a workforce laid off using log-transformed funding as the explanatory variable.

### 9.1 Model development

| Dataset | Date criterion |
|---|---|
| Training | Before 1 January 2022 |
| Testing | On or after 1 January 2022 |

Observations must have valid non-negative funding values and a non-null reported layoff percentage. The chronological split separates model training from subsequent evaluation.

The prediction equation recorded in the SQL script is:

```text
Predicted layoff percentage = 56.263676 − 5.424614 × LN(1 + funding in millions)
Baseline prediction         = 31.765625%
```

The negative coefficient indicates an inverse fitted association between log-transformed funding and the predicted layoff percentage. This is an association within the specified model, not evidence that funding prevents layoffs.

### 9.2 Performance evaluation

The model is compared against a historical-mean baseline using:

- **Mean Absolute Error (MAE):** average absolute prediction error in percentage points.
- **Root Mean Squared Error (RMSE):** prediction error with greater weight given to large errors.
- **R-squared:** model fit on the held-out test records, relative to their mean.
- **Invalid predictions:** estimated percentages outside the 0–100 range.

Predictions are also bounded between 0% and 100%, and adjusted MAE and RMSE are calculated. Bounded predictions are exposed in a reusable SQL view.

The recorded model coefficients are hard-coded in the prediction view; they should be refreshed after retraining the model with a new or modified dataset.

### 9.3 Prescriptive decision-support framework

The script evaluates bounded-model MAE against baseline MAE for each company stage.

| Decision rule | Recommended action |
|---|---|
| Fewer than 30 test observations | Collect more data before interpreting performance. |
| Model MAE is greater than or equal to baseline MAE | Review the model or retain the baseline. |
| At least 30 observations and lower model MAE | Consider the model for exploratory scenario analysis. |

This is a transparent decision rule, not a validated automated workforce decision system.

## 10. Power BI Visualisations

The [Power BI report file](Worldlayoffs%20Visuals.pbix) contains a semantic model whose layout includes four tables:

| Model table | Purpose |
|---|---|
| `layoffs_analysis` | Cleaned layoff records for descriptive analysis |
| `layoffs_model_validated` | Actual and predicted percentages for model evaluation |
| `layoffs_stage_performance` | Stage-level model performance and recommended actions |
| `DimDate` | Date dimension for time-based analysis |

The file also contains a DAX query defining the **Total Reported Layoffs** calculation:

```dax
Total Reported Layoffs =
SUM('layoffs_analysis'[total_laid_off])
```

### Recommended dashboard design

The supplied report contains a model and a default report page. Individual chart definitions were not present in the saved file. The following visuals are recommended for completing the report:

| Visual | Business question |
|---|---|
| KPI cards | How many layoffs, companies, countries and industries are represented? |
| Monthly line chart | How have reported layoffs and moving averages changed over time? |
| Ranked horizontal bar chart | Which companies and industries account for the largest reported totals? |
| Country comparison | How are reported layoffs distributed geographically? |
| Funding scatter plot | How does reported funding relate to layoff severity? |
| Actual vs predicted scatter plot | How closely do model predictions match observed percentages? |
| Stage performance matrix | Where does the regression outperform or underperform the baseline? |
| Date, industry, country and stage slicers | How do results vary across selected reporting segments? |

Once finished, add a dashboard screenshot to the repository with the filename `Dashboard.png` so readers can preview the report directly on GitHub.

## 11. Key Findings

The supplied scripts establish the following verifiable analytical outputs and insights:

- **A consistent analytical layer:** the cleaned view retains records with at least one reported layoff measure and provides a common foundation for subsequent analysis.
- **More informative trend analysis:** month-on-month and year-on-year comparisons, cumulative totals and moving averages distinguish temporal patterns from isolated events.
- **Funding association in the recorded model:** the fitted coefficient of **−5.424614** indicates that predicted layoff severity decreases as log-transformed funding increases in the specified regression.
- **Baseline comparison:** the script uses a historical-mean baseline of **31.765625%**, providing a benchmark against which the regression is evaluated.
- **Stage-specific model suitability:** the decision framework recognises that predictive usefulness may differ between company stages and that small samples warrant further evidence.

The scripts contain queries that calculate the actual top companies, industry rankings, overall totals, correlations and test-set performance metrics. Their output tables were not supplied separately, so those numerical results are not asserted here. Run the queries and add verified results to this section before presenting the repository as a completed empirical study.

## 12. Business Recommendations

1. **Monitor workforce trends regularly.** Establish recurring monthly and annual reporting to identify changes in reported workforce reductions.
2. **Segment workforce risk analysis.** Compare companies by industry, geography and funding stage rather than relying on a single aggregate measure.
3. **Improve data quality and governance.** Maintain consistent definitions, document unknown values, and rerun completeness, validity and uniqueness checks after each refresh.
4. **Use funding as one exploratory indicator.** Supplement funding information with revenue, profitability, cash flow, headcount and broader economic conditions before interpreting workforce risk.
5. **Benchmark predictive models.** Retain simpler methods where the regression does not improve held-out performance; investigate segments with insufficient observations.
6. **Communicate results responsibly.** Make coverage, missing data and uncertainty visible in reports. Use the findings for exploratory planning, not individual employee decisions.

## 13. Repository Structure

```text
World-Layoffs-Data-Analysis/
├── README.md
├── World_Layoffs_Data_Cleaning.SQLQuery.sql
├── World_Layoffs_Exploratory_Analysis.sql
└── Worldlayoffs Visuals.pbix
```

Suggested additions: a permitted copy or link to the original dataset, a dashboard screenshot, and exported SQL result tables.

## 14. How to Reproduce the Project

1. Install or access Microsoft SQL Server, SSMS and Power BI Desktop.
2. Create a database named `world_layoffs` and import the original dataset into `dbo.layoffs`.
3. Create and populate `dbo.layoffs_staging` from the raw nine-column table. Create an empty `dbo.layoffs_staging2` using the commented table definition in the cleaning script (including its additional `row_num` column).
4. Select the correct database before executing the cleaning script. Review the `DELETE`, `UPDATE` and `ALTER TABLE` statements carefully; run against a fresh staging copy, not a production database. Avoid re-running the insert into a populated second staging table.
5. Execute the data cleaning script and review the data quality check results.
6. Execute the exploratory analysis script and capture the descriptive statistics, trend analysis, correlations and model evaluation results. Confirm the stored prediction coefficients match the training output.
7. Open the PBIX in Power BI Desktop. Configure the database connection and credentials as needed, refresh the model, verify table relationships and complete the dashboard visuals.
8. Export the final dashboard screenshot and verified findings for inclusion in the repository.

## 15. Limitations and Future Improvements

- Reported events may not represent all layoffs; missing counts and percentages affect the coverage of individual analyses.
- Companies may appear in multiple records. Reported layoff totals are not necessarily counts of unique individuals.
- Average event-level percentages are not workforce-weighted rates. Workforce size is needed to calculate a properly weighted rate.
- Missing months and incomplete reporting periods may limit comparisons.
- Funding alone cannot establish causes or predict the probability of a layoff event. The model estimates severity among eligible reported events.
- The regression should be compared with alternative models and additional explanatory variables. Consider automated model retraining, a calendar-based time series and repeatable data pipeline tests.
- Dataset source, licence, coverage and measured outputs should be verified before publishing.

## 16. Conclusion

This project demonstrates a structured approach to transforming raw workforce layoff data into a reusable analytical model using SQL Server and a Power BI reporting foundation. It combines practical data engineering techniques, business intelligence, descriptive and diagnostic analysis, and statistically informed predictive and prescriptive analytics.

By applying data quality controls, window functions, statistical calculations, chronological model validation and transparent decision rules, the project illustrates how analytical methods can support more informed workforce planning while communicating the limitations of the underlying data and model.
