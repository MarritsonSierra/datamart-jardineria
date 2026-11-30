IF DB_ID('DataMart_Jardineria') IS NULL
    CREATE DATABASE DataMart_Jardineria;
GO

USE DataMart_Jardineria;
GO

-- 1. Tabla de cuarentena / rechazos (lo que no cumple reglas no se borra, se audita)
IF OBJECT_ID('dbo.rechazo_ventas', 'U') IS NULL
CREATE TABLE dbo.rechazo_ventas (
    id_rechazo        INT IDENTITY(1,1) PRIMARY KEY,
    codigo_pedido     INT NULL,
    codigo_producto   VARCHAR(20) NULL,
    codigo_cliente    INT NULL,
    fecha_raw         VARCHAR(50) NULL,
    cantidad_raw      VARCHAR(50) NULL,
    precio_raw        VARCHAR(50) NULL,
    motivo_rechazo    VARCHAR(255) NOT NULL,
    fecha_registro    DATETIME NOT NULL DEFAULT GETDATE()
);
GO

-- 2. Dimensión Tiempo (una fila por día)
IF OBJECT_ID('dbo.dim_tiempo', 'U') IS NULL
CREATE TABLE dbo.dim_tiempo (
    sk_tiempo         INT IDENTITY(1,1) PRIMARY KEY,
    fecha_completa    DATE NOT NULL UNIQUE,
    anio              INT NOT NULL,
    trimestre         INT NOT NULL,
    mes               INT NOT NULL,
    nombre_mes        VARCHAR(20) NOT NULL,
    dia               INT NOT NULL,
    dia_semana        VARCHAR(20) NOT NULL
);
GO

-- 3. Dimensión Producto (incluye categoría)
IF OBJECT_ID('dbo.dim_producto', 'U') IS NULL
CREATE TABLE dbo.dim_producto (
    sk_producto       INT IDENTITY(1,1) PRIMARY KEY,
    codigo_producto   VARCHAR(20) NOT NULL UNIQUE,
    nombre_producto   VARCHAR(100) NOT NULL,
    categoria         VARCHAR(50) NOT NULL,
    gama_texto        VARCHAR(255) NULL,
    proveedor         VARCHAR(50) NULL,
    precio_venta_ref  DECIMAL(15,2) NULL
);
GO

-- 4. Dimensión Cliente (incluye registro "No identificado" para casos sin cliente)
IF OBJECT_ID('dbo.dim_cliente', 'U') IS NULL
CREATE TABLE dbo.dim_cliente (
    sk_cliente        INT IDENTITY(1,1) PRIMARY KEY,
    codigo_cliente    INT NOT NULL UNIQUE,
    nombre_cliente    VARCHAR(100) NOT NULL,
    ciudad            VARCHAR(50) NULL,
    region            VARCHAR(50) NULL,
    pais              VARCHAR(50) NULL
);
GO

-- 5. Tabla de Hechos de Ventas
IF OBJECT_ID('dbo.fact_ventas', 'U') IS NULL
CREATE TABLE dbo.fact_ventas (
    sk_venta          INT IDENTITY(1,1) PRIMARY KEY,
    sk_tiempo         INT NOT NULL REFERENCES dbo.dim_tiempo(sk_tiempo),
    sk_producto       INT NOT NULL REFERENCES dbo.dim_producto(sk_producto),
    sk_cliente        INT NOT NULL REFERENCES dbo.dim_cliente(sk_cliente),
    codigo_pedido     INT NOT NULL,
    estado_pedido     VARCHAR(25) NOT NULL,
    cantidad          INT NOT NULL,
    precio_unidad     DECIMAL(15,2) NOT NULL,
    valor_venta       AS (CAST(cantidad AS DECIMAL(15,2)) * precio_unidad) PERSISTED
);
GO