/* =========================================================
   Evidencia de aprendizaje 2 - Base de datos Staging
   Origen : Jardineria     Destino : Staging
   Motor  : SQL Server (Transact-SQL)
   Requisito: la base Jardineria ya debe existir y tener datos.
   ========================================================= */

/* ---------- 1. CREAR LA BASE DE DATOS STAGING ---------- */
USE master;
GO
IF DB_ID('Staging') IS NOT NULL
BEGIN
    ALTER DATABASE Staging SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE Staging;
END
GO
CREATE DATABASE Staging;
GO
USE Staging;
GO

/* ---------- 2. CREAR LAS TABLAS (sin PK, FK ni IDENTITY) ---------- */
CREATE TABLE dbo.stg_oficina (
    ID_oficina   INT,
    descripcion  NVARCHAR(10),
    ciudad       NVARCHAR(30),
    pais         NVARCHAR(50),
    region       NVARCHAR(50)
);

CREATE TABLE dbo.stg_empleado (
    ID_empleado     INT,
    nombre_completo NVARCHAR(150),
    puesto          NVARCHAR(50),
    ID_oficina      INT,
    ID_jefe         INT
);

CREATE TABLE dbo.stg_categoria (
    Id_Categoria   INT,
    Desc_Categoria NVARCHAR(50)
);

CREATE TABLE dbo.stg_cliente (
    ID_cliente             INT,
    nombre_cliente         NVARCHAR(50),
    ciudad                 NVARCHAR(50),
    region                 NVARCHAR(50),
    pais                   NVARCHAR(50),
    limite_credito         NUMERIC(15,2),
    ID_empleado_rep_ventas INT,
    es_duplicado           BIT
);

CREATE TABLE dbo.stg_producto (
    ID_producto       VARCHAR(15),
    nombre            NVARCHAR(70),
    Categoria         INT,
    proveedor         NVARCHAR(50),
    cantidad_en_stock SMALLINT,
    precio_venta      NUMERIC(15,2),
    precio_proveedor  NUMERIC(15,2)
);

CREATE TABLE dbo.stg_pedido (
    ID_pedido           INT,
    fecha_pedido        DATE,
    fecha_esperada      DATE,
    fecha_entrega       DATE,
    estado              NVARCHAR(15),
    ID_cliente          INT,
    observacion_calidad NVARCHAR(60)
);

CREATE TABLE dbo.stg_detalle_pedido (
    ID_pedido     INT,
    ID_producto   VARCHAR(15),
    cantidad      INT,
    precio_unidad NUMERIC(15,2),
    numero_linea  SMALLINT,
    importe_linea NUMERIC(17,2)
);

CREATE TABLE dbo.stg_pago (
    ID_cliente     INT,
    forma_pago     NVARCHAR(40),
    id_transaccion NVARCHAR(50),
    fecha_pago     DATE,
    total          NUMERIC(15,2)
);
GO

/* ---------- 3. CARGAR LOS DATOS DESDE JARDINERIA ---------- */
INSERT INTO dbo.stg_oficina (ID_oficina, descripcion, ciudad, pais, region)
SELECT ID_oficina, Descripcion, ciudad, pais, NULLIF(region, '')
FROM Jardineria.dbo.oficina;

INSERT INTO dbo.stg_categoria (Id_Categoria, Desc_Categoria)
SELECT Id_Categoria, Desc_Categoria
FROM Jardineria.dbo.Categoria_producto;

INSERT INTO dbo.stg_empleado (ID_empleado, nombre_completo, puesto, ID_oficina, ID_jefe)
SELECT ID_empleado,
       LTRIM(RTRIM(CONCAT(nombre, ' ', apellido1, ' ', ISNULL(apellido2, '')))),
       puesto, ID_oficina, ID_jefe
FROM Jardineria.dbo.empleado;

INSERT INTO dbo.stg_cliente (ID_cliente, nombre_cliente, ciudad, region, pais,
                             limite_credito, ID_empleado_rep_ventas, es_duplicado)
SELECT c.ID_cliente, c.nombre_cliente, c.ciudad, NULLIF(c.region, ''), c.pais,
       c.limite_credito, c.ID_empleado_rep_ventas,
       CASE WHEN ROW_NUMBER() OVER (PARTITION BY c.nombre_cliente, c.telefono
                                    ORDER BY c.ID_cliente) > 1
            THEN 1 ELSE 0 END
FROM Jardineria.dbo.cliente AS c;

INSERT INTO dbo.stg_producto (ID_producto, nombre, Categoria, proveedor,
                              cantidad_en_stock, precio_venta, precio_proveedor)
SELECT CASE WHEN p.ID_producto LIKE 'FR[0-9]%'
            THEN STUFF(p.ID_producto, 3, 0, '-')
            ELSE p.ID_producto END,
       LTRIM(RTRIM(p.nombre)), p.Categoria, p.proveedor,
       p.cantidad_en_stock, p.precio_venta, p.precio_proveedor
FROM Jardineria.dbo.producto AS p;

INSERT INTO dbo.stg_pedido (ID_pedido, fecha_pedido, fecha_esperada, fecha_entrega,
                            estado, ID_cliente, observacion_calidad)
