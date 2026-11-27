# Guía de Dashboard, Medidas DAX, Gobernanza y RLS en Power BI (Tema 6)

## 1. Conexión a `PasteleriaDW`
1. Abrir **Power BI Desktop** -> *Obtener datos* -> *SQL Server*.
2. Servidor: `localhost` (o tu instancia, ej. `localhost\SQLEXPRESS`), Base de datos: `PasteleriaDW`, Modo: **Importar**.
3. Seleccionar las 5 tablas del esquema estrella: `Fact_VentasPedidos`, `Dim_Tiempo`, `Dim_Cliente`, `Dim_Producto`, `Dim_Personalizacion`.
4. En la vista **Modelo**, verificar las relaciones `1:*` desde cada dimensión hacia `Fact_VentasPedidos` (activar la relación principal de `Dim_Tiempo[Sk_Tiempo]` -> `Fact_VentasPedidos[Sk_Tiempo_Entrega]`).

## 2. Medidas DAX para los 4 KPIs Gobernados
Crear una tabla de medidas (`_Medidas`) y pegar cada fórmula:

```dax
KPI_Ventas_Brutas = SUM(Fact_VentasPedidos[Monto_Bruto_Soles])

KPI_Margen_Bruto = SUM(Fact_VentasPedidos[Margen_Bruto_Soles])

KPI_Rentabilidad_Pct =
DIVIDE([KPI_Margen_Bruto], [KPI_Ventas_Brutas], 0)

KPI_LeadTime_Promedio =
AVERAGE(Fact_VentasPedidos[Dias_LeadTime_Entrega])

KPI_Entregas_A_Tiempo_Pct =
DIVIDE(
    CALCULATE(COUNTROWS(Fact_VentasPedidos), Fact_VentasPedidos[Entregado_A_Tiempo] = 1),
    COUNTROWS(Fact_VentasPedidos),
    0
)
```

## 3. Operaciones OLAP en el Dashboard
- **Drill-Down / Roll-Up:** Crear una jerarquía en `Dim_Tiempo` (`Anio` -> `Trimestre` -> `Nombre_Mes` -> `Fecha`) y otra en `Dim_Producto` (`Categoria_Tipo` -> `Nombre_Producto`), y activar los botones de exploración en profundidad en el gráfico de barras de Margen Bruto.
- **Slice:** Segmentador único por `Dim_Personalizacion[Complejidad_Decoracion]`.
- **Dice:** Segmentadores combinados de `Dim_Producto[Categoria_Tipo]` + `Dim_Personalizacion[Categoria_Evento]` + `Dim_Cliente[Zona_Distrito]`.

## 4. Seguridad de Nivel de Fila (RLS) — Ley N.° 29733 e ISO/IEC 27001
1. Ir a **Modelado** -> **Administrar roles**.
2. Crear rol `Analista_ZonaCentro` con filtro en `Dim_Cliente`: `[Zona_Distrito] = "Zona Centro (Estandarizada)"`.
3. Crear rol `Gerencia_General` sin restricción de filas (siempre sobre datos ya anonimizados en `Dim_Cliente`, sin DNI, teléfono ni dirección exacta).
4. Probar con **Ver como** -> `Analista_ZonaCentro` y tomar captura para el informe.

## 5. Fichas de Metadatos de Gobernanza (para incluir en el Informe [1.6])

| KPI | Fuente en DW | Fórmula | Responsable | Criterio de calidad |
| :--- | :--- | :--- | :--- | :--- |
| Margen Bruto (S/) | `Fact_VentasPedidos` + `Dim_Producto` | `SUM(Monto_Bruto_Soles - Costo_Estimado_Insumos_Soles)` | `rol_analista_datos` | Completitud = 100%; 0 duplicados por pedido-producto |
| % Rentabilidad Bruta | `Fact_VentasPedidos` | `(Margen Bruto / Ventas Brutas) × 100` | `rol_analista_datos` | Denominador > 0; cuadre financiero exacto vs. OLTP |
| Lead Time Promedio (días) | `Fact_VentasPedidos` + `Dim_Tiempo` | `AVG(Fecha_entrega - Fecha_pedido)` | `rol_analista_datos` | 0 fechas nulas; `Fecha_entrega >= Fecha_pedido` |
| % Entregas a Tiempo | `Fact_VentasPedidos` | `(Entregado_A_Tiempo = 1 / Total Filas) × 100` | `rol_analista_datos` | Regla SLA <= 3 días; actualización diaria tras ETL |
