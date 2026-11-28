# Proyecto Integrador EF — Gestión y Automatización de Datos en una Pastelería Creativa

**Curso:** Base de Datos Avanzadas y Big Data (CIIN1021P) — Universidad Privada del Norte (UPN)  
**Docentes:** Jaime Luis Guerra Mendoza / Marlon Joer Linarez Vigo  
**Grupo 5:**
- Altamirano Juape, Ronal Gustavo (N00432474)
- Huingo Santillan, Edith Elizabeth (N00448342)
- Chuquiruna Rodriguez, Jhonatan Daniel (N00491921)
- Centurión Tingal, Kebin Kenjhi (N00498997)
- Ramos Rumay, Anderson Leonel (N00488775)

## Nota sobre el origen de los datos
El dataset transaccional (`PasteleriaDB`, 258 registros en 9 tablas 3FN: 148 de la primera carga y 110 de la segunda) es un **dataset sintético generado por el equipo** a partir de la estructura operativa real observada en la pastelería creativa de Cajamarca, con el fin de proteger la privacidad de clientes reales (Ley N.° 29733) y permitir pruebas reproducibles de calidad, automatización, respaldo, ETL y escalabilidad.

## Estructura del repositorio
```text
Grupo5_Pasteleria_CIIN1021P_EF_REPO/
├── README.md
├── 01_sql_pasteleria/
│   ├── 01_pasteleria_db_completo.sql
│   ├── 02_auditoria_calidad_y_pruebas_viabilidad.sql
│   ├── 03_respaldo_restore_y_rendimiento.sql
│   ├── 04_pasteleria_dw_esquema.sql
│   └── 05_consultas_olap_y_calidad_dw.sql
├── 02_python_etl_y_benchmark/
│   ├── requirements.txt
│   ├── 01_benchmark_sp_vs_app.py
│   └── 02_etl_pasteleria_dw.py
├── 03_nosql_mongodb/
│   └── mongodb_pasteleria_crud.js
├── 04_bigdata_pyspark/
│   ├── analisis_bigdata_pasteleria.py
│   └── analisis_bigdata_pasteleria.ipynb
└── 05_powerbi/
    └── guia_dashboard_dax_y_rls.md
```

## Orden exacto de ejecución (100% reproducible)

### Paso 1: Crear la base transaccional y objetos programables (SQL Server / SSMS)
1. Abrir `01_sql_pasteleria/01_pasteleria_db_completo.sql` en SSMS y ejecutar completo (`F5`).
2. Verifica la creación de `PasteleriaDB` (9 tablas 3FN + `Log_Auditoria`, 2 funciones, 2 triggers, 3 procedimientos incluyendo cursor, DDM, vista seudonimizada y 3 roles RBAC con usuarios de prueba).

### Paso 2: Ejecutar consultas de calidad y pruebas de viabilidad (SSMS)
1. Abrir `01_sql_pasteleria/02_auditoria_calidad_y_pruebas_viabilidad.sql` y ejecutar completo.
2. **Capturas clave para el informe:**
   - Resultados de las consultas `PQ-01` a `PQ-05` (demostrando cada conteo con SQL).
   - Pestaña *Mensajes* con `SET STATISTICS TIME ON` y los resultados de Pedido #16, Liquidación, Pedido #17 (`SAVEPOINT`) y rechazo por adelanto < 30% (`THROW 50003`).
   - Resultado completo de `SELECT * FROM dbo.Log_Auditoria ORDER BY Id_log`.
   - Resultados de `EXECUTE AS USER` para `usr_analista_test` y `usr_auditor_test`.

### Paso 3: Ejecutar política de respaldo/restore y benchmark de índices (SSMS)
1. Crear la carpeta `C:\Backups_Pasteleria\` en Windows (si no existe) y asegurarse de que el servicio SQL Server tenga permiso de escritura.
2. Ejecutar `01_sql_pasteleria/03_respaldo_restore_y_rendimiento.sql` con **Plan de ejecución real activado (`Ctrl+M`)**.
3. **Capturas clave para el informe:**
   - Mensajes de `BACKUP FULL`, `BACKUP DIFF`, `RESTORE VERIFYONLY` y conteo de verificación en `PasteleriaDB_RestoreTest`.
   - Pestaña *Mensajes* (`STATISTICS IO, TIME`) y *Plan de ejecución* **antes** y **después** de crear `IX_PedidoBench_Estado_FechaEntrega_Covering`.

### Paso 4: Benchmark real SP vs. Capa de Aplicación y Carga ETL al Data Warehouse (Python)
1. Instalar dependencias:
   ```bash
   pip install -r 02_python_etl_y_benchmark/requirements.txt
   ```
2. Editar la variable `SQL_SERVER` en `01_benchmark_sp_vs_app.py` y `02_etl_pasteleria_dw.py` si tu instancia no es `localhost` (por ejemplo `localhost\SQLEXPRESS`).
3. Ejecutar en SSMS `01_sql_pasteleria/04_pasteleria_dw_esquema.sql` para crear `PasteleriaDW`.
4. Correr el benchmark real de automatización:
   ```bash
   python 02_python_etl_y_benchmark/01_benchmark_sp_vs_app.py
   ```
5. Correr el proceso ETL hacia `PasteleriaDW`:
   ```bash
   python 02_python_etl_y_benchmark/02_etl_pasteleria_dw.py
   ```
6. Ejecutar en SSMS `01_sql_pasteleria/05_consultas_olap_y_calidad_dw.sql` y capturar resultados de `ROLLUP`, `CUBE`, `Slice`, `Dice` y métricas de completitud/consistencia.

### Paso 5: Dashboard y gobernanza en Power BI Desktop
1. Seguir `05_powerbi/guia_dashboard_dax_y_rls.md` para conectar Power BI Desktop a `PasteleriaDW`, crear las 4 medidas DAX, activar drill-down y configurar RLS.

### Paso 6: Base de datos NoSQL Documental (MongoDB)
1. Abrir terminal o MongoDB Compass (`mongosh`) y ejecutar:
   ```bash
   mongosh < 03_nosql_mongodb/mongodb_pasteleria_crud.js
   ```
2. Capturar la salida de `insertMany`, `find`, `updateOne` y `deleteOne` (y la vista en MongoDB Compass).

### Paso 7: Procesamiento Big Data con Apache Spark (PySpark)
1. Ejecutar `04_bigdata_pyspark/analisis_bigdata_pasteleria.py` en local o subir `04_bigdata_pyspark/analisis_bigdata_pasteleria.ipynb` a **Google Colab** y correr todas las celdas.
2. Capturar resultados de RDD, DataFrame, SparkSQL, `.describe()`, tabla de tiempos (1k vs. 500k filas) y el gráfico PNG generado.
