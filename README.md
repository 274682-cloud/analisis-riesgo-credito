#  Análisis de Riesgo de Crédito — Cartera Minorista

Dashboard ejecutivo interactivo enfocado en el análisis de mora (default) sobre una cartera minorista de **32,409 registros** auditados.

![Vista previa del Dashboard](dashboard_preview.PNG)

##  Herramientas Utilizadas
* **SQL Server:** Limpieza, transformación y creación de la vista `credit_risk_clean`.
* **Power Query & Excel:** Conexión de datos, tablas dinámicas, segmentadores dinámicos y visualización ejecutiva.

##  Principales Hallazgos
* **Punto de quiebre en Endeudamiento (≥30%):** La tasa de default salta drásticamente de **19.22%** a **64.09%** al superar el 30% del ratio préstamo/ingreso.
* **Concentración de riesgo por Grado:** A partir del **Grado D**, la mora supera el **59%** (alcanzando **98.44%** en el Grado G).
* **Exposición por Motivo:** *MEDICAL* y *DEBTCONSOLIDATION* concentran la mayor combinación de volumen y tasa de default.

##  Contenido del Repositorio
* `Dashboard_Riesgo_Credito.xlsx` — Libro de Excel con dashboard interactivo y tablas dinámicas.
* `dashboard_preview.png` — Vista previa del tablero final.

##  Fuente de Datos
Dataset público **Credit Risk Dataset** (Kaggle). Caso de estudio elaborado con fines de portafolio por **José Angel Saldarriaga Jauregui**.
