/* Proyecto integrador CIIN1021P - Grupo 5 - Pastelería de Cajamarca
   Archivo 01: tablas, datos de prueba, funciones, triggers, procedimientos
   y la parte de seguridad (enmascaramiento y roles).

   Los datos (258 filas en total) los armamos nosotros tomando como base
   cómo trabaja la pastelería, pero con nombres y DNI inventados para no
   usar datos reales de clientes (Ley 29733). */

USE master;
GO
IF DB_ID('PasteleriaDB') IS NOT NULL
BEGIN
    ALTER DATABASE PasteleriaDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE PasteleriaDB;
END
GO
CREATE DATABASE PasteleriaDB;
GO
USE PasteleriaDB;
GO

------------------------------------------------
-- 1. TABLAS (normalizadas hasta 3FN)
------------------------------------------------

CREATE TABLE dbo.Cliente(
    Id_cliente INT PRIMARY KEY IDENTITY(1,1),
    Nombre VARCHAR(100) NOT NULL,
    Telefono VARCHAR(15),
    Dni VARCHAR(15) UNIQUE,
    Direccion VARCHAR(150)
);
GO

CREATE TABLE dbo.Producto(
    Id_producto INT PRIMARY KEY IDENTITY(1,1),
    Nombre_producto VARCHAR(100) NOT NULL,
    Tipo VARCHAR(50) NOT NULL,
    Precio DECIMAL(10,2) NOT NULL CHECK(Precio > 0)
);
GO

CREATE TABLE dbo.Ingrediente(
    Id_ingrediente INT PRIMARY KEY IDENTITY(1,1),
    Nombre VARCHAR(100) NOT NULL,
    Marca VARCHAR(100),
    Stock_actual DECIMAL(10,2) NOT NULL CHECK(Stock_actual >= 0),
    Unidad_medida VARCHAR(20) NOT NULL
);
GO

CREATE TABLE dbo.Pedido(
    Id_pedido INT PRIMARY KEY IDENTITY(1,1),
    Fecha_pedido DATE NOT NULL,
    Fecha_entrega DATE,
    Modelo_torta VARCHAR(100),
    Nombre_personalizado VARCHAR(100),
    Peso DECIMAL(5,2),
    Adelanto DECIMAL(10,2) DEFAULT 0 CHECK(Adelanto >= 0),
    Estado VARCHAR(20) DEFAULT 'Pendiente' CHECK(Estado IN ('Pendiente', 'En Preparacion', 'Entregado', 'Anulado')),
    Precio_pedido DECIMAL(10,2) CHECK (Precio_pedido > 0),
    Id_cliente INT NOT NULL,
    FOREIGN KEY(Id_cliente) REFERENCES dbo.Cliente(Id_cliente)
);
GO

CREATE TABLE dbo.Venta(
    Id_venta INT PRIMARY KEY IDENTITY(1,1),
    Fecha_venta DATE NOT NULL,
    Monto_total DECIMAL(10,2) NOT NULL CHECK (Monto_total > 0),
    Tipo_venta VARCHAR(20) CHECK(Tipo_venta IN ('Pedido', 'Mostrador')),
    Id_pedido INT NULL UNIQUE,
    FOREIGN KEY(Id_pedido) REFERENCES dbo.Pedido(Id_pedido)
);
GO

CREATE TABLE dbo.Compra(
    Id_compra INT PRIMARY KEY IDENTITY(1,1),
    Fecha_compra DATE NOT NULL,
    Total_compra DECIMAL(10,2) NOT NULL CHECK (Total_compra > 0)
);
GO

CREATE TABLE dbo.DetallePedido(
    Id_pedido INT NOT NULL,
    Id_producto INT NOT NULL,
    Cantidad INT NOT NULL CHECK(Cantidad > 0),
    Precio_unitario DECIMAL(10,2) NOT NULL CHECK(Precio_unitario > 0),
    PRIMARY KEY(Id_pedido, Id_producto),
    FOREIGN KEY(Id_pedido) REFERENCES dbo.Pedido(Id_pedido),
    FOREIGN KEY(Id_producto) REFERENCES dbo.Producto(Id_producto)
);
GO

CREATE TABLE dbo.DetalleCompra(
    Id_compra INT NOT NULL,
    Id_ingrediente INT NOT NULL,
    Cantidad DECIMAL(10,2) NOT NULL CHECK(Cantidad > 0),
    Precio_unitario DECIMAL(10,2) NOT NULL CHECK(Precio_unitario > 0),
    PRIMARY KEY(Id_compra, Id_ingrediente),
    FOREIGN KEY(Id_compra) REFERENCES dbo.Compra(Id_compra),
    FOREIGN KEY(Id_ingrediente) REFERENCES dbo.Ingrediente(Id_ingrediente)
);
GO

CREATE TABLE dbo.RecetaProducto(
    Id_producto INT NOT NULL,
    Id_ingrediente INT NOT NULL,
    Cantidad DECIMAL(10,2) NOT NULL CHECK(Cantidad > 0),
    PRIMARY KEY(Id_producto, Id_ingrediente),
    FOREIGN KEY(Id_producto) REFERENCES dbo.Producto(Id_producto),
    FOREIGN KEY(Id_ingrediente) REFERENCES dbo.Ingrediente(Id_ingrediente)
);
GO

