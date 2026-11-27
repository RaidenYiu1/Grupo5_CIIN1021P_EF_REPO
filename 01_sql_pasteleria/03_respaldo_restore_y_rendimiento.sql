/* ============================================================================
   ARCHIVO 03: Política de Respaldo/Restauración (Mitigación RSG-03) +
               Benchmark Real de Rendimiento Antes/Después del Índice (Tema 3)
   REQUISITO PREVIO: Crear la carpeta C:\Backups_Pasteleria\ en Windows.
   TIP: Activar "Incluir plan de ejecución real" (Ctrl+M) en SSMS antes de correr.
   ============================================================================ */

USE master;
GO

/* ============================================================================
   PARTE A: RESPALDO FULL + DIFFERENTIAL, VERIFYONLY Y PRUEBA REAL DE RESTORE
   ============================================================================ */

-- 1. Asegurar modelo de recuperación FULL
ALTER DATABASE PasteleriaDB SET RECOVERY FULL;
GO

-- 2. Respaldo completo comprimido (FULL)
BACKUP DATABASE PasteleriaDB
TO DISK = 'C:\Backups_Pasteleria\PasteleriaDB_FULL.bak'
WITH FORMAT, INIT, COMPRESSION, STATS = 10,
     NAME = 'PasteleriaDB - Respaldo Completo Semanal';
GO

-- 3. Verificar integridad del respaldo FULL
RESTORE VERIFYONLY
FROM DISK = 'C:\Backups_Pasteleria\PasteleriaDB_FULL.bak';
GO

-- 4. Respaldo diferencial comprimido (DIFFERENTIAL)
BACKUP DATABASE PasteleriaDB
TO DISK = 'C:\Backups_Pasteleria\PasteleriaDB_DIFF.bak'
WITH DIFFERENTIAL, INIT, COMPRESSION, STATS = 10,
     NAME = 'PasteleriaDB - Respaldo Diferencial Diario';
GO

-- 5. Prueba REAL de restauración en 2 fases (NORECOVERY -> RECOVERY)
--    Se restaura en PasteleriaDB_RestoreTest usando la ruta por defecto de la instancia
IF DB_ID('PasteleriaDB_RestoreTest') IS NOT NULL
BEGIN
    ALTER DATABASE PasteleriaDB_RestoreTest SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE PasteleriaDB_RestoreTest;
END
GO

DECLARE @DataPath NVARCHAR(512) = CAST(SERVERPROPERTY('InstanceDefaultDataPath') AS NVARCHAR(512));
DECLARE @LogPath  NVARCHAR(512) = CAST(SERVERPROPERTY('InstanceDefaultLogPath')  AS NVARCHAR(512));
DECLARE @MdfDest  NVARCHAR(600) = @DataPath + 'PasteleriaDB_RestoreTest.mdf';
DECLARE @LdfDest  NVARCHAR(600) = @LogPath  + 'PasteleriaDB_RestoreTest_log.ldf';

RESTORE DATABASE PasteleriaDB_RestoreTest
FROM DISK = 'C:\Backups_Pasteleria\PasteleriaDB_FULL.bak'
WITH MOVE 'PasteleriaDB'     TO @MdfDest,
     MOVE 'PasteleriaDB_log' TO @LdfDest,
     NORECOVERY, REPLACE, STATS = 10;

RESTORE DATABASE PasteleriaDB_RestoreTest
FROM DISK = 'C:\Backups_Pasteleria\PasteleriaDB_DIFF.bak'
WITH RECOVERY, STATS = 10;
GO

-- 6. Verificación de 0% de pérdida de datos comparando origen vs. restaurada
SELECT
    'PasteleriaDB (Origen)' AS BaseDatos,
    (SELECT COUNT(*) FROM PasteleriaDB.dbo.Pedido) AS Total_Pedidos,
    (SELECT COUNT(*) FROM PasteleriaDB.dbo.Log_Auditoria) AS Total_Logs