SELECT p.ID_pedido, p.fecha_pedido, p.fecha_esperada, p.fecha_entrega,
       p.estado, p.ID_cliente,
       CASE
         WHEN p.fecha_esperada < p.fecha_pedido
              THEN N'Fecha esperada anterior al pedido'
         WHEN p.estado = 'Entregado' AND p.fecha_entrega IS NULL
              THEN N'Entregado sin fecha de entrega'
         WHEN p.estado = 'Pendiente' AND p.fecha_entrega IS NOT NULL
              THEN N'Pendiente con fecha de entrega'
         ELSE N'OK'
       END
FROM Jardineria.dbo.pedido AS p;

INSERT INTO dbo.stg_detalle_pedido (ID_pedido, ID_producto, cantidad,
                                    precio_unidad, numero_linea, importe_linea)
SELECT d.ID_pedido,
       CASE WHEN d.ID_producto LIKE 'FR[0-9]%'
            THEN STUFF(d.ID_producto, 3, 0, '-')
            ELSE d.ID_producto END,
       d.cantidad, d.precio_unidad, d.numero_linea,
       d.cantidad * d.precio_unidad
FROM Jardineria.dbo.detalle_pedido AS d;

INSERT INTO dbo.stg_pago (ID_cliente, forma_pago, id_transaccion, fecha_pago, total)
SELECT ID_cliente, forma_pago, id_transaccion, fecha_pago, total
FROM Jardineria.dbo.pago;
GO

/* ---------- 4. VALIDAR LA CARGA ---------- */
-- 4.1 Conteo de registros: origen vs. Staging
SELECT 'oficina' AS tabla,
       (SELECT COUNT(*) FROM Jardineria.dbo.oficina) AS registros_origen,
       (SELECT COUNT(*) FROM dbo.stg_oficina) AS registros_staging
UNION ALL
SELECT 'empleado',
       (SELECT COUNT(*) FROM Jardineria.dbo.empleado),
       (SELECT COUNT(*) FROM dbo.stg_empleado)
UNION ALL
SELECT 'Categoria_producto',
       (SELECT COUNT(*) FROM Jardineria.dbo.Categoria_producto),
       (SELECT COUNT(*) FROM dbo.stg_categoria)
UNION ALL
SELECT 'cliente',
       (SELECT COUNT(*) FROM Jardineria.dbo.cliente),
       (SELECT COUNT(*) FROM dbo.stg_cliente)
UNION ALL
SELECT 'producto',
       (SELECT COUNT(*) FROM Jardineria.dbo.producto),
       (SELECT COUNT(*) FROM dbo.stg_producto)
UNION ALL
SELECT 'pedido',
       (SELECT COUNT(*) FROM Jardineria.dbo.pedido),
       (SELECT COUNT(*) FROM dbo.stg_pedido)
UNION ALL
SELECT 'detalle_pedido',
       (SELECT COUNT(*) FROM Jardineria.dbo.detalle_pedido),
       (SELECT COUNT(*) FROM dbo.stg_detalle_pedido)
UNION ALL
SELECT 'pago',
       (SELECT COUNT(*) FROM Jardineria.dbo.pago),
       (SELECT COUNT(*) FROM dbo.stg_pago);

-- 4.2 Referencias sin correspondencia (deben documentarse si son mayores que 0)
SELECT COUNT(*) AS pedidos_sin_cliente
FROM dbo.stg_pedido p
WHERE NOT EXISTS (SELECT 1 FROM dbo.stg_cliente c WHERE c.ID_cliente = p.ID_cliente);

SELECT COUNT(*) AS detalles_sin_pedido
FROM dbo.stg_detalle_pedido d
WHERE NOT EXISTS (SELECT 1 FROM dbo.stg_pedido p WHERE p.ID_pedido = d.ID_pedido);

SELECT COUNT(*) AS detalles_sin_producto
FROM dbo.stg_detalle_pedido d
WHERE NOT EXISTS (SELECT 1 FROM dbo.stg_producto p WHERE p.ID_producto = d.ID_producto);

SELECT COUNT(*) AS pagos_sin_cliente
FROM dbo.stg_pago g
WHERE NOT EXISTS (SELECT 1 FROM dbo.stg_cliente c WHERE c.ID_cliente = g.ID_cliente);

-- 4.3 Marcas de calidad
SELECT COUNT(*) AS clientes_duplicados FROM dbo.stg_cliente WHERE es_duplicado = 1;

SELECT observacion_calidad, COUNT(*) AS total
FROM dbo.stg_pedido
GROUP BY observacion_calidad;
GO

/* ---------- 5. COPIAS DE SEGURIDAD (BK) ---------- */
USE master;
GO
BACKUP DATABASE Jardineria
TO DISK = N'C:\Program Files\Microsoft SQL Server\MSSQL17.SQLEXPRESS\MSSQL\Backup\Jardineria.bak'
WITH INIT, NAME = N'Jardineria - copia completa';
GO
BACKUP DATABASE Staging
TO DISK = N'C:\Program Files\Microsoft SQL Server\MSSQL17.SQLEXPRESS\MSSQL\Backup\Staging.bak'
WITH INIT, NAME = N'Staging - copia completa';
GO
