# Proyecto Integrador EF - Gestión y Automatización de Datos en una Pastelería Creativa

**Curso:** Base de Datos Avanzadas y Big Data (CIIN1021P)

**Universidad:** Universidad Privada del Norte (UPN) - Sede Cajamarca, 2026-2

**Docentes:** Jaime Luis Guerra Mendoza / Marlon Joer Linarez Vigo

**Integrantes (Grupo 5):**

* Altamirano Juape, Ronal Gustavo (N00432474)

* Huingo Santillan, Edith Elizabeth (N00448342)

* Chuquiruna Rodriguez, Jhonatan Daniel (N00491921)

* Centurión Tingal, Kebin Kenjhi (N00498997)

* Ramos Rumay, Anderson Leonel (N00488775)

## Nota sobre el origen de los datos

La base de datos operativa `PasteleriaDB` utiliza un **dataset sintético reproducible** (258 registros base en 9 tablas en Tercera Forma Normal: 148 de la primera carga + 110 de la segunda) modelado a partir de la realidad operativa de una pastelería creativa en Cajamarca. Los registros abarcan la serie histórica **2025-2026** (15 pedidos base de julio 2025 digitalizados de libretas físicas + transacciones automatizadas de noviembre 2026), sin exponer datos personales reales (Ley N.° 29733).

## Herramientas utilizadas (ediciones gratuitas y código abierto)

* **Motor Relacional y DW:** Microsoft SQL Server 2022 Developer / Express + SSMS 20

* **ETL y Benchmark:** Python 3.11 (`pandas`, `pyodbc`, `SQLAlchemy`)

* **Base de Datos NoSQL:** MongoDB Community Server 7.0 + MongoDB Compass (`mongosh`)

* **Big Data:** Apache Spark 3.5 (`PySpark`, `matplotlib`)

* **Business Intelligence:** Microsoft Power BI Desktop (DAX + RLS)

## Estructura del repositorio

```
Grupo5_CIIN1021P_EF_REPO/
├── README.md
├── 01_sql_pasteleria/
│   ├── 01_pasteleria_db_completo.sql
│   ├── 02_auditoria_calidad_y_pruebas_viabilidad.sql
│   ├── 03_respaldo_restore_y_rendimiento.sql
│   ├── 04_pasteleria_dw_esquema.sql
│   ├── 05_consultas_olap_y_calidad_dw.sql
│   └── 06_auditoria_calidad_dw_oltp.sql
├── 02_python_etl_y_benchmark/
│   ├── 01_benchmark_sp_vs_app.py
│   ├── 02_etl_pasteleria_dw.py
│   ├── requirements.txt
│   └── resultados_benchmark_sp_vs_app.csv
├── 03_nosql_mongodb/
│   └── mongodb_pasteleria_crud.js
├── 04_bigdata_pyspark/
│   ├── analisis_bigdata_pasteleria.py
│   ├── analisis_bigdata_pasteleria.ipynb
│   ├── grafico_pyspark_margen.png
│   └── resumen_pyspark_bi.csv
└── 05_powerbi/
    ├── Pasteleria_Dashboard.pbix
    └── Pasteleria_Dashboard_Trabajo.pbix


```

## Orden exacto de ejecución (100% reproducible)

### Paso 1: Crear la base transaccional y objetos programables (SQL Server / SSMS)

1. Abrir SQL Server Management Studio (SSMS) conectado a la instancia local (`localhost`).

2. Ejecutar `01_sql_pasteleria/01_pasteleria_db_completo.sql` para crear `PasteleriaDB`, las 9 tablas 3FN, `Log_Auditoria`, procedimientos almacenados (`TRY/CATCH` + `SAVEPOINT`), cursor, triggers, funciones, DDM y los 3 roles RBAC.

### Paso 2: Ejecutar consultas de calidad y pruebas de viabilidad (SSMS)

1. Ejecutar `01_sql_pasteleria/02_auditoria_calidad_y_pruebas_viabilidad.sql`.