UNION ALL
SELECT
    'PasteleriaDB_RestoreTest (Restaurada)',
    (SELECT COUNT(*) FROM PasteleriaDB_RestoreTest.dbo.Pedido),
    (SELECT COUNT(*) FROM PasteleriaDB_RestoreTest.dbo.Log_Auditoria);
GO


/* ============================================================================
   PARTE B: BENCHMARK REAL DE RENDIMIENTO (10,000 PEDIDOS — ANTES VS. DESPUÉS)
   Se usa una tabla dedicada dbo.Pedido_Benchmark para no alterar los datos base
   ============================================================================ */

USE PasteleriaDB;
GO

IF OBJECT_ID('dbo.Pedido_Benchmark', 'U') IS NOT NULL
    DROP TABLE dbo.Pedido_Benchmark;
GO

CREATE TABLE dbo.Pedido_Benchmark (
    Id_pedido INT IDENTITY(1,1) PRIMARY KEY,
    Fecha_pedido DATE NOT NULL,
    Fecha_entrega DATE NOT NULL,
    Modelo_torta VARCHAR(100) NOT NULL,
    Peso DECIMAL(5,2) NOT NULL,
    Adelanto DECIMAL(10,2) NOT NULL,
    Estado VARCHAR(20) NOT NULL,
    Precio_pedido DECIMAL(10,2) NOT NULL,
    Id_cliente INT NOT NULL
);
GO

-- Poblar 10,000 filas reproducibles usando CTE recursivo / CROSS JOIN
;WITH Nums AS (
    SELECT TOP (10000) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
    FROM sys.all_objects a CROSS JOIN sys.all_objects b
)
INSERT INTO dbo.Pedido_Benchmark (Fecha_pedido, Fecha_entrega, Modelo_torta, Peso, Adelanto, Estado, Precio_pedido, Id_cliente)
SELECT
    DATEADD(DAY, (n % 365), '2025-01-01'),
    DATEADD(DAY, (n % 365) + 3, '2025-01-01'),
    CASE (n % 5)
        WHEN 0 THEN 'Spiderman'
        WHEN 1 THEN 'Frozen'
        WHEN 2 THEN 'Unicornio'
        WHEN 3 THEN 'Selva Negra'
        ELSE 'Tres Leches'
    END,
    2.50,
    50.00,
    CASE WHEN (n % 10) = 0 THEN 'Pendiente' ELSE 'Entregado' END,
    130.00,
    ((n - 1) % 15) + 1
FROM Nums;
GO

-- Limpiar caché de buffers para medición justa (opcional en entorno de pruebas)
CHECKPOINT;
DBCC DROPCLEANBUFFERS;
GO

SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO

PRINT '=== ANTES DEL ÍNDICE (Clustered Index Scan + Sort) ===';
SELECT Id_pedido, Id_cliente, Modelo_torta, Fecha_entrega, Precio_pedido, Adelanto
FROM dbo.Pedido_Benchmark
WHERE Estado = 'Pendiente'
  AND Fecha_entrega BETWEEN '2025-07-01' AND '2025-07-31'
ORDER BY Fecha_entrega ASC;
GO

-- Crear el índice compuesto cubriente
CREATE NONCLUSTERED INDEX IX_PedidoBench_Estado_FechaEntrega_Covering
ON dbo.Pedido_Benchmark (Estado ASC, Fecha_entrega ASC)
INCLUDE (Id_cliente, Modelo_torta, Precio_pedido, Adelanto);
GO

CHECKPOINT;
DBCC DROPCLEANBUFFERS;
GO

PRINT '=== DESPUÉS DEL ÍNDICE (Index Seek sin Sort) ===';
SELECT Id_pedido, Id_cliente, Modelo_torta, Fecha_entrega, Precio_pedido, Adelanto
FROM dbo.Pedido_Benchmark
WHERE Estado = 'Pendiente'
  AND Fecha_entrega BETWEEN '2025-07-01' AND '2025-07-31'
ORDER BY Fecha_entrega ASC;
GO

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO
