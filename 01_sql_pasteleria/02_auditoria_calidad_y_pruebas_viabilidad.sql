/* ============================================================================
   ARCHIVO 02: Consultas SQL de Calidad de Datos (Criterio 1) +
               Script de Pruebas de Viabilidad y Log_Auditoria Real (Criterio 4) +
               Verificación Real de Roles RBAC (Tema 3)
   Ejecutar inmediatamente después de 01_pasteleria_db_completo.sql
   ============================================================================ */

USE PasteleriaDB;
GO

/* ============================================================================
   PARTE A: AUDITORÍA DE CALIDAD DE DATOS (CONTEOS 100% REPRODUCIBLES POR SQL)
   ============================================================================ */

-- Resumen consolidado de los 5 chequeos de calidad sobre el dataset base
SELECT
    'PQ-01: Pedidos Pendientes ya registrados en Venta' AS Problema_Calidad,
    COUNT(*) AS Registros_Afectados,
    (SELECT COUNT(*) FROM dbo.Pedido) AS Total_Evaluado,
    CAST(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM dbo.Pedido) AS DECIMAL(5,2)) AS Porcentaje
FROM dbo.Pedido p
INNER JOIN dbo.Venta v ON p.Id_pedido = v.Id_pedido
WHERE p.Estado = 'Pendiente'

UNION ALL

SELECT
    'PQ-02: Desfase entre Pedido.Precio_pedido y SUM(DetallePedido)',
    COUNT(*),
    (SELECT COUNT(*) FROM dbo.Pedido),
    CAST(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM dbo.Pedido) AS DECIMAL(5,2))
FROM dbo.Pedido p
INNER JOIN (
    SELECT Id_pedido, SUM(Cantidad * Precio_unitario) AS Suma_Detalle
    FROM dbo.DetallePedido
    GROUP BY Id_pedido
) d ON p.Id_pedido = d.Id_pedido
WHERE p.Precio_pedido <> d.Suma_Detalle

UNION ALL

SELECT
    'PQ-03: Insumos en umbral de stock crítico (Stock_actual <= 5)',
    COUNT(*),
    (SELECT COUNT(*) FROM dbo.Ingrediente),
    CAST(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM dbo.Ingrediente) AS DECIMAL(5,2))
FROM dbo.Ingrediente
WHERE Stock_actual <= 5

UNION ALL

SELECT
    'PQ-04: Clientes con direcciones no estandarizadas a zonas de Cajamarca',
    COUNT(*),
    (SELECT COUNT(*) FROM dbo.Cliente),
    CAST(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM dbo.Cliente) AS DECIMAL(5,2))
FROM dbo.Cliente
WHERE Direccion LIKE 'Av. Lima%' OR Direccion IN ('Los Olivos', 'Comas', 'Independencia')

UNION ALL

SELECT
    'PQ-05: Verificación de espacios redundantes en Modelo_torta/Nombre_personalizado',
    COUNT(*),
    (SELECT COUNT(*) FROM dbo.Pedido),
    CAST(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM dbo.Pedido) AS DECIMAL(5,2))
FROM dbo.Pedido
WHERE Modelo_torta <> LTRIM(RTRIM(Modelo_torta))
   OR Nombre_personalizado <> LTRIM(RTRIM(Nombre_personalizado))
   OR Modelo_torta LIKE '%  %'
   OR Nombre_personalizado LIKE '%  %';
GO

-- Detalle de los 6 insumos críticos (función TVF)
SELECT * FROM dbo.fn_ObtenerInsumosCriticos(5);
GO


/* ============================================================================
   PARTE B: PRUEBAS AISLADAS DE VIABILIDAD (PEDIDO #16, LIQUIDACIÓN, #17, ERROR 50003)
   ============================================================================ */

SET STATISTICS TIME ON;
GO

PRINT '--- ESCENARIO 1: Pedido #16 (Torta Tres Leches, stock suficiente -> descuenta 3 ingredientes) ---';
EXEC dbo.usp_RegistrarPedidoPersonalizado
    @Id_cliente = 1,
    @Fecha_pedido = '2026-11-20',
    @Fecha_entrega = '2026-11-23',
    @Modelo_torta = '  Tres Leches Clásica  ',
    @Nombre_personalizado = '  Feliz Cumpleaños Ana  ',
    @Peso = 2.50,
    @Adelanto = 60.00,
    @Precio_pedido = 135.00,
    @Id_producto = 1,   -- Torta Tres Leches (receta: 6 Huevos, 1 L Leche, 1 Kg Mantequilla)
    @Cantidad = 1;
GO

