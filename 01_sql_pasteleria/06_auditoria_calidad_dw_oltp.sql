/* Archivo: 06_auditoria_calidad_dw_oltp.sql
   Propósito: Auditoría independiente de calidad y conciliación entre
              PasteleriaDW y PasteleriaDB sin alterar datos ni archivos previos.
   Requisitos: Ejecutar después de cargar PasteleriaDB y ejecutar 02_etl_pasteleria_dw.py */

USE PasteleriaDW;
GO

-- 1. Completitud de llaves foráneas (SK) y detección de duplicados por grano
WITH Base_Fact AS (
    SELECT
        Sk_Tiempo_Entrega,
        Sk_Cliente,
        Sk_Producto,
        Id_pedido_origen,
        Monto_Bruto_Soles
    FROM dbo.Fact_VentasPedidos
),
Duplicados_Grano AS (
    SELECT COUNT(*) AS Total_Duplicados_Grano
    FROM (
        SELECT Id_pedido_origen, Sk_Producto
        FROM Base_Fact
        WHERE Id_pedido_origen IS NOT NULL
          AND Sk_Producto IS NOT NULL
        GROUP BY Id_pedido_origen, Sk_Producto
        HAVING COUNT(*) > 1
    ) AS d
),
Metricas_DW AS (
    SELECT
        COUNT(*) AS Total_Filas_Fact,
        SUM(
            CASE
                WHEN Sk_Tiempo_Entrega IS NOT NULL
                 AND Sk_Cliente IS NOT NULL
                 AND Sk_Producto IS NOT NULL THEN 1
                ELSE 0
            END
        ) AS Filas_Claves_Completas,
        COALESCE(SUM(Monto_Bruto_Soles), 0) AS Monto_Bruto_DW
    FROM Base_Fact
),
Metricas_OLTP AS (
    SELECT
        COALESCE(SUM(Precio_pedido), 0) AS Monto_Pedidos_OLTP
    FROM PasteleriaDB.dbo.Pedido
)
SELECT
    md.Total_Filas_Fact,
    CAST(
        (CAST(md.Filas_Claves_Completas AS DECIMAL(18,2)) * 100.0)
        / NULLIF(CAST(md.Total_Filas_Fact AS DECIMAL(18,2)), 0)
        AS DECIMAL(5,2)
    ) AS Completitud_Claves_Pct,
    dg.Total_Duplicados_Grano,
    md.Monto_Bruto_DW,
    mo.Monto_Pedidos_OLTP,
    (md.Monto_Bruto_DW - mo.Monto_Pedidos_OLTP) AS Diferencia_DW_Vs_OLTP
FROM Metricas_DW AS md
CROSS JOIN Duplicados_Grano AS dg
CROSS JOIN Metricas_OLTP AS mo;
GO

-- 2. Detección de registros huérfanos en dimensiones clave
SELECT
    'Dim_Tiempo' AS Dimension,
    COUNT(*) AS Filas_Sin_Match
FROM dbo.Fact_VentasPedidos AS f
LEFT JOIN dbo.Dim_Tiempo AS t
    ON f.Sk_Tiempo_Entrega = t.Sk_Tiempo
WHERE f.Sk_Tiempo_Entrega IS NOT NULL
  AND t.Sk_Tiempo IS NULL

UNION ALL

SELECT
    'Dim_Producto' AS Dimension,
    COUNT(*) AS Filas_Sin_Match
FROM dbo.Fact_VentasPedidos AS f
LEFT JOIN dbo.Dim_Producto AS pr
    ON f.Sk_Producto = pr.Sk_Producto
WHERE f.Sk_Producto IS NOT NULL
  AND pr.Sk_Producto IS NULL

UNION ALL

SELECT
    'Dim_Cliente' AS Dimension,
    COUNT(*) AS Filas_Sin_Match
FROM dbo.Fact_VentasPedidos AS f
LEFT JOIN dbo.Dim_Cliente AS c
    ON f.Sk_Cliente = c.Sk_Cliente
WHERE f.Sk_Cliente IS NOT NULL
  AND c.Sk_Cliente IS NULL

UNION ALL

SELECT
    'Dim_Personalizacion' AS Dimension,
    COUNT(*) AS Filas_Sin_Match
FROM dbo.Fact_VentasPedidos AS f
LEFT JOIN dbo.Dim_Personalizacion AS pe
    ON f.Sk_Personalizacion = pe.Sk_Personalizacion
WHERE f.Sk_Personalizacion IS NOT NULL
  AND pe.Sk_Personalizacion IS NULL;
GO