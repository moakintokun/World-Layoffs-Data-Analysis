USE world_layoffs;
GO

SELECT
    COUNT(*) AS total_records,
    COUNT(DISTINCT company) AS total_companies,
    COUNT(DISTINCT country) AS total_countries,
    COUNT(DISTINCT industry) AS total_industries,
    SUM(CAST(total_laid_off AS BIGINT)) AS total_reported_layoffs,
    MAX(total_laid_off) AS largest_single_layoff,
    COUNT(total_laid_off) AS records_with_layoff_count,
    MIN([date]) AS earliest_date,
    MAX([date]) AS latest_date
FROM dbo.layoffs_analysis;

SELECT TOP 10
    company,
    SUM(CAST(total_laid_off AS BIGINT)) AS total_layoffs
FROM dbo.layoffs_analysis
WHERE total_laid_off IS NOT NULL
GROUP BY company
ORDER BY total_layoffs DESC;

SELECT
    industry,
    SUM(CAST(total_laid_off AS BIGINT)) AS total_layoffs
FROM dbo.layoffs_analysis
WHERE total_laid_off IS NOT NULL
GROUP BY industry
ORDER BY total_layoffs DESC;
-- Total reported layoffs by year

SELECT YEAR([date]) AS layoff_year,
       SUM(CAST(total_laid_off AS BIGINT)) AS total_layoffs
FROM dbo.layoffs_analysis
WHERE [date] IS NOT NULL
AND total_laid_off IS NOT NULL
GROUP BY YEAR([date])
ORDER BY layoff_year;
-- Total reported layoffs by month

SELECT FORMAT([date], 'yyyy-MM') AS layoff_month,
       SUM(CAST(total_laid_off AS BIGINT)) AS total_layoffs
FROM dbo.layoffs_analysis
WHERE [date] IS NOT NULL
AND total_laid_off IS NOT NULL
GROUP BY FORMAT([date], 'yyyy-MM')
ORDER BY layoff_month;

-- Cumulative layoffs over time

;WITH monthly_layoffs AS
(
    SELECT FORMAT([date], 'yyyy-MM') AS layoff_month,
           SUM(CAST(total_laid_off AS BIGINT)) AS total_layoffs
    FROM dbo.layoffs_analysis
    WHERE [date] IS NOT NULL
    AND total_laid_off IS NOT NULL
    GROUP BY FORMAT([date], 'yyyy-MM')
)
SELECT layoff_month,
       total_layoffs,
       SUM(total_layoffs) OVER (
           ORDER BY layoff_month
           ROWS UNBOUNDED PRECEDING
       ) AS rolling_total
FROM monthly_layoffs
ORDER BY layoff_month;

-- Month-on-Month percentage change

;WITH monthly_layoffs AS
(
    SELECT DATEFROMPARTS(YEAR([date]),
                         MONTH([date]), 1) AS layoff_month,
           SUM(CAST(total_laid_off AS BIGINT)) AS total_layoffs
    FROM dbo.layoffs_analysis
    WHERE [date] IS NOT NULL
    AND total_laid_off IS NOT NULL
    GROUP BY DATEFROMPARTS(YEAR([date]), MONTH([date]), 1)
),
previous_month AS
(
    SELECT *,
           LAG(total_layoffs) OVER (
               ORDER BY layoff_month
           ) AS previous_month_layoffs,
           LAG(layoff_month) OVER (
               ORDER BY layoff_month
           ) AS previous_month_date
    FROM monthly_layoffs
)
SELECT layoff_month,
       total_layoffs,
       previous_month_layoffs,
       CASE
           WHEN DATEDIFF(MONTH, previous_month_date,
                         layoff_month) = 1
           THEN CAST(
               100.0 * (total_layoffs - previous_month_layoffs)
               / NULLIF(previous_month_layoffs, 0)
               AS DECIMAL(18,2))
       END AS mom_percentage_change
FROM previous_month
ORDER BY layoff_month;