PRINT '--- ESCENARIO 2: Confirmar entrega y liquidar Venta del Pedido #16 ---';
EXEC dbo.usp_ConfirmarEntregaYGenerarVenta
    @Id_pedido = 16,
    @Fecha_entrega_real = '2026-11-23';
GO

PRINT '--- ESCENARIO 3: Pedido #17 (6x Torta Selva Negra -> requiere 6 L Vainilla, solo hay 3 L -> SAVEPOINT) ---';
EXEC dbo.usp_RegistrarPedidoPersonalizado
    @Id_cliente = 2,
    @Fecha_pedido = '2026-11-21',
    @Fecha_entrega = '2026-11-25',
    @Modelo_torta = 'Selva Negra Evento',
    @Nombre_personalizado = 'Aniversario Corporativo',
    @Peso = 6.00,
    @Adelanto = 200.00,
    @Precio_pedido = 570.00,
    @Id_producto = 2,   -- Torta Selva Negra (receta requiere 1 L Vainilla por unidad -> 6 L total > 3 L disponibles)
    @Cantidad = 6;
GO

PRINT '--- ESCENARIO 4: Intento con adelanto menor al 30% (S/ 20 sobre S/ 135 -> THROW 50003 + ROLLBACK) ---';
BEGIN TRY
    EXEC dbo.usp_RegistrarPedidoPersonalizado
        @Id_cliente = 3,
        @Fecha_pedido = '2026-11-22',
        @Fecha_entrega = '2026-11-25',
        @Modelo_torta = 'Spiderman',
        @Nombre_personalizado = 'Luis',
        @Peso = 2.00,
        @Adelanto = 20.00,
        @Precio_pedido = 135.00,
        @Id_producto = 1,
        @Cantidad = 1;
END TRY
BEGIN CATCH
    PRINT CONCAT('Excepción capturada correctamente -> Error ', ERROR_NUMBER(), ': ', ERROR_MESSAGE());
END CATCH;
GO

PRINT '--- ESCENARIO 5: Ejecución del Cursor de Auditoría de Reposición ---';
EXEC dbo.usp_AuditarReposicionInsumosCursor @UmbralStock = 5.00;
GO

SET STATISTICS TIME OFF;
GO

-- Verificación de preservación comercial de Pedido #16 (Entregado) y Pedido #17 (Pendiente por SAVEPOINT)
SELECT Id_pedido, Modelo_torta, Estado, Adelanto, Precio_pedido,
       dbo.fn_CalcularSaldoPendientePedido(Id_pedido) AS Saldo_Pendiente
FROM dbo.Pedido
WHERE Id_pedido >= 16;
GO

-- SELECT COMPLETO de Log_Auditoria (EVIDENCIA REAL SIN OMISIONES)
SELECT
    Id_log,
    CONVERT(VARCHAR(19), Fecha_evento, 120) AS Fecha_evento,
    Usuario_bd,
    Tabla_afectada,
    Tipo_operacion,
    Id_registro_ref,
    Valores_anteriores,
    Valores_nuevos,
    Resultado,
    Mensaje_detalle
FROM dbo.Log_Auditoria
ORDER BY Id_log;
GO


/* ============================================================================
   PARTE C: VALIDACIÓN REAL DE SEGREGACIÓN DE ROLES (RBAC) Y ENMASCARAMIENTO
   ============================================================================ */

PRINT '--- PRUEBA RBAC 1: usr_analista_test lee vista seudonimizada (PERMITIDO) ---';
EXECUTE AS USER = 'usr_analista_test';
SELECT TOP 5 Id_pedido, Modelo_torta, Precio_pedido, Saldo_Pendiente, Cliente_Seudonimizado
FROM dbo.vw_Pedidos_Analitica_Segura;

PRINT '--- PRUEBA RBAC 2: usr_analista_test intenta leer dbo.Cliente (DEBE SER DENEGADO) ---';
BEGIN TRY
    SELECT TOP 1 * FROM dbo.Cliente;
END TRY
BEGIN CATCH
    PRINT CONCAT('Acceso bloqueado correctamente -> ', ERROR_MESSAGE());
END CATCH;
REVERT;
GO

PRINT '--- PRUEBA RBAC 3: usr_auditor_test lee Log_Auditoria (PERMITIDO) e intenta DELETE (DENEGADO) ---';
EXECUTE AS USER = 'usr_auditor_test';
SELECT TOP 5 Id_log, Tabla_afectada, Tipo_operacion, Resultado FROM dbo.Log_Auditoria ORDER BY Id_log;
BEGIN TRY
    DELETE FROM dbo.Log_Auditoria WHERE Id_log = 1;
END TRY
BEGIN CATCH
    PRINT CONCAT('Modificación de auditoría bloqueada correctamente -> ', ERROR_MESSAGE());
END CATCH;
REVERT;
GO