------------------------------------------------
-- 2. DATOS DE PRUEBA - PRIMERA CARGA (148 filas)
------------------------------------------------

INSERT INTO dbo.Cliente(Nombre, Telefono, Dni, Direccion) VALUES
('Pedro Rojas','987111111','70111111','Av. Lima 101'),
('María Gómez','987111112','70111112','Av. Lima 102'),
('Carlos Díaz','987111113','70111113','Av. Lima 103'),
('Lucía Torres','987111114','70111114','Av. Lima 104'),
('José Ramos','987111115','70111115','Av. Lima 105'),
('Andrea León','987111116','70111116','Av. Lima 106'),
('Miguel Castro','987111117','70111117','Av. Lima 107'),
('Sofía Flores','987111118','70111118','Av. Lima 108'),
('Ricardo Vega','987111119','70111119','Av. Lima 109'),
('Paola Ruiz','987111120','70111120','Av. Lima 110'),
('Diego Mendoza','987111121','70111121','Av. Lima 111'),
('Valeria Paredes','987111122','70111122','Av. Lima 112'),
('Ana Torres','987654321','74125896','Los Olivos'),
('Luis Perez','999111222','78451236','Comas'),
('Carla Mendoza','988777666','71234589','Independencia');
GO

INSERT INTO dbo.Producto(Nombre_producto, Tipo, Precio) VALUES
('Torta Tres Leches','Torta',90),
('Torta Selva Negra','Torta',95),
('Torta de Fresa','Torta',80),
('Torta de Piña','Torta',75),
('Torta de Durazno','Torta',85),
('Cheesecake','Torta',70),
('Pie de Limón','Postre',50),
('Brownie','Postre',8),
('Galleta de Chocolate','Galleta',3),
('Empanada de Pollo','Snack',5),
('Pastel de Manzana','Postre',10),
('Cupcake de Chocolate','Cupcake',8),
('Torta Chocolate','Torta',85),
('Torta Vainilla','Torta',75),
('Cupcake Fresa','Cupcake',8),
('Bengala','Accesorio',5);
GO

INSERT INTO dbo.Ingrediente(Nombre, Marca, Stock_actual, Unidad_medida) VALUES
('Huevos','La Calera',120,'Unidad'),
('Leche','Gloria',30,'Litro'),
('Mantequilla','Manty',15,'Kg'),
('Fresa','Camposol',8,'Kg'),
('Vainilla','Universal',3,'Litro'),
('Azúcar Impalpable','Rubia',10,'Kg'),
('Manjar Blanco','Gloria',12,'Kg'),
('Crema de Leche','Gloria',8,'Litro'),
('Colorante Rojo','Universal',2,'Unidad'),
('Colorante Azul','Universal',2,'Unidad'),
('Chispas de Chocolate','Winter',5,'Kg'),
('Levadura','Nicolini',3,'Kg'),
('Cocoa','Winter',8,'Kg'),
('Queso Crema','Philadelphia',5,'Kg'),
('Aceite Vegetal','Primor',12,'Litro');
GO

INSERT INTO dbo.Pedido (Fecha_pedido, Fecha_entrega, Modelo_torta, Nombre_personalizado, Peso, Adelanto, Estado, Precio_pedido, Id_cliente) VALUES
('2025-07-05','2025-07-07','Mickey','Feliz Día Pedro',2,40,'Pendiente',100,3),
('2025-07-05','2025-07-08','Princesa','María',3,50,'Pendiente',130,4),
('2025-07-06','2025-07-08','Cars','Luis',2.5,45,'Entregado',120,5),
('2025-07-06','2025-07-09','Barbie','Ana',3,60,'Pendiente',150,6),
('2025-07-07','2025-07-10','Minecraft','Juan',2,40,'Pendiente',110,7),
('2025-07-07','2025-07-10','Dragon Ball','Diego',3,70,'Pendiente',160,8),
('2025-07-08','2025-07-11','Frozen','Camila',2.5,50,'Entregado',130,9),
('2025-07-08','2025-07-12','Spiderman','Mateo',3,60,'Pendiente',150,10),
('2025-07-09','2025-07-12','Unicornio','Lucía',2,45,'Pendiente',115,11),
('2025-07-09','2025-07-13','Coco','Pedro',3,60,'Pendiente',145,12),
('2025-07-10','2025-07-13','Avengers','Carlos',2.5,55,'Pendiente',135,13),
('2025-07-10','2025-07-14','Peppa Pig','Sofía',2,40,'Pendiente',110,14),
('2025-07-11','2025-07-14','Mario Bros','José',3,70,'Pendiente',160,15),
('2025-07-01','2025-07-03','Spiderman','Feliz cumpleaños Juan',2.5,50,'Pendiente',120,1),
('2025-07-02','2025-07-04','Frozen','Para Sofía',3.0,60,'Pendiente',140,2);
GO