2. Verificar los conteos reales de calidad (`PQ-01` a `PQ-05`), las 16 filas generadas en `dbo.Log_Auditoria` y las pruebas reales de denegación RBAC (`EXECUTE AS USER` para `usr_analista_test` y `usr_auditor_test`).

### Paso 3: Ejecutar política de respaldo/restore y benchmark de índices (SSMS)

1. Crear la carpeta `C:\Backups_Pasteleria\` en Windows.

2. Ejecutar `01_sql_pasteleria/03_respaldo_restore_y_rendimiento.sql` con el Plan de Ejecución activado.

3. Verificar `PasteleriaDB_FULL.bak` (1,124 KB) y `PasteleriaDB_DIFF.bak` (72 KB, -93.6%), la restauración en 2 fases en `PasteleriaDB_RestoreTest` (17/17 pedidos y 16/16 logs, 0% pérdida) y la reducción del 95.6% en lecturas lógicas sobre 10,000 filas (`91` a `4` páginas).

### Paso 4: Benchmark real SP vs. Capa de Aplicación y Carga ETL al Data Warehouse (Python)

1. Instalar dependencias:

   ```
   pip install -r 02_python_etl_y_benchmark/requirements.txt
   
   
   ```

2. Ejecutar el benchmark real (`n = 30` iteraciones, genera `resultados_benchmark_sp_vs_app.csv`):

   ```
   python 02_python_etl_y_benchmark/01_benchmark_sp_vs_app.py
   
   
   ```

   *(Resultado medido: 5.05 ms en BD vs. 9.31 ms en Python - 45.8% menos latencia).*

3. Ejecutar en SSMS `01_sql_pasteleria/04_pasteleria_dw_esquema.sql` para crear `PasteleriaDW`.

4. Ejecutar la carga ETL:

   ```
   python 02_python_etl_y_benchmark/02_etl_pasteleria_dw.py
   
   
   ```

   *(Resultado medido: 18 filas en `Fact_VentasPedidos`, cuadre exacto S/ 2,680.00, diferencia S/ 0.00).*

5. Ejecutar en SSMS `01_sql_pasteleria/05_consultas_olap_y_calidad_dw.sql` (`ROLLUP` y `CUBE`, rentabilidad global 73.51%) y `01_sql_pasteleria/06_auditoria_calidad_dw_oltp.sql` (integridad de llaves subrogadas y cero duplicados de grano).

### Paso 5: Dashboard y gobernanza en Power BI Desktop

1. Abrir `05_powerbi/Pasteleria_Dashboard_Trabajo.pbix` (dashboard final con KPIs y gráficos) en Power BI Desktop.

2. Verificar la conexión a `PasteleriaDW`, los KPIs gobernados (`S/ 2,680` ventas brutas, `17` pedidos, `34` unidades, `S/ 1,970` margen bruto, `73.51%` rentabilidad), el *drill-down* por año/mes y el gráfico de margen por categoría.

### Paso 6: Base de datos NoSQL Documental (MongoDB)

1. Abrir MongoDB Compass conectado a `mongodb://localhost:27017` y abrir la consola integrada `>_MONGOSH`.

2. Ejecutar `03_nosql_mongodb/mongodb_pasteleria_crud.js` para crear `PasteleriaNoSQL.EspecificacionesTorta` con validación `$jsonSchema` y verificar las operaciones CRUD (`insertMany`, `find`, `updateOne`, `deleteOne`).

### Paso 7: Procesamiento Big Data con Apache Spark (PySpark)

1. Ejecutar el script local (o abrir `04_bigdata_pyspark/analisis_bigdata_pasteleria.ipynb` en Google Colab):

   ```
   python 04_bigdata_pyspark/analisis_bigdata_pasteleria.py
   
   
   ```

2. Verificar los resultados exportados (`resumen_pyspark_bi.csv` y `grafico_pyspark_margen.png`) y las métricas medidas sobre 500,000 filas (1,847.23 ms en caché RAM frente a 15,766.97 ms en arranque JVM, 8.5x más rápido).