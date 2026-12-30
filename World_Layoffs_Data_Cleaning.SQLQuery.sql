-- Created by GitHub Copilot in SSMS - review carefully before executing

-- Data Cleaning

SELECT *
FROM [dbo].[layoffs];

-- Create and populate the staging table

---Data cleaning

SELECT *
FROM [dbo].[layoffs];

-- Review the staging table
SELECT *
FROM [dbo].[layoffs_staging];

-- Created by GitHub Copilot in SSMS - review carefully before executing

;WITH numbered_rows AS
(
SELECT *,
ROW_NUMBER() OVER (
PARTITION BY company, location,
industry, total_laid_off,
percentage_laid_off, [date],
stage, country,
funds_raised_millions
ORDER BY company
) AS row_num
FROM dbo.layoffs_staging
)
SELECT *
FROM numbered_rows
WHERE row_num > 1;

SELECT*
FROM layoffs_staging 
WHERE company = 'Casper';


;WITH numbered_rows AS
(
SELECT *,
ROW_NUMBER() OVER (
PARTITION BY company, location,
industry, total_laid_off,
percentage_laid_off, [date],
stage, country,
funds_raised_millions
ORDER BY company
) AS row_num
FROM dbo.layoffs_staging
)
DELETE 
FROM numbered_rows
WHERE row_num > 1;




USE [world_layoffs]
GO

/****** Object:  Table [dbo].[layoffs_staging]    Script Date: 20/12/2026 05:38:09 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

/*CREATE TABLE [dbo].[layoffs_staging2](
	[company] [nvarchar](max) NULL,
	[location] [nvarchar](max) NULL,
	[industry] [nvarchar](max) NULL,
	[total_laid_off] [nvarchar](50) NULL,
	[percentage_laid_off] [nvarchar](50) NULL,
	[date] [nvarchar](50) NULL,
	[stage] [nvarchar](max) NULL,
	[country] [nvarchar](max) NULL,
	[funds_raised_millions] [nvarchar](50) NULL,
	[row_num] BIGINT NULL
) ON [PRIMARY] TEXTIMAGE_ON [PRIMARY]
*/
GO

-- Insert non-duplicate records into staging2

;WITH numbered_rows AS
(
SELECT *,
ROW_NUMBER() OVER (
PARTITION BY company, location,
industry, total_laid_off,
percentage_laid_off, [date],
stage, country,
funds_raised_millions
ORDER BY company
) AS row_num
FROM dbo.layoffs_staging
)
INSERT INTO dbo.layoffs_staging2
SELECT *
FROM numbered_rows
WHERE row_num = 1;

SELECT *
FROM dbo.layoffs_staging2;

SELECT COUNT(*) AS tota_records 
FROM dbo.layoffs_staging2;

SELECT company, TRIM(company) AS cleaned_company
FROM dbo.layoffs_staging2;

UPDATE dbo.layoffs_staging2
SET company = TRIM(company); 

SELECT DISTINCT industry 
FROM  dbo.layoffs_staging2
ORDER BY industry;

SELECT *
FROM dbo.layoffs_staging2
WHERE industry LIKE 'Crypto%';

UPDATE dbo.layoffs_staging2
SET industry = 'Crypto'
WHERE industry LIKE 'Crypto%';

SELECT DISTINCT industry
FROM dbo.layoffs_staging2
ORDER BY industry; 

SELECT DISTINCT country 
FROM dbo.layoffs_staging2
ORDER BY country; 

SELECT DISTINCT country 
FROM dbo.layoffs_staging2
WHERE country LIKE 'United State%';

UPDATE dbo.layoffs_staging2
SET country = 'United States'
WHERE TRIM(Country) ='United States.';

SELECT DISTINCT country 
FROM dbo.layoffs_staging2
ORDER BY country; 

SELECT [date], 
       TRY_CONVERT(DATE, [date], 101) AS cleaned_date
FROM dbo.layoffs_staging2; 

SELECT [date]
FROM dbo.layoffs_staging2
WHERE NULLIF(NULLIF(TRIM([date]), ''), 'NULL') IS NOT NULL
AND TRY_CONVERT(DATE, [date], 101) IS NULL;

UPDATE dbo.layoffs_staging2
SET [date] = CONVERT(CHAR(8),
    TRY_CONVERT(DATE,
        NULLIF(NULLIF(TRIM([date]), ''), 'NULL'),
        101),
    112);

	ALTER TABLE dbo.layoffs_staging2
ALTER COLUMN [date] DATE NULL;

SELECT COLUMN_NAME, DATA_TYPE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'dbo'
AND TABLE_NAME = 'layoffs_staging2'
AND COLUMN_NAME = 'date';

UPDATE dbo.layoffs_staging2
SET total_laid_off =
    NULLIF(NULLIF(TRIM(total_laid_off), ''), 'NULL'),
    percentage_laid_off =
    NULLIF(NULLIF(TRIM(percentage_laid_off), ''), 'NULL'),
    funds_raised_millions =
    NULLIF(NULLIF(TRIM(funds_raised_millions), ''), 'NULL');

	SELECT *
FROM dbo.layoffs_staging2
WHERE
    (total_laid_off IS NOT NULL
    AND TRY_CONVERT(INT, total_laid_off) IS NULL)
OR
    (percentage_laid_off IS NOT NULL
    AND TRY_CONVERT(DECIMAL(18,10),
        percentage_laid_off) IS NULL)
OR
    (funds_raised_millions IS NOT NULL
    AND TRY_CONVERT(DECIMAL(19,6),
        funds_raised_millions) IS NULL);

ALTER TABLE dbo.layoffs_staging2
ALTER COLUMN total_laid_off INT NULL;

ALTER TABLE dbo.layoffs_staging2
ALTER COLUMN percentage_laid_off DECIMAL(18,10) NULL;

ALTER TABLE dbo.layoffs_staging2
ALTER COLUMN funds_raised_millions DECIMAL(19,6) NULL;

SELECT COLUMN_NAME, DATA_TYPE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'dbo'
AND TABLE_NAME = 'layoffs_staging2';

SELECT COUNT(*) AS total_records
FROM dbo.layoffs_staging2;

SELECT
COUNT(*) AS total_records,
COUNT(*) - COUNT(industry) AS missing_industry,
COUNT(*) - COUNT(total_laid_off) AS missing_layoffs,
COUNT(*) - COUNT(percentage_laid_off) AS missing_percentage,
COUNT(*) - COUNT([date]) AS missing_date,
COUNT(*) - COUNT(funds_raised_millions) AS missing_funding
FROM dbo.layoffs_staging2;

UPDATE dbo.layoffs_staging2
SET industry = NULLIF(NULLIF(TRIM(industry), ''), 'NULL');

SELECT company, location, industry, country
FROM dbo.layoffs_staging2
WHERE industry IS NULL; 

SELECT
t1.company,
t1.location,
t1.industry AS missing_industry,
t2.industry AS available_industry
FROM dbo.layoffs_staging2 t1
JOIN dbo.layoffs_staging2 t2
ON t1.company = t2.company
AND t1.country = t2.country
WHERE t1.industry IS NULL
AND t2.industry IS NOT NULL;

-- Populate missing industry values

;WITH known_industries AS
(
    SELECT company, country,
           MIN(industry) AS industry
    FROM dbo.layoffs_staging2
    WHERE industry IS NOT NULL
    GROUP BY company, country
    HAVING COUNT(DISTINCT industry) = 1
)
UPDATE t1
SET industry = t2.industry
FROM dbo.layoffs_staging2 t1
JOIN known_industries t2
    ON t1.company = t2.company
    AND t1.country = t2.country
WHERE t1.industry IS NULL;
SELECT *
FROM dbo.layoffs_staging2
WHERE industry IS NULL; 

SELECT company, location, industry, country
FROM dbo.layoffs_staging2
WHERE company LIKE '%Bally%';

SELECT*
FROM dbo.layoffs_staging2
WHERE total_laid_off IS NULL 
AND percentage_laid_off IS NULL; 

SELECT COUNT(*) AS missing_both 
FROM dbo.layoffs_staging2
WHERE total_laid_off IS NULL
AND percentage_laid_off IS NULL; 
-- Create a cleaned view for analysis
GO
CREATE OR ALTER VIEW dbo.layoffs_analysis AS

SELECT company,
       location,
       industry,
       total_laid_off,
       percentage_laid_off,
       [date],
       stage,
       country,
       funds_raised_millions
FROM dbo.layoffs_staging2
WHERE total_laid_off IS NOT NULL
OR percentage_laid_off IS NOT NULL;

GO

SELECT COUNT(*) AS total_records
FROM dbo.layoffs_analysis;
SELECT *
FROM dbo.layoffs_analysis;
-- Data quality test: Completeness

SELECT COUNT(*) AS failed_records
FROM dbo.layoffs_analysis
WHERE total_laid_off IS NULL
AND percentage_laid_off IS NULL;
-- Data quality test: Validity

SELECT *
FROM dbo.layoffs_analysis
WHERE total_laid_off < 0
OR percentage_laid_off < 0
OR percentage_laid_off > 1
OR funds_raised_millions < 0;
-- Data quality test: Uniqueness

SELECT company, location, industry,
       total_laid_off, percentage_laid_off,
       [date], stage, country,
       funds_raised_millions,
       COUNT(*) AS duplicate_count
FROM dbo.layoffs_analysis
GROUP BY company, location, industry,
         total_laid_off, percentage_laid_off,
         [date], stage, country,
         funds_raised_millions
HAVING COUNT(*) > 1;
