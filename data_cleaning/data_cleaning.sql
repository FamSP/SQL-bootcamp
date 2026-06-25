-- ============================================================
-- SQL Data Cleaning - Layoffs Dataset
-- ============================================================
-- Topics covered:
--   1. Remove Duplicates
--   2. Standardize the Data
--   3. Handle Null / Blank Values
--   4. Remove Unnecessary Columns
-- ============================================================


-- ============================================================
-- STEP 0 : ดู raw data
-- ============================================================

SELECT *
FROM layoffs_staging;


-- ============================================================
-- STEP 1 : REMOVE DUPLICATES
-- ============================================================
-- ใช้ Window Function ROW_NUMBER() + PARTITION BY ทุก column
-- ถ้า row_num > 1 แปลว่าเป็น duplicate

-- ตรวจสอบเบื้องต้น (partition บางส่วน)
SELECT *,
    ROW_NUMBER() OVER (
        PARTITION BY company, industry, total_laid_off, `date`
    ) AS row_num
FROM layoffs_staging;

-- ตรวจสอบแบบ full columns ผ่าน CTE
WITH duplicate_cte AS (
    SELECT *,
        ROW_NUMBER() OVER (
            PARTITION BY company, industry, location, total_laid_off,
                         percentage_laid_off, `date`, stage, country,
                         funds_raised_millions
        ) AS row_num
    FROM layoffs_staging
)
SELECT *
FROM duplicate_cte
WHERE row_num > 1;

-- ตรวจสอบตัวอย่าง company ที่สงสัย
SELECT *
FROM layoffs_staging
WHERE company = 'Casper';

-- NOTE: MySQL ไม่รองรับ DELETE จาก CTE โดยตรง
-- วิธีแก้ : สร้าง staging table ใหม่พร้อม row_num column

CREATE TABLE `layoffs_staging2` (
    `company`               TEXT,
    `location`              TEXT,
    `industry`              TEXT,
    `total_laid_off`        INT  DEFAULT NULL,
    `percentage_laid_off`   TEXT,
    `date`                  TEXT,
    `stage`                 TEXT,
    `country`               TEXT,
    `funds_raised_millions` INT  DEFAULT NULL,
    `row_num`               INT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Insert ข้อมูลพร้อม row_num
INSERT INTO layoffs_staging2
SELECT *,
    ROW_NUMBER() OVER (
        PARTITION BY company, industry, location, total_laid_off,
                     percentage_laid_off, `date`, stage, country,
                     funds_raised_millions
    ) AS row_num
FROM layoffs_staging;

-- ดู duplicates
SELECT *
FROM layoffs_staging2
WHERE row_num > 1;

-- ลบ duplicates
DELETE
FROM layoffs_staging2
WHERE row_num > 1;


-- ============================================================
-- STEP 2 : STANDARDIZE THE DATA
-- ============================================================

-- 2.1 ตัด whitespace หน้า-หลังออก (TRIM)
SELECT company, TRIM(company)
FROM layoffs_staging2;

UPDATE layoffs_staging2
SET company = TRIM(company);

-- 2.2 รวม industry ที่ใกล้เคียงกัน เช่น 'Crypto Currency', 'CryptoCurrency' → 'Crypto'
SELECT *
FROM layoffs_staging2
WHERE industry LIKE 'Crypto%';

UPDATE layoffs_staging2
SET industry = 'Crypto'
WHERE industry LIKE 'Crypto%';

-- ตรวจสอบ
SELECT *
FROM layoffs_staging2
WHERE industry = 'Crypto';

-- 2.3 ตัด trailing '.' ออกจาก country (เช่น 'United States.' → 'United States')
SELECT DISTINCT country, TRIM(TRAILING '.' FROM country)
FROM layoffs_staging2
ORDER BY 1;

UPDATE layoffs_staging2
SET country = TRIM(TRAILING '.' FROM country)
WHERE country LIKE 'United States%';

-- 2.4 แปลง date column จาก TEXT → DATE
-- pattern ของข้อมูล : '%m/%d/%Y'  (เช่น 03/12/2023)
SELECT `date`,
       STR_TO_DATE(`date`, '%m/%d/%Y')
FROM layoffs_staging2;

UPDATE layoffs_staging2
SET `date` = STR_TO_DATE(`date`, '%m/%d/%Y');

-- เปลี่ยน data type ของ column เป็น DATE จริงๆ
ALTER TABLE layoffs_staging2
MODIFY COLUMN `date` DATE;


-- ============================================================
-- STEP 3 : NULL VALUES OR BLANK VALUES
-- ============================================================

-- 3.1 เปลี่ยนค่าว่าง '' → NULL ก่อน เพื่อให้ JOIN / UPDATE แม่นยำขึ้น
UPDATE layoffs_staging2
SET industry = NULL
WHERE industry = '';

-- 3.2 ดูแถวที่ industry เป็น NULL หรือค่าว่าง
SELECT *
FROM layoffs_staging2
WHERE industry IS NULL
   OR industry = '';

-- 3.3 ตัวอย่าง : ดูข้อมูลของ Airbnb
SELECT *
FROM layoffs_staging2
WHERE company = 'Airbnb';

-- 3.4 ใช้ Self-Join เพื่อเติม industry ที่หายไปจาก row อื่นของ company เดียวกัน
SELECT t1.industry, t2.industry
FROM layoffs_staging2 t1
JOIN layoffs_staging2 t2
    ON  t1.company  = t2.company
    AND t1.location = t2.location
WHERE t1.industry IS NULL
  AND t2.industry IS NOT NULL;

-- 3.5 Update industry ที่ NULL ให้เติมจาก row อื่น
UPDATE layoffs_staging2 t1
JOIN layoffs_staging2 t2
    ON t1.company = t2.company
SET t1.industry = t2.industry
WHERE t1.industry IS NULL
  AND t2.industry IS NOT NULL;

-- 3.6 ดูแถวที่ทั้ง total_laid_off และ percentage_laid_off เป็น NULL (ข้อมูลไม่มีประโยชน์)
SELECT *
FROM layoffs_staging2
WHERE total_laid_off    IS NULL
  AND percentage_laid_off IS NULL;


-- ============================================================
-- STEP 4 : REMOVE UNNECESSARY ROWS & COLUMNS
-- ============================================================

-- 4.1 ลบแถวที่ไม่มีข้อมูลทั้งคู่
DELETE
FROM layoffs_staging2
WHERE total_laid_off    IS NULL
  AND percentage_laid_off IS NULL;

-- 4.2 ลบ column row_num ที่ใช้แค่ตอน cleaning
ALTER TABLE layoffs_staging2
DROP COLUMN row_num;

-- 4.3 ดูผลลัพธ์สุดท้าย
SELECT *
FROM layoffs_staging2;
