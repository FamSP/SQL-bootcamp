# 🧹 SQL Data Cleaning — Layoffs Dataset

Practice project สำหรับฝึก Data Cleaning ด้วย MySQL  
โดยใช้ dataset Layoffs (บริษัทที่ปลดพนักงาน)

---

## 📋 Topics Covered

| Step | หัวข้อ | เทคนิคที่ใช้ |
|------|--------|-------------|
| 1 | Remove Duplicates | `ROW_NUMBER()`, Window Function, CTE |
| 2 | Standardize Data | `TRIM()`, `STR_TO_DATE()`, `ALTER TABLE` |
| 3 | Handle Null / Blank Values | Self JOIN, `UPDATE ... SET ... WHERE IS NULL` |
| 4 | Remove Unnecessary Columns | `DELETE`, `ALTER TABLE DROP COLUMN` |

---

## 📂 Files

```
📁 data_cleaning/
└── data_cleaning.sql   ← SQL script พร้อม comment ภาษาไทย
```

---

## 🔑 Key Concepts

### ROW_NUMBER() + PARTITION BY
ใช้หา duplicate โดย partition ทุก column — ถ้า `row_num > 1` คือซ้ำ

```sql
WITH duplicate_cte AS (
    SELECT *,
        ROW_NUMBER() OVER (
            PARTITION BY company, industry, location, total_laid_off,
                         percentage_laid_off, `date`, stage, country,
                         funds_raised_millions
        ) AS row_num
    FROM layoffs_staging
)
SELECT * FROM duplicate_cte WHERE row_num > 1;
```

### TRIM + TRAILING
ตัด whitespace หรือตัวอักษรที่ไม่ต้องการออก

```sql
-- ตัด '.' ท้าย string
TRIM(TRAILING '.' FROM country)

-- ตัด whitespace หน้า-หลัง
TRIM(company)
```

### STR_TO_DATE()
แปลง TEXT → DATE ตาม pattern ของข้อมูล

```sql
STR_TO_DATE(`date`, '%m/%d/%Y')
```

### Self JOIN เพื่อเติม NULL
เติม industry ที่หายไปโดย join กับ row อื่นของ company เดียวกัน

```sql
UPDATE layoffs_staging2 t1
JOIN layoffs_staging2 t2 ON t1.company = t2.company
SET t1.industry = t2.industry
WHERE t1.industry IS NULL AND t2.industry IS NOT NULL;
```

---

## 🛠️ Tools
- MySQL 8.0+
- Dataset : [Alex The Analyst — Data Analyst Bootcamp](https://github.com/AlexTheAnalyst/MySQL-YouTube-Series)