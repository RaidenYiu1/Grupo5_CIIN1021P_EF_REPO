/* Archivo 03: respaldos, restauración y prueba de rendimiento con índice.
   Antes de correrlo:
   - crear la carpeta C:\Backups_Pasteleria\
   - activar el plan de ejecución real en SSMS (Ctrl+M) */

USE master;
GO

-- PARTE A: backup completo, diferencial y restauración de prueba

-- 1. Modelo de recuperación completo
ALTER DATABASE PasteleriaDB SET RECOVERY FULL;
GO

-- 2. Backup completo
BACKUP DATABASE PasteleriaDB
TO DISK = 'C:\Backups_Pasteleria\PasteleriaDB_FULL.bak'
WITH FORMAT, INIT, COMPRESSION, STATS = 10,
     NAME = 'PasteleriaDB - Respaldo Completo Semanal';
GO

-- 3. Revisar que el backup no esté dañado
RESTORE VERIFYONLY
FROM DISK = 'C:\Backups_Pasteleria\PasteleriaDB_FULL.bak';
GO

-- 4. Backup diferencial (solo lo que cambió)
BACKUP DATABASE PasteleriaDB
TO DISK = 'C:\Backups_Pasteleria\PasteleriaDB_DIFF.bak'
WITH DIFFERENTIAL, INIT, COMPRESSION, STATS = 10,
     NAME = 'PasteleriaDB - Respaldo Diferencial Diario';
GO

-- 5. Restauramos en otra base (PasteleriaDB_RestoreTest):
--    primero el completo con NORECOVERY y luego el diferencial con RECOVERY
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

-- 6. Comparamos los conteos de la original con la restaurada, deben ser iguales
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


-- PARTE B: prueba de rendimiento con 10 000 pedidos, antes y después del índice
-- Usamos una tabla aparte (Pedido_Benchmark) para no tocar los datos reales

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

-- Llenamos la tabla con 10 000 filas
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

-- Limpiamos la caché para que la medición sea justa (solo en pruebas)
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

-- Ahora creamos el índice y volvemos a medir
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