INSERT INTO dbo.DetallePedido (Id_pedido, Id_producto, Cantidad, Precio_unitario) VALUES
(3,4,1,90), (4,5,1,95), (5,6,1,80), (6,7,1,75),
(7,8,1,85), (8,9,1,70), (9,10,2,8), (10,11,5,3),
(11,12,4,5), (12,13,2,10), (13,14,3,8), (14,15,1,90),
(15,1,1,85), (1,1,1,120), (1,4,1,5), (2,2,1,140);
GO

INSERT INTO dbo.Venta(Fecha_venta, Monto_total, Tipo_venta, Id_pedido) VALUES
('2025-07-07',100,'Pedido',3), ('2025-07-08',130,'Pedido',4),
('2025-07-08',120,'Pedido',5), ('2025-07-09',150,'Pedido',6),
('2025-07-10',110,'Pedido',7), ('2025-07-10',160,'Pedido',8),
('2025-07-11',130,'Pedido',9), ('2025-07-12',150,'Pedido',10),
('2025-07-12',115,'Pedido',11), ('2025-07-13',145,'Pedido',12),
('2025-07-13',135,'Pedido',13), ('2025-07-14',110,'Pedido',14),
('2025-07-14',160,'Pedido',15), ('2025-07-03',125,'Pedido',1),
('2025-07-04',140,'Pedido',2), ('2025-07-05',85,'Mostrador',NULL);
GO

INSERT INTO dbo.Compra(Fecha_compra, Total_compra) VALUES
('2025-07-01',300), ('2025-07-02',280), ('2025-07-03',350),
('2025-07-04',200), ('2025-07-05',400), ('2025-07-06',250),
('2025-07-07',320), ('2025-07-08',210), ('2025-07-09',370),
('2025-07-10',190), ('2025-07-11',410), ('2025-07-12',290),
('2025-07-13',330), ('2025-06-28',250), ('2025-06-30',180);
GO

INSERT INTO dbo.DetalleCompra (Id_compra, Id_ingrediente, Cantidad, Precio_unitario) VALUES
(3,4,50,0.50), (3,5,10,8), (4,6,15,6), (5,7,20,12),
(5,8,8,15), (6,9,2,7), (7,10,2,7), (8,11,10,9),
(9,12,5,4), (10,1,20,5), (11,2,15,4), (12,3,10,15),
(13,4,30,0.50), (1,1,10,5), (1,2,5,4), (2,3,3,15), (2,4,30,0.5);
GO

INSERT INTO dbo.RecetaProducto (Id_producto, Id_ingrediente, Cantidad) VALUES
(1,1,6), (1,2,1), (1,3,1), (2,1,5), (2,2,1), (2,5,1),
(3,1,3), (3,4,1), (4,1,4), (4,7,1), (5,1,5), (5,8,1),
(6,1,4), (6,2,1), (7,2,1), (8,3,1), (9,2,0.5), (10,1,1),
(11,2,0.5), (12,1,2), (13,1,2), (14,1,3), (15,1,6);
GO

------------------------------------------------
-- 2.1 SEGUNDA CARGA DE DATOS (+110 filas)
------------------------------------------------
-- Agregamos clientes con direcciones reales de Cajamarca, más productos,
-- insumos, compras y recetas. No metemos pedidos nuevos para que las pruebas
-- del archivo 02 sigan usando los pedidos #16 y #17.
-- Los insumos nuevos tienen stock mayor a 5 para no alterar los críticos.

INSERT INTO dbo.Cliente(Nombre, Telefono, Dni, Direccion) VALUES
('Rosa Chávez','976200101','45120301','Jr. Amalia Puga 345, Cajamarca'),
('Jorge Silva','976200102','45120302','Jr. Del Comercio 512, Cajamarca'),
('Milagros Cerna','976200103','45120303','Av. Atahualpa 820, Cajamarca'),
('Fernando Quispe','976200104','45120304','Jr. Dos de Mayo 230, Cajamarca'),
('Katherine Vásquez','976200105','45120305','Jr. Silva Santisteban 118, Cajamarca'),
('Raúl Alcántara','976200106','45120306','Av. Vía de Evitamiento Norte 1450, Cajamarca'),
('Gabriela Rojas','976200107','45120307','Jr. Junín 760, Cajamarca'),
('Óscar Mendoza','976200108','45120308','Av. Independencia 455, Cajamarca'),
('Yesenia Chuquilín','976200109','45120309','Jr. Belén 620, Cajamarca'),
('Manuel Tello','976200110','45120310','Av. Hoyos Rubio 1020, Cajamarca'),
('Daniela Infante','976200111','45120311','Jr. Apurímac 330, Cajamarca'),
('Hugo Sánchez','976200112','45120312','Jr. Tarapacá 415, Cajamarca'),
('Carmen Llanos','976200113','45120313','Av. Mario Urteaga 905, Cajamarca'),
('Alexis Huamán','976200114','45120314','Jr. Huánuco 280, Cajamarca'),
('Patricia Terán','976200115','45120315','Av. Manco Cápac 1180, Baños del Inca');
GO

INSERT INTO dbo.Producto(Nombre_producto, Tipo, Precio) VALUES
('Torta de Lúcuma','Torta',90),
('Torta Red Velvet','Torta',100),
('Torta de Maracuyá','Torta',85),
('Torta Moka','Torta',95),
('Torta de Zanahoria','Torta',80),
('Alfajor de Manjar','Galleta',2.5),
('Galleta de Avena','Galleta',2),
('Cupcake Vainilla','Cupcake',7),
('Cupcake Red Velvet','Cupcake',9),
('Mil Hojas','Postre',9),
('Pye de Manzana','Postre',45),
('Empanada de Carne','Snack',5),
('Vela Número','Accesorio',4),
('Topper Personalizado','Accesorio',12);
GO

INSERT INTO dbo.Ingrediente(Nombre, Marca, Stock_actual, Unidad_medida) VALUES
('Harina Preparada','Blanca Flor',25,'Kg'),
('Azúcar Blanca','Cartavio',30,'Kg'),
('Lúcuma en Pulpa','Frutos del Norte',6,'Kg'),
('Maracuyá en Pulpa','Frutos del Norte',7,'Kg'),
('Café Instantáneo','Nescafé',6,'Kg'),
('Zanahoria','Mercado Central',10,'Kg'),
('Avena','Quaker',12,'Kg'),
('Manzana','Mercado Central',15,'Kg'),
('Carne Molida','San Fernando',8,'Kg'),
('Fondant Blanco','Fleibor',9,'Kg');
GO

INSERT INTO dbo.Compra(Fecha_compra, Total_compra) VALUES
('2025-07-14',130), ('2025-07-15',125), ('2025-07-16',140),
('2025-07-17',115), ('2025-07-18',122), ('2025-07-19',110),
('2025-07-20',135), ('2025-07-21',125), ('2025-07-22',168),
('2025-07-23',111), ('2025-07-24',129), ('2025-07-25',120),
('2025-07-26',104), ('2025-07-27',104), ('2025-07-28',140);
GO

-- Cada compra nueva cuadra con la suma de su detalle (Cantidad x Precio)
INSERT INTO dbo.DetalleCompra (Id_compra, Id_ingrediente, Cantidad, Precio_unitario) VALUES
(16,16,20,4.5), (16,17,10,4),
(17,18,5,15), (17,19,5,10),
(18,1,60,0.5), (18,2,20,4.5), (18,3,2,10),
(19,20,3,25), (19,21,8,5),
(20,22,10,4.2), (20,23,10,8),
(21,24,5,18), (21,25,1,20),
(22,13,5,15), (22,11,5,12),
(23,14,4,23), (23,15,6,5.5),
(24,7,6,13), (24,8,6,15),
(25,5,3,22), (25,6,5,9),
(26,16,10,4.5), (26,17,10,4), (26,22,10,4.4),
(27,1,40,0.5), (27,2,15,4), (27,3,4,10),
(28,19,4,10), (28,18,4,16),
(29,24,5,18), (29,25,1,14),
(30,23,10,8), (30,21,12,5);
GO

INSERT INTO dbo.RecetaProducto (Id_producto, Id_ingrediente, Cantidad) VALUES
(17,18,0.5), (17,16,0.5), (17,1,4),
(18,9,0.1), (18,14,0.5), (18,16,0.5),
(19,19,0.5), (19,16,0.5), (19,1,4),
(20,20,0.1), (20,13,0.3), (20,16,0.5),
(21,21,0.5), (21,16,0.5), (21,15,0.2),
(22,7,0.05), (23,22,0.05), (24,5,0.01), (25,9,0.01),
(26,16,0.1), (27,23,0.5), (28,24,0.05), (30,25,0.1);
GO

------------------------------------------------
-- 3. AUDITORÍA, FUNCIONES, TRIGGERS Y PROCEDIMIENTOS
------------------------------------------------
-- Aquí se guarda todo lo que pasa en Pedido e Ingrediente

CREATE TABLE dbo.Log_Auditoria (
    Id_log INT PRIMARY KEY IDENTITY(1,1),
    Fecha_evento DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    Usuario_bd NVARCHAR(128) NOT NULL DEFAULT SYSTEM_USER,
    Host_origen NVARCHAR(128) NOT NULL DEFAULT HOST_NAME(),
    Aplicacion NVARCHAR(128) NOT NULL DEFAULT APP_NAME(),
    Tabla_afectada VARCHAR(60) NOT NULL,
    Tipo_operacion VARCHAR(30) NOT NULL,
    Id_registro_ref VARCHAR(50) NULL,
    Valores_anteriores NVARCHAR(MAX) NULL,
    Valores_nuevos NVARCHAR(MAX) NULL,
    Resultado VARCHAR(20) NOT NULL DEFAULT 'EXITO',
    Mensaje_detalle NVARCHAR(500) NULL
);
GO

-- Devuelve cuánto le falta pagar al cliente (precio - adelanto)
CREATE OR ALTER FUNCTION dbo.fn_CalcularSaldoPendientePedido (@Id_pedido INT)
RETURNS DECIMAL(10,2)
AS
BEGIN
    DECLARE @Precio DECIMAL(10,2) = 0;
    DECLARE @Adelanto DECIMAL(10,2) = 0;
    DECLARE @Estado VARCHAR(20);
    DECLARE @Saldo DECIMAL(10,2) = 0;

    SELECT
        @Precio = ISNULL(Precio_pedido, 0),
        @Adelanto = ISNULL(Adelanto, 0),
        @Estado = Estado
    FROM dbo.Pedido
    WHERE Id_pedido = @Id_pedido;

    IF @Estado IN ('Entregado', 'Anulado')
        SET @Saldo = 0.00;
    ELSE IF @Precio > @Adelanto
        SET @Saldo = @Precio - @Adelanto;
    ELSE
        SET @Saldo = 0.00;

    RETURN @Saldo;
END;
GO

-- Lista los insumos que están por debajo del stock que le pasemos
CREATE OR ALTER FUNCTION dbo.fn_ObtenerInsumosCriticos (@UmbralStock DECIMAL(10,2))
RETURNS TABLE
AS
RETURN
(
    SELECT
        i.Id_ingrediente,
        i.Nombre AS Ingrediente,
        i.Marca,
        i.Stock_actual,
        i.Unidad_medida,
        COUNT(rp.Id_producto) AS Productos_Afectados,
        CASE
            WHEN i.Stock_actual <= 2 THEN 'CRÍTICO INMEDIATO'
            WHEN i.Stock_actual <= @UmbralStock THEN 'REABASTECIMIENTO URGENTE'
            ELSE 'NORMAL'
        END AS Nivel_Alerta
    FROM dbo.Ingrediente i
    LEFT JOIN dbo.RecetaProducto rp ON i.Id_ingrediente = rp.Id_ingrediente
    WHERE i.Stock_actual <= @UmbralStock
    GROUP BY i.Id_ingrediente, i.Nombre, i.Marca, i.Stock_actual, i.Unidad_medida
);
GO

-- Trigger que registra en el log cada insert, update o delete de Pedido
CREATE OR ALTER TRIGGER dbo.trg_Auditoria_Pedido
ON dbo.Pedido
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Operacion VARCHAR(30);

    IF EXISTS (SELECT 1 FROM inserted) AND EXISTS (SELECT 1 FROM deleted)
        SET @Operacion = 'UPDATE';
    ELSE IF EXISTS (SELECT 1 FROM inserted)
        SET @Operacion = 'INSERT';
    ELSE
        SET @Operacion = 'DELETE';

    INSERT INTO dbo.Log_Auditoria (
        Tabla_afectada, Tipo_operacion, Id_registro_ref,
        Valores_anteriores, Valores_nuevos, Resultado, Mensaje_detalle
    )
    SELECT
        'Pedido',
        @Operacion,
        CAST(ISNULL(i.Id_pedido, d.Id_pedido) AS VARCHAR(50)),
        CASE WHEN d.Id_pedido IS NOT NULL THEN
            CONCAT('Estado:', d.Estado, ' | Adelanto:', d.Adelanto, ' | Precio:', d.Precio_pedido, ' | Entrega:', CONVERT(VARCHAR(10), d.Fecha_entrega, 120))
        ELSE NULL END,
        CASE WHEN i.Id_pedido IS NOT NULL THEN
            CONCAT('Estado:', i.Estado, ' | Adelanto:', i.Adelanto, ' | Precio:', i.Precio_pedido, ' | Entrega:', CONVERT(VARCHAR(10), i.Fecha_entrega, 120))
        ELSE NULL END,
        'EXITO',
        CONCAT('Trigger DML ejecutado por operación ', @Operacion, ' en tabla Pedido.')
    FROM inserted i
    FULL OUTER JOIN deleted d ON i.Id_pedido = d.Id_pedido;
END;
GO

-- Trigger que no deja el stock en negativo y avisa si un insumo queda bajo
CREATE OR ALTER TRIGGER dbo.trg_Integridad_IngredienteStock
ON dbo.Ingrediente
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN deleted d ON i.Id_ingrediente = d.Id_ingrediente
        WHERE i.Stock_actual < 0
    )
    BEGIN
        RAISERROR('Violación de integridad: El stock del ingrediente no puede ser negativo.', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END;

    INSERT INTO dbo.Log_Auditoria (
        Tabla_afectada, Tipo_operacion, Id_registro_ref,
        Valores_anteriores, Valores_nuevos, Resultado, Mensaje_detalle
    )
    SELECT
        'Ingrediente',
        'UPDATE_STOCK',
        CAST(i.Id_ingrediente AS VARCHAR(50)),
        CONCAT('Stock_anterior:', d.Stock_actual, ' ', d.Unidad_medida),
        CONCAT('Stock_nuevo:', i.Stock_actual, ' ', i.Unidad_medida),
        CASE WHEN i.Stock_actual <= 5 THEN 'ADVERTENCIA' ELSE 'EXITO' END,
        CASE WHEN i.Stock_actual <= 5
             THEN CONCAT('ALERTA DE STOCK CRÍTICO para insumo: ', i.Nombre)
             ELSE CONCAT('Actualización regular de stock para insumo: ', i.Nombre)
        END
    FROM inserted i
    INNER JOIN deleted d ON i.Id_ingrediente = d.Id_ingrediente
    WHERE i.Stock_actual <> d.Stock_actual;
END;
GO

-- SP 1: registra un pedido nuevo y descuenta los insumos.
-- Si no alcanza el stock, vuelve al SAVEPOINT pero el pedido se queda guardado
CREATE OR ALTER PROCEDURE dbo.usp_RegistrarPedidoPersonalizado
    @Id_cliente INT,
    @Fecha_pedido DATE,
    @Fecha_entrega DATE,
    @Modelo_torta VARCHAR(100),
    @Nombre_personalizado VARCHAR(100),
    @Peso DECIMAL(5,2),
    @Adelanto DECIMAL(10,2),
    @Precio_pedido DECIMAL(10,2),
    @Id_producto INT,
    @Cantidad INT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @NuevoIdPedido INT;
    DECLARE @PrecioUnitarioProducto DECIMAL(10,2);

    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM dbo.Cliente WHERE Id_cliente = @Id_cliente)
            THROW 50001, 'El cliente especificado no existe en la base de datos.', 1;

        IF @Fecha_entrega < @Fecha_pedido
            THROW 50002, 'Inconsistencia temporal: La fecha de entrega no puede ser anterior a la fecha de pedido.', 1;

        IF @Adelanto > @Precio_pedido OR @Adelanto < (@Precio_pedido * 0.30)
            THROW 50003, 'Política financiera: El adelanto debe ser al menos el 30% del precio total y no superar el 100%.', 1;

        SELECT @PrecioUnitarioProducto = Precio FROM dbo.Producto WHERE Id_producto = @Id_producto;
        IF @PrecioUnitarioProducto IS NULL
            THROW 50004, 'El producto base solicitado no existe en el catálogo.', 1;

        BEGIN TRANSACTION;

        INSERT INTO dbo.Pedido (
            Fecha_pedido, Fecha_entrega, Modelo_torta, Nombre_personalizado,
            Peso, Adelanto, Estado, Precio_pedido, Id_cliente
        )
        VALUES (
            @Fecha_pedido, @Fecha_entrega, LTRIM(RTRIM(@Modelo_torta)), LTRIM(RTRIM(@Nombre_personalizado)),
            @Peso, @Adelanto, 'Pendiente', @Precio_pedido, @Id_cliente
        );

        SET @NuevoIdPedido = SCOPE_IDENTITY();

        INSERT INTO dbo.DetallePedido (Id_pedido, Id_producto, Cantidad, Precio_unitario)
        VALUES (@NuevoIdPedido, @Id_producto, @Cantidad, @PrecioUnitarioProducto);

        SAVE TRANSACTION sp_PedidoRegistrado;

        IF EXISTS (
            SELECT 1
            FROM dbo.RecetaProducto rp
            INNER JOIN dbo.Ingrediente i ON rp.Id_ingrediente = i.Id_ingrediente
            WHERE rp.Id_producto = @Id_producto
              AND i.Stock_actual < (rp.Cantidad * @Cantidad)
        )
        BEGIN
            ROLLBACK TRANSACTION sp_PedidoRegistrado;

            INSERT INTO dbo.Log_Auditoria (
                Tabla_afectada, Tipo_operacion, Id_registro_ref,
                Valores_nuevos, Resultado, Mensaje_detalle
            )
            VALUES (
                'Pedido/Ingrediente', 'SAVEPOINT_ROLLBACK', CAST(@NuevoIdPedido AS VARCHAR(50)),
                CONCAT('Id_producto:', @Id_producto, ' | Cantidad:', @Cantidad),
                'ADVERTENCIA',
                'Pedido registrado exitosamente, pero el descuento automático de stock se revirtió al SAVEPOINT sp_PedidoRegistrado por stock insuficiente de insumos.'
            );

            COMMIT TRANSACTION;
            RETURN;
        END;

        UPDATE i
        SET i.Stock_actual = i.Stock_actual - (rp.Cantidad * @Cantidad)
        FROM dbo.Ingrediente i
        INNER JOIN dbo.RecetaProducto rp ON i.Id_ingrediente = rp.Id_ingrediente
        WHERE rp.Id_producto = @Id_producto;

        UPDATE dbo.Pedido
        SET Estado = 'En Preparacion'
        WHERE Id_pedido = @NuevoIdPedido;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        DECLARE @ErrorMessage NVARCHAR(4000) = ERROR_MESSAGE();
        DECLARE @ErrorNumber INT = ERROR_NUMBER();

        INSERT INTO dbo.Log_Auditoria (
            Tabla_afectada, Tipo_operacion, Id_registro_ref,
            Valores_nuevos, Resultado, Mensaje_detalle
        )
        VALUES (
            'Pedido', 'ERROR_ROLLBACK', CAST(ISNULL(@Id_cliente, 0) AS VARCHAR(50)),
            CONCAT('Modelo:', @Modelo_torta, ' | Adelanto:', @Adelanto, ' | Precio:', @Precio_pedido),
            'ERROR',
            CONCAT('Error SQL [', @ErrorNumber, ']: ', @ErrorMessage)
        );

        THROW;
    END CATCH
END;
GO

-- SP 2: marca el pedido como entregado y crea (o actualiza) su venta
CREATE OR ALTER PROCEDURE dbo.usp_ConfirmarEntregaYGenerarVenta
    @Id_pedido INT,
    @Fecha_entrega_real DATE
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @EstadoActual VARCHAR(20);
    DECLARE @PrecioTotal DECIMAL(10,2);
    DECLARE @SaldoPendiente DECIMAL(10,2);
    DECLARE @IdVentaGenerada INT;

    BEGIN TRY
        SELECT
            @EstadoActual = Estado,
            @PrecioTotal = Precio_pedido
        FROM dbo.Pedido
        WHERE Id_pedido = @Id_pedido;

        IF @EstadoActual IS NULL
            THROW 50010, 'El pedido indicado no existe.', 1;

        IF @EstadoActual = 'Entregado'
            THROW 50011, 'El pedido ya figura como Entregado.', 1;

        SET @SaldoPendiente = dbo.fn_CalcularSaldoPendientePedido(@Id_pedido);

        BEGIN TRANSACTION;

        UPDATE dbo.Pedido
        SET Estado = 'Entregado',
            Fecha_entrega = @Fecha_entrega_real
        WHERE Id_pedido = @Id_pedido;

        IF NOT EXISTS (SELECT 1 FROM dbo.Venta WHERE Id_pedido = @Id_pedido)
        BEGIN
            INSERT INTO dbo.Venta (Fecha_venta, Monto_total, Tipo_venta, Id_pedido)
            VALUES (@Fecha_entrega_real, @PrecioTotal, 'Pedido', @Id_pedido);
            SET @IdVentaGenerada = SCOPE_IDENTITY();
        END
        ELSE
        BEGIN
            UPDATE dbo.Venta
            SET Fecha_venta = @Fecha_entrega_real,
                Monto_total = @PrecioTotal
            WHERE Id_pedido = @Id_pedido;
            SELECT @IdVentaGenerada = Id_venta FROM dbo.Venta WHERE Id_pedido = @Id_pedido;
        END

        INSERT INTO dbo.Log_Auditoria (
            Tabla_afectada, Tipo_operacion, Id_registro_ref,
            Valores_nuevos, Resultado, Mensaje_detalle
        )
        VALUES (
            'Venta', 'SP_LIQUIDACION', CAST(@IdVentaGenerada AS VARCHAR(50)),
            CONCAT('Id_pedido:', @Id_pedido, ' | Monto_total:', @PrecioTotal, ' | Saldo_cobrado:', @SaldoPendiente),
            'EXITO',
            'Liquidación de entrega y generación de comprobante de venta completada.'
        );

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        INSERT INTO dbo.Log_Auditoria (
            Tabla_afectada, Tipo_operacion, Id_registro_ref,
            Resultado, Mensaje_detalle
        )
        VALUES (
            'Venta', 'ERROR_ROLLBACK', CAST(@Id_pedido AS VARCHAR(50)),
            'ERROR', CONCAT('Fallo en liquidación de pedido: ', ERROR_MESSAGE())
        );
        THROW;
    END CATCH
END;
GO

-- SP 3 (Tema 2, cursor): recorre los insumos críticos uno por uno,
-- del que tiene menos stock al que tiene más, y los deja en el log
CREATE OR ALTER PROCEDURE dbo.usp_AuditarReposicionInsumosCursor
    @UmbralStock DECIMAL(10,2) = 5.00
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @IdIng INT, @Nombre VARCHAR(100), @Stock DECIMAL(10,2),
            @Unidad VARCHAR(20), @Nivel VARCHAR(40), @Orden INT = 0;

    DECLARE cur_InsumosCriticos CURSOR LOCAL FAST_FORWARD FOR
        SELECT Id_ingrediente, Ingrediente, Stock_actual, Unidad_medida, Nivel_Alerta
        FROM dbo.fn_ObtenerInsumosCriticos(@UmbralStock)
        ORDER BY Stock_actual ASC, Productos_Afectados DESC;

    OPEN cur_InsumosCriticos;
    FETCH NEXT FROM cur_InsumosCriticos INTO @IdIng, @Nombre, @Stock, @Unidad, @Nivel;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @Orden = @Orden + 1;

        INSERT INTO dbo.Log_Auditoria (
            Tabla_afectada, Tipo_operacion, Id_registro_ref,
            Valores_nuevos, Resultado, Mensaje_detalle
        )
        VALUES (
            'Ingrediente',
            'CURSOR_ALERTA_STOCK',
            CAST(@IdIng AS VARCHAR(50)),
            CONCAT('Prioridad:#', @Orden, ' | Stock:', @Stock, ' ', @Unidad, ' | Nivel:', @Nivel),
            'ADVERTENCIA',
            CONCAT('Revisión secuencial por cursor: programar compra para ', @Nombre)
        );

        FETCH NEXT FROM cur_InsumosCriticos INTO @IdIng, @Nombre, @Stock, @Unidad, @Nivel;
    END;

    CLOSE cur_InsumosCriticos;
    DEALLOCATE cur_InsumosCriticos;

    PRINT CONCAT('Cursor finalizado. Insumos críticos auditados: ', @Orden);
END;
GO

------------------------------------------------
-- 4. SEGURIDAD: ENMASCARAMIENTO (DDM) Y ROLES
------------------------------------------------
-- Se ocultan parte del DNI, del teléfono y toda la dirección

ALTER TABLE dbo.Cliente
ALTER COLUMN Dni ADD MASKED WITH (FUNCTION = 'partial(2, "****", 2)');

ALTER TABLE dbo.Cliente
ALTER COLUMN Telefono ADD MASKED WITH (FUNCTION = 'partial(3, "****", 2)');

ALTER TABLE dbo.Cliente
ALTER COLUMN Direccion ADD MASKED WITH (FUNCTION = 'default()');
GO

CREATE OR ALTER VIEW dbo.vw_Pedidos_Analitica_Segura
AS
SELECT
    p.Id_pedido,
    p.Fecha_pedido,
    p.Fecha_entrega,
    p.Modelo_torta,
    p.Peso,
    p.Adelanto,
    p.Precio_pedido,
    dbo.fn_CalcularSaldoPendientePedido(p.Id_pedido) AS Saldo_Pendiente,
    p.Estado,
    c.Id_cliente,
    CONCAT(LEFT(c.Nombre, 1), '*** (Cliente #', c.Id_cliente, ')') AS Cliente_Seudonimizado
FROM dbo.Pedido p
INNER JOIN dbo.Cliente c ON p.Id_cliente = c.Id_cliente;
GO

CREATE ROLE rol_admin_pasteleria;
CREATE ROLE rol_analista_datos;
CREATE ROLE rol_auditor_seguridad;
GO

-- Cada rol solo tiene lo que necesita para su trabajo
GRANT CONTROL ON DATABASE::PasteleriaDB TO rol_admin_pasteleria;
DENY DELETE, UPDATE ON dbo.Log_Auditoria TO rol_admin_pasteleria;

GRANT SELECT ON dbo.vw_Pedidos_Analitica_Segura TO rol_analista_datos;
GRANT SELECT ON dbo.Producto TO rol_analista_datos;
GRANT SELECT ON dbo.Ingrediente TO rol_analista_datos;
GRANT SELECT ON dbo.Venta TO rol_analista_datos;
GRANT SELECT ON dbo.DetallePedido TO rol_analista_datos;
GRANT SELECT ON dbo.fn_ObtenerInsumosCriticos TO rol_analista_datos;
GRANT EXECUTE ON dbo.fn_CalcularSaldoPendientePedido TO rol_analista_datos;
GRANT EXECUTE ON dbo.usp_RegistrarPedidoPersonalizado TO rol_analista_datos;
GRANT EXECUTE ON dbo.usp_ConfirmarEntregaYGenerarVenta TO rol_analista_datos;
DENY SELECT, INSERT, UPDATE, DELETE ON dbo.Cliente TO rol_analista_datos;
DENY SELECT, INSERT, UPDATE, DELETE ON dbo.Log_Auditoria TO rol_analista_datos;

GRANT SELECT ON dbo.Log_Auditoria TO rol_auditor_seguridad;
GRANT SELECT ON dbo.vw_Pedidos_Analitica_Segura TO rol_auditor_seguridad;
DENY INSERT, UPDATE, DELETE ON SCHEMA::dbo TO rol_auditor_seguridad;
GO

-- Usuarios sin login, solo para probar los permisos en el archivo 02
CREATE USER usr_admin_test WITHOUT LOGIN;
CREATE USER usr_analista_test WITHOUT LOGIN;
CREATE USER usr_auditor_test WITHOUT LOGIN;

ALTER ROLE rol_admin_pasteleria ADD MEMBER usr_admin_test;
ALTER ROLE rol_analista_datos ADD MEMBER usr_analista_test;
ALTER ROLE rol_auditor_seguridad ADD MEMBER usr_auditor_test;
GO

-- Índices para que las consultas por estado y por producto vayan más rápido
CREATE NONCLUSTERED INDEX IX_Pedido_Estado_FechaEntrega_Covering
ON dbo.Pedido (Estado ASC, Fecha_entrega ASC)
INCLUDE (Id_cliente, Modelo_torta, Precio_pedido, Adelanto);
GO

CREATE NONCLUSTERED INDEX IX_DetallePedido_IdProducto_Covering
ON dbo.DetallePedido (Id_producto ASC)
INCLUDE (Cantidad, Precio_unitario);
GO

PRINT '>>> PasteleriaDB creada correctamente (Tablas 3FN, Datos base, SPs, Triggers, Cursor, DDM y Roles).';
GO
