/* Archivo 05: consultas OLAP sobre el data warehouse y revisión de calidad.
   Correr después del ETL en Python (02_etl_pasteleria_dw.py). */

USE PasteleriaDW;
GO

-- 1. ROLL-UP: ventas por año, mes y categoría
SELECT
    ISNULL(CAST(t.Anio AS VARCHAR(10)), 'TOTAL GENERAL') AS Anio,
    ISNULL(t.Nombre_Mes, 'Subtotal Año') AS Mes,
    ISNULL(pr.Categoria_Tipo, 'Subtotal Mes') AS Categoria_Producto,
    COUNT(*) AS Lineas_Vendidas,
    SUM(f.Monto_Bruto_Soles) AS Ventas_Brutas_Soles,
    SUM(f.Margen_Bruto_Soles) AS Margen_Bruto_Soles,
    CAST(AVG(CAST(f.Dias_LeadTime_Entrega AS DECIMAL(6,2))) AS DECIMAL(5,2)) AS LeadTime_Promedio_Dias
FROM dbo.Fact_VentasPedidos f
INNER JOIN dbo.Dim_Tiempo t ON f.Sk_Tiempo_Entrega = t.Sk_Tiempo
INNER JOIN dbo.Dim_Producto pr ON f.Sk_Producto = pr.Sk_Producto
GROUP BY ROLLUP (t.Anio, t.Mes, t.Nombre_Mes, pr.Categoria_Tipo)
HAVING GROUPING(t.Mes) = GROUPING(t.Nombre_Mes);
GO

-- 2. CUBE: canal de venta cruzado con la complejidad de la decoración
SELECT
    ISNULL(f.Tipo_Canal, 'TODOS LOS CANALES') AS Tipo_Canal,
    ISNULL(pe.Complejidad_Decoracion, 'TODAS LAS COMPLEJIDADES') AS Complejidad,
    SUM(f.Cantidad_Unidades) AS Unidades,
    SUM(f.Monto_Bruto_Soles) AS Monto_Bruto_Soles,
    SUM(f.Margen_Bruto_Soles) AS Margen_Bruto_Soles,
    CAST(SUM(f.Margen_Bruto_Soles) * 100.0 / NULLIF(SUM(f.Monto_Bruto_Soles), 0) AS DECIMAL(5,2)) AS Rentabilidad_Pct
FROM dbo.Fact_VentasPedidos f
INNER JOIN dbo.Dim_Personalizacion pe ON f.Sk_Personalizacion = pe.Sk_Personalizacion
GROUP BY CUBE (f.Tipo_Canal, pe.Complejidad_Decoracion);
GO

-- 3. SLICE: solo los pedidos con decoración de complejidad alta
SELECT
    pe.Modelo_Tematico,
    pr.Nombre_Producto,
    f.Monto_Bruto_Soles,
    f.Margen_Bruto_Soles,
    f.Dias_LeadTime_Entrega
FROM dbo.Fact_VentasPedidos f
INNER JOIN dbo.Dim_Personalizacion pe ON f.Sk_Personalizacion = pe.Sk_Personalizacion
INNER JOIN dbo.Dim_Producto pr ON f.Sk_Producto = pr.Sk_Producto
WHERE pe.Complejidad_Decoracion = 'Alta'
ORDER BY f.Margen_Bruto_Soles DESC;
GO

-- 4. DICE: tortas para eventos infantiles
SELECT
    c.Zona_Distrito,
    pe.Modelo_Tematico,
    COUNT(*) AS Pedidos,
    SUM(f.Monto_Bruto_Soles) AS Total_Soles,
    AVG(CAST(f.Dias_LeadTime_Entrega AS DECIMAL(5,2))) AS LeadTime_Promedio
FROM dbo.Fact_VentasPedidos f
INNER JOIN dbo.Dim_Cliente c ON f.Sk_Cliente = c.Sk_Cliente
INNER JOIN dbo.Dim_Producto pr ON f.Sk_Producto = pr.Sk_Producto
INNER JOIN dbo.Dim_Personalizacion pe ON f.Sk_Personalizacion = pe.Sk_Personalizacion
WHERE pr.Categoria_Tipo = 'Torta'
  AND pe.Categoria_Evento = 'Infantil'
GROUP BY c.Zona_Distrito, pe.Modelo_Tematico;
GO

-- 5. Calidad de datos (Tema 6.3): que no falten datos y que los montos cuadren
SELECT
    COUNT(*) AS Total_Filas_Fact,
    CAST(SUM(CASE WHEN Sk_Tiempo_Entrega IS NOT NULL AND Sk_Cliente IS NOT NULL AND Sk_Producto IS NOT NULL THEN 1 ELSE 0 END) * 100.0 / COUNT(*) AS DECIMAL(5,2)) AS Completitud_Claves_Pct,
    (SELECT COUNT(*) FROM (
        SELECT Id_pedido_origen, Sk_Producto, COUNT(*) AS c
        FROM dbo.Fact_VentasPedidos
        WHERE Id_pedido_origen IS NOT NULL
        GROUP BY Id_pedido_origen, Sk_Producto
        HAVING COUNT(*) > 1
    ) dup) AS Duplicados_Grano_Pedido_Producto,
    SUM(Monto_Bruto_Soles) AS Suma_Monto_DW_Soles,
    (SELECT SUM(Precio_pedido) FROM PasteleriaDB.dbo.Pedido) AS Suma_Pedidos_OLTP_Soles
FROM dbo.Fact_VentasPedidos;
GO