-- Year-on-Year percentage change

;WITH monthly_layoffs AS
(
    SELECT DATEFROMPARTS(YEAR([date]),
                         MONTH([date]), 1) AS layoff_month,
           SUM(CAST(total_laid_off AS BIGINT)) AS total_layoffs
    FROM dbo.layoffs_analysis
    WHERE [date] IS NOT NULL
    AND total_laid_off IS NOT NULL
    GROUP BY DATEFROMPARTS(YEAR([date]), MONTH([date]), 1)
)
SELECT
    current_year.layoff_month,
    current_year.total_layoffs,
    previous_year.total_layoffs AS previous_year_layoffs,

    CAST(
        100.0 * (current_year.total_layoffs -
                 previous_year.total_layoffs)
        / NULLIF(previous_year.total_layoffs, 0)
        AS DECIMAL(18,2)
    ) AS yoy_percentage_change

FROM monthly_layoffs current_year

LEFT JOIN monthly_layoffs previous_year
    ON previous_year.layoff_month =
       DATEADD(YEAR, -1, current_year.layoff_month)

ORDER BY current_year.layoff_month;

-- Three-month moving average

;WITH monthly_layoffs AS
(
    SELECT DATEFROMPARTS(YEAR([date]),
                         MONTH([date]), 1) AS layoff_month,
           SUM(CAST(total_laid_off AS BIGINT)) AS total_layoffs
    FROM dbo.layoffs_analysis
    WHERE [date] IS NOT NULL
    AND total_laid_off IS NOT NULL
    GROUP BY DATEFROMPARTS(YEAR([date]), MONTH([date]), 1)
)
SELECT layoff_month,
       total_layoffs,

       CASE
           WHEN DATEDIFF(MONTH,
               LAG(layoff_month, 2) OVER (ORDER BY layoff_month),
               layoff_month) = 2
           THEN CAST(
               AVG(CAST(total_layoffs AS DECIMAL(19,2))) OVER (
                   ORDER BY layoff_month
                   ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
               ) AS DECIMAL(19,2))
       END AS moving_average_3_months

FROM monthly_layoffs
ORDER BY layoff_month;


-- Top five company rankings by year

;WITH company_year AS
(
    SELECT company,
           YEAR([date]) AS layoff_year,
           SUM(CAST(total_laid_off AS BIGINT)) AS total_layoffs
    FROM dbo.layoffs_analysis
    WHERE [date] IS NOT NULL
    AND total_laid_off IS NOT NULL
    GROUP BY company, YEAR([date])
),
company_ranking AS
(
    SELECT *,
           DENSE_RANK() OVER (
               PARTITION BY layoff_year
               ORDER BY total_layoffs DESC
           ) AS company_rank
    FROM company_year
)
SELECT *
FROM company_ranking
WHERE company_rank <= 5
ORDER BY layoff_year, company_rank, company;

-- Percentage contribution by industry

;WITH industry_totals AS
(
    SELECT COALESCE(industry, 'Unknown') AS industry,
           SUM(CAST(total_laid_off AS BIGINT)) AS total_layoffs
    FROM dbo.layoffs_analysis
    WHERE total_laid_off IS NOT NULL
    GROUP BY COALESCE(industry, 'Unknown')
)
SELECT industry,
       total_layoffs,

       SUM(total_layoffs) OVER () AS global_reported_layoffs,

       CAST(
           100.0 * total_layoffs /
           NULLIF(SUM(total_layoffs) OVER (), 0)
           AS DECIMAL(18,2)
       ) AS percentage_contribution

FROM industry_totals
ORDER BY percentage_contribution DESC;

-- Analyse layoffs by company funding stage

SELECT
    stage,
    COUNT(*) AS layoff_records,
    COUNT(DISTINCT company) AS number_of_companies,
    COUNT(total_laid_off) AS records_with_known_layoffs,

    SUM(CAST(total_laid_off AS BIGINT)) AS total_layoffs,

    CAST(
        AVG(CAST(total_laid_off AS DECIMAL(19,2)))
        AS DECIMAL(19,2)
    ) AS average_layoffs_per_record,

    COUNT(percentage_laid_off) AS records_with_known_percentage,

    CAST(
        AVG(percentage_laid_off) * 100
        AS DECIMAL(10,2)
    ) AS average_percentage_laid_off

FROM dbo.layoffs_analysis
GROUP BY stage
ORDER BY total_layoffs DESC;

-- Funding amount segmentation analysis

;WITH funding_groups AS
(
    SELECT *,
           CASE
               WHEN funds_raised_millions < 10
                   THEN 'Under 10 million'
               WHEN funds_raised_millions < 50
                   THEN '10-50 million'
               WHEN funds_raised_millions < 100
                   THEN '50-100 million'
               WHEN funds_raised_millions < 500
                   THEN '100-500 million'
               WHEN funds_raised_millions < 1000
                   THEN '500-1000 million'
               ELSE '1000 million and above'
           END AS funding_category
    FROM dbo.layoffs_analysis
    WHERE funds_raised_millions >= 0
)
SELECT
    funding_category,
    COUNT(*) AS layoff_records,
    COUNT(DISTINCT company) AS number_of_companies,
    COUNT(total_laid_off) AS known_layoff_counts,

    SUM(CAST(total_laid_off AS BIGINT)) AS total_layoffs,

    CAST(AVG(CAST(total_laid_off AS DECIMAL(19,2)))
         AS DECIMAL(19,2)) AS average_layoffs,

    COUNT(percentage_laid_off) AS known_percentages,

    CAST(AVG(percentage_laid_off) * 100
         AS DECIMAL(10,2)) AS average_percentage_laid_off

FROM funding_groups
GROUP BY funding_category
ORDER BY MIN(funds_raised_millions);

-- Pearson correlation analysis

;WITH paired_data AS
(
    SELECT
        v.metric,
        CAST(funds_raised_millions AS FLOAT) AS x,
        v.y
    FROM dbo.layoffs_analysis
    CROSS APPLY
    (
        VALUES
        ('Total layoffs', CAST(total_laid_off AS FLOAT)),
        ('Percentage laid off',
            CAST(percentage_laid_off AS FLOAT))
    ) v(metric, y)
    WHERE funds_raised_millions IS NOT NULL
    AND v.y IS NOT NULL
),
centred_data AS
(
    SELECT *,
           x - AVG(x) OVER (PARTITION BY metric) AS dx,
           y - AVG(y) OVER (PARTITION BY metric) AS dy
    FROM paired_data
)
SELECT
    metric,
    COUNT(*) AS sample_size,

    CAST(
        SUM(dx * dy) /
        NULLIF(SQRT(SUM(dx * dx) * SUM(dy * dy)), 0)
        AS DECIMAL(10,4)
    ) AS correlation_coefficient

FROM centred_data
GROUP BY metric;

-- Correlation using logarithmic funding amounts

;WITH paired_data AS
(
    SELECT
        v.metric,
        LOG(1.0 + CAST(funds_raised_millions AS FLOAT)) AS x,
        v.y
    FROM dbo.layoffs_analysis
    CROSS APPLY
    (
        VALUES
        ('Total layoffs', CAST(total_laid_off AS FLOAT)),
        ('Percentage laid off',
            CAST(percentage_laid_off AS FLOAT))
    ) v(metric, y)
    WHERE funds_raised_millions >= 0
    AND v.y IS NOT NULL
),
centred_data AS
(
    SELECT *,
           x - AVG(x) OVER (PARTITION BY metric) AS dx,
           y - AVG(y) OVER (PARTITION BY metric) AS dy
    FROM paired_data
)
SELECT
    metric,
    COUNT(*) AS sample_size,

    CAST(
        SUM(dx * dy) /
        NULLIF(SQRT(SUM(dx * dx) * SUM(dy * dy)), 0)
        AS DECIMAL(10,4)
    ) AS log_funding_correlation

FROM centred_data
GROUP BY metric;

-- Prepare training and testing datasets

SELECT
    CASE
        WHEN [date] < '20220101'
            THEN 'Training'
        ELSE 'Testing'
    END AS dataset_type,

    COUNT(*) AS total_observations,
    MIN([date]) AS earliest_date,
    MAX([date]) AS latest_date

FROM dbo.layoffs_analysis
WHERE funds_raised_millions >= 0
AND percentage_laid_off IS NOT NULL
AND [date] IS NOT NULL

GROUP BY
    CASE
        WHEN [date] < '20220101'
            THEN 'Training'
        ELSE 'Testing'
    END;

    -- Train the OLS linear regression model

;WITH training_data AS
(
    SELECT
        LOG(1.0 + CAST(funds_raised_millions AS FLOAT)) AS x,
        CAST(percentage_laid_off AS FLOAT) * 100 AS y
    FROM dbo.layoffs_analysis
    WHERE [date] < '20220101'
    AND funds_raised_millions >= 0
    AND percentage_laid_off IS NOT NULL
),
centred_data AS
(
    SELECT *,
           AVG(x) OVER () AS mean_x,
           AVG(y) OVER () AS mean_y
    FROM training_data
),
model_coefficients AS
(
    SELECT
        COUNT(*) AS training_observations,
        AVG(x) AS mean_x,
        AVG(y) AS mean_y,

        SUM((x - mean_x) * (y - mean_y))
        / NULLIF(SUM(SQUARE(x - mean_x)), 0)
        AS beta_1

    FROM centred_data
)
SELECT
    training_observations,

    CAST(mean_y - beta_1 * mean_x
         AS DECIMAL(18,6)) AS intercept,

    CAST(beta_1 AS DECIMAL(18,6)) AS regression_coefficient,

    CAST(mean_y AS DECIMAL(18,6)) AS baseline_prediction

FROM model_coefficients;

GO

CREATE OR ALTER VIEW dbo.layoffs_model_predictions AS

SELECT
    company,
    industry,
    stage,
    [date],
    funds_raised_millions,

    CAST(percentage_laid_off AS FLOAT) * 100
        AS actual_percentage,

    56.263676 - 5.424614 *
        LOG(1.0 + CAST(funds_raised_millions AS FLOAT))
        AS predicted_percentage,

    31.765625 AS baseline_prediction

FROM dbo.layoffs_analysis

WHERE [date] >= '20220101'
AND funds_raised_millions >= 0
AND percentage_laid_off IS NOT NULL;

GO

SELECT TOP 20
    company,
    [date],
    funds_raised_millions,
    actual_percentage,

    ROUND(predicted_percentage, 2)
        AS predicted_percentage,

    ROUND(actual_percentage - predicted_percentage, 2)
        AS prediction_error

FROM dbo.layoffs_model_predictions
ORDER BY [date], company;




-- Evaluate regression model performance

;WITH evaluation_data AS
(
    SELECT *,
           AVG(actual_percentage) OVER () AS test_mean
    FROM dbo.layoffs_model_predictions
)
SELECT
    COUNT(*) AS test_observations,

    CAST(AVG(ABS(actual_percentage - predicted_percentage))
        AS DECIMAL(10,2)) AS model_MAE,

    CAST(SQRT(AVG(SQUARE(actual_percentage - predicted_percentage)))
        AS DECIMAL(10,2)) AS model_RMSE,

    CAST(AVG(ABS(actual_percentage - baseline_prediction))
        AS DECIMAL(10,2)) AS baseline_MAE,

    CAST(SQRT(AVG(SQUARE(actual_percentage - baseline_prediction)))
        AS DECIMAL(10,2)) AS baseline_RMSE,

    CAST(
        1.0 - SUM(SQUARE(actual_percentage - predicted_percentage))
        / NULLIF(SUM(SQUARE(actual_percentage - test_mean)), 0)
        AS DECIMAL(10,4)) AS R_squared,

    SUM(CASE
        WHEN predicted_percentage < 0
        OR predicted_percentage > 100 THEN 1
        ELSE 0
    END) AS invalid_predictions

FROM evaluation_data;

-- Identify invalid model predictions

SELECT *
FROM dbo.layoffs_model_predictions
WHERE predicted_percentage < 0
OR predicted_percentage > 100;

-- Apply prediction boundaries

;WITH bounded_predictions AS
(
    SELECT *,
           CASE
               WHEN predicted_percentage < 0 THEN 0
               WHEN predicted_percentage > 100 THEN 100
               ELSE predicted_percentage
           END AS bounded_prediction
    FROM dbo.layoffs_model_predictions
)
SELECT
    COUNT(*) AS total_predictions,

    CAST(AVG(ABS(actual_percentage - bounded_prediction))
        AS DECIMAL(10,2)) AS adjusted_MAE,

    CAST(SQRT(AVG(SQUARE(actual_percentage - bounded_prediction)))
        AS DECIMAL(10,2)) AS adjusted_RMSE,

    SUM(CASE
        WHEN bounded_prediction < 0
        OR bounded_prediction > 100 THEN 1
        ELSE 0
    END) AS invalid_predictions

FROM bounded_predictions;

GO

CREATE OR ALTER VIEW dbo.layoffs_model_validated AS

SELECT *,
       CASE
           WHEN predicted_percentage < 0 THEN 0
           WHEN predicted_percentage > 100 THEN 100
           ELSE predicted_percentage
       END AS bounded_prediction

FROM dbo.layoffs_model_predictions;

GO

-- Prescriptive decision-support framework

;WITH stage_performance AS
(
    SELECT
        COALESCE(stage, 'Unknown') AS stage,
        COUNT(*) AS observations,

        AVG(ABS(actual_percentage - bounded_prediction))
            AS model_MAE,

        AVG(ABS(actual_percentage - baseline_prediction))
            AS baseline_MAE

    FROM dbo.layoffs_model_validated
    GROUP BY COALESCE(stage, 'Unknown')
)
SELECT
    stage,
    observations,
    ROUND(model_MAE, 2) AS model_MAE,
    ROUND(baseline_MAE, 2) AS baseline_MAE,

    CASE
        WHEN observations < 30
            THEN 'Collect more data'

        WHEN model_MAE >= baseline_MAE
            THEN 'Review model or retain baseline'

        ELSE 'Consider for exploratory scenario analysis'
    END AS recommended_action

FROM stage_performance
ORDER BY observations DESC;

GO

CREATE OR ALTER VIEW dbo.layoffs_stage_performance AS

WITH stage_performance AS
(
    SELECT
        COALESCE(NULLIF(NULLIF(TRIM(stage), ''), 'NULL'),
                 'Unknown') AS stage,

        COUNT(*) AS observations,

        AVG(ABS(actual_percentage - bounded_prediction))
            AS model_MAE,

        AVG(ABS(actual_percentage - baseline_prediction))
            AS baseline_MAE

    FROM dbo.layoffs_model_validated

    GROUP BY
        COALESCE(NULLIF(NULLIF(TRIM(stage), ''), 'NULL'),
                 'Unknown')
)
SELECT
    stage,
    observations,
    ROUND(model_MAE, 2) AS model_MAE,
    ROUND(baseline_MAE, 2) AS baseline_MAE,

    CASE
        WHEN observations < 30
            THEN 'Collect more data'
        WHEN model_MAE >= baseline_MAE
            THEN 'Review model or retain baseline'
        ELSE 'Consider for exploratory scenario analysis'
    END AS recommended_action

FROM stage_performance;

GO

SELECT *
FROM dbo.layoffs_stage_performance
ORDER BY observations DESC;

