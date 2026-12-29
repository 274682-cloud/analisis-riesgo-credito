/* ============================================================================
   PROYECTO: Análisis de Riesgo de Crédito en SQL Server
   BASE DE DATOS: RiesgoCredito
   TABLA ORIGEN: credit_risk | VISTA LIMPIA: credit_risk_clean (32,409 filas)
   ============================================================================ */

-- ----------------------------------------------------------------------------
-- PASO 1: EXPLORACIÓN INICIAL Y AUDITORÍA DE CALIDAD DE DATOS
-- ----------------------------------------------------------------------------

-- 1.1 Vista previa general de la tabla original sin filtros
SELECT * 
FROM credit_risk;

-- 1.2 Detección de outliers (valores mínimos y máximos) en variables numéricas
-- Permitió detectar edades imposibles (ej. 144 años) y experiencia laboral de 123 años
SELECT 
    MIN(person_age) AS min_edad,
    MAX(person_age) AS max_edad,
    MIN(person_income) AS min_ing,
    MAX(person_income) AS max_ing,
    MIN(person_emp_length) AS min_exp,
    MAX(person_emp_length) AS max_exp
FROM credit_risk;

-- 1.3 Conteo de valores nulos (vacíos)
-- SUM + CASE WHEN evalúa cada fila: suma 1 si el campo es NULL, 0 si tiene dato.
-- En banca se conservan los nulos en esta fase para no sesgar la muestra.
SELECT 
    SUM(CASE WHEN person_emp_length IS NULL THEN 1 ELSE 0 END) AS nulos_exp,
    SUM(CASE WHEN loan_int_rate IS NULL THEN 1 ELSE 0 END) AS nulos_tasa
FROM credit_risk;

-- 1.4 Tasa de default global de la cartera (antes de limpiar)
-- Como loan_status es 0 (pagó) o 1 (default), multiplicar por 100.0 fuerza
-- el cálculo con decimales para que AVG() devuelva el porcentaje exacto.
SELECT
    AVG(loan_status * 100.0) AS tasa_default_pct
FROM credit_risk;


-- ----------------------------------------------------------------------------
-- PASO 2: CREACIÓN Y ACTUALIZACIÓN DE LA VISTA LIMPIA
-- ----------------------------------------------------------------------------

-- 2.1 Creación inicial de la vista limpia (excluyendo outliers imposibles)
-- Se usa VIEW (y no TABLE) para no duplicar espacio en disco y mantener la tabla
-- original intacta. Se incluye "OR person_emp_length IS NULL" porque en SQL
-- una comparación normal (<= 60) descarta automáticamente los valores NULL.
CREATE VIEW credit_risk_clean AS
SELECT *
FROM credit_risk
WHERE person_age <= 100
  AND (person_emp_length <= 60 OR person_emp_length IS NULL);

-- 2.2 Actualización de la vista para eliminar filas exactamente duplicadas (165 filas)
-- ALTER VIEW reemplaza por completo la definición anterior, por eso se repiten
-- los filtros del WHERE. SELECT DISTINCT * elimina copias idénticas.
ALTER VIEW credit_risk_clean AS
SELECT DISTINCT *
FROM credit_risk
WHERE person_age <= 100
  AND (person_emp_length <= 60 OR person_emp_length IS NULL);

-- Comprobación de la vista limpia final (debe devolver 32,409 filas)
SELECT * 
FROM credit_risk_clean;


-- ----------------------------------------------------------------------------
-- PASO 3: AUDITORÍA DE TEXTO (CATEGORÍAS Y ESPACIOS INVISIBLES)
-- ----------------------------------------------------------------------------

-- 3.1 Revisar qué categorías existen y detectar posibles errores de tipeo o etiquetas raras
SELECT
    person_home_ownership,
    COUNT(*) AS cantidad
FROM credit_risk_clean
GROUP BY person_home_ownership
ORDER BY cantidad DESC;

-- 3.2 Detectar espacios en blanco escondidos al inicio o al final del texto
-- TRIM() elimina espacios sobrantes. "<>" significa "es diferente de".
-- Si devuelve 0 filas, la columna está limpia de espacios fantasma.
SELECT 
    person_home_ownership,
    COUNT(*) AS filas_con_espacios
FROM credit_risk_clean
WHERE person_home_ownership <> TRIM(person_home_ownership)
GROUP BY person_home_ownership;


-- ----------------------------------------------------------------------------
-- PASO 4: ANÁLISIS DE RIESGO DE CRÉDITO (SEGMENTACIONES)
-- ----------------------------------------------------------------------------

-- 4.1 Riesgo por grado de crédito (loan_grade)
-- Compara el volumen de créditos, la mora (%) y la tasa de interés promedio.
-- (Nota: ejecutado originalmente sobre credit_risk; se recomienda usar credit_risk_clean)
SELECT
    loan_grade,
    COUNT(*) AS total_creditos,
    AVG(loan_status * 100.0) AS tasa_default_pct,
    AVG(loan_int_rate) AS tasa_interes_prom
FROM credit_risk_clean
GROUP BY loan_grade 
ORDER BY loan_grade;

-- 4.2 Riesgo por tramo de endeudamiento (loan_percent_income)
-- CASE WHEN evalúa de arriba hacia abajo como un SI() anidado en Excel y se cierra con END.
-- En SQL Server el GROUP BY se ejecuta antes que los alias (AS), por eso se repite
-- todo el bloque CASE ... END en el GROUP BY. ORDER BY sí acepta el alias.
-- ROUND(..., 2) redondea el porcentaje a 2 decimales.
SELECT
    CASE
        WHEN loan_percent_income < 0.15 THEN '1. Bajo (<15%)'
        WHEN loan_percent_income < 0.30 THEN '2. Moderado (15%-29%)'
        WHEN loan_percent_income < 0.45 THEN '3. Alto (30%-44%)'
        ELSE '4. Crítico (>=45%)'
    END AS tramo_endeudamiento,
    COUNT(*) AS total_clientes,
    ROUND(AVG(loan_status * 100.0), 2) AS tasa_default_pct
FROM credit_risk_clean
GROUP BY
    CASE
        WHEN loan_percent_income < 0.15 THEN '1. Bajo (<15%)'
        WHEN loan_percent_income < 0.30 THEN '2. Moderado (15%-29%)'
        WHEN loan_percent_income < 0.45 THEN '3. Alto (30%-44%)'
        ELSE '4. Crítico (>=45%)'
    END
ORDER BY tramo_endeudamiento;

-- 4.3 Exposición y pérdida en dinero por motivo del préstamo (loan_intent)
-- Combina la tasa de default (%) con el monto total en riesgo ($).
-- SUM(CASE WHEN ...) solo suma el monto del préstamo cuando el cliente cayó en default (1).
SELECT
    loan_intent,
    COUNT(*) AS total_clientes,
    ROUND(AVG(loan_status * 100.0), 2) AS tasa_default_pct,
    SUM(CASE WHEN loan_status = 1 THEN loan_amnt ELSE 0 END) AS monto_en_default
FROM credit_risk_clean 
GROUP BY loan_intent
ORDER BY monto_en_default DESC;
