/* ============================================================================
   ARCHIVO 04: Modelo Dimensional Estrella (Kimball) — PasteleriaDW (Tema 5)
   Ejecutar antes de correr 02_python_etl_y_benchmark/02_etl_pasteleria_dw.py
   ============================================================================ */

USE master;
GO
IF DB_ID('PasteleriaDW') IS NOT NULL
BEGIN
    ALTER DATABASE PasteleriaDW SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE PasteleriaDW;
END
GO
CREATE DATABASE PasteleriaDW;
GO
USE PasteleriaDW;
GO

CREATE TABLE dbo.Dim_Tiempo (
    Sk_Tiempo INT PRIMARY KEY,
    Fecha DATE NOT NULL UNIQUE,
    Anio INT NOT NULL,
    Trimestre VARCHAR(10) NOT NULL,
    Mes INT NOT NULL,
    Nombre_Mes VARCHAR(20) NOT NULL,
    Dia_Semana VARCHAR(20) NOT NULL,
    Es_Fin_De_Semana BIT NOT NULL,
    Campania_Comercial VARCHAR(50) NOT NULL
);
GO

CREATE TABLE dbo.Dim_Cliente (
    Sk_Cliente INT PRIMARY KEY IDENTITY(1,1),
    Id_cliente_origen INT NOT NULL UNIQUE,
    Nombre_Anonimizado VARCHAR(100) NOT NULL,
    Zona_Distrito VARCHAR(80) NOT NULL,
    Segmento_Frecuencia VARCHAR(40) NOT NULL,
    Fecha_Carga DATETIME2 NOT NULL DEFAULT SYSDATETIME()
);
GO

CREATE TABLE dbo.Dim_Producto (
    Sk_Producto INT PRIMARY KEY IDENTITY(1,1),
    Id_producto_origen INT NOT NULL UNIQUE,
    Nombre_Producto VARCHAR(100) NOT NULL,
    Categoria_Tipo VARCHAR(50) NOT NULL,
    Rango_Precio VARCHAR(30) NOT NULL,
    Precio_Catalogo DECIMAL(10,2) NOT NULL
);
GO

CREATE TABLE dbo.Dim_Personalizacion (
    Sk_Personalizacion INT PRIMARY KEY IDENTITY(1,1),
    Modelo_Tematico VARCHAR(100) NOT NULL,
    Categoria_Evento VARCHAR(50) NOT NULL,
    Rango_Peso VARCHAR(30) NOT NULL,
    Complejidad_Decoracion VARCHAR(30) NOT NULL
);
GO

CREATE TABLE dbo.Fact_VentasPedidos (
    Sk_HechoVenta BIGINT PRIMARY KEY IDENTITY(1,1),
    Sk_Tiempo_Pedido INT NOT NULL FOREIGN KEY REFERENCES dbo.Dim_Tiempo(Sk_Tiempo),
    Sk_Tiempo_Entrega INT NOT NULL FOREIGN KEY REFERENCES dbo.Dim_Tiempo(Sk_Tiempo),
    Sk_Cliente INT NOT NULL FOREIGN KEY REFERENCES dbo.Dim_Cliente(Sk_Cliente),
    Sk_Producto INT NOT NULL FOREIGN KEY REFERENCES dbo.Dim_Producto(Sk_Producto),
    Sk_Personalizacion INT NOT NULL FOREIGN KEY REFERENCES dbo.Dim_Personalizacion(Sk_Personalizacion),
    Id_pedido_origen INT NULL,
    Id_venta_origen INT NULL,
    Tipo_Canal VARCHAR(20) NOT NULL,
    Estado_Pedido VARCHAR(20) NOT NULL,
    Cantidad_Unidades INT NOT NULL,
    Peso_Kg DECIMAL(6,2) NOT NULL,
    Monto_Bruto_Soles DECIMAL(10,2) NOT NULL,
    Adelanto_Recibido_Soles DECIMAL(10,2) NOT NULL,
    Saldo_Pendiente_Soles DECIMAL(10,2) NOT NULL,
    Costo_Estimado_Insumos_Soles DECIMAL(10,2) NOT NULL,
    Margen_Bruto_Soles DECIMAL(10,2) NOT NULL,
    Dias_LeadTime_Entrega INT NOT NULL,
    Entregado_A_Tiempo BIT NOT NULL
);
GO

CREATE NONCLUSTERED INDEX IX_FactVentas_TiempoEntrega ON dbo.Fact_VentasPedidos(Sk_Tiempo_Entrega);
CREATE NONCLUSTERED INDEX IX_FactVentas_Producto      ON dbo.Fact_VentasPedidos(Sk_Producto);
CREATE NONCLUSTERED INDEX IX_FactVentas_Cliente       ON dbo.Fact_VentasPedidos(Sk_Cliente);
GO

PRINT '>>> PasteleriaDW (Esquema Estrella Kimball) creado correctamente.';
GO
