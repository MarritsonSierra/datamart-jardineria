USE DataMart_Jardineria;
GO

-- A. Dimensión Tiempo (ajusta años si tus pedidos son de otro rango)
;WITH dias AS (
    SELECT CAST('2005-01-01' AS DATE) AS fecha
    UNION ALL
    SELECT DATEADD(DAY, 1, fecha)
    FROM dias
    WHERE fecha < '2015-12-31'
)
INSERT INTO dbo.dim_tiempo (fecha_completa, anio, trimestre, mes, nombre_mes, dia, dia_semana)
SELECT
    d.fecha,
    YEAR(d.fecha),
    DATEPART(QUARTER, d.fecha),
    MONTH(d.fecha),
    DATENAME(MONTH, d.fecha),
    DAY(d.fecha),
    DATENAME(WEEKDAY, d.fecha)
FROM dias d
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.dim_tiempo dt WHERE dt.fecha_completa = d.fecha
)
OPTION (MAXRECURSION 0);
GO

-- B. Dimensión Cliente + fila "No identificado" (-1)
IF NOT EXISTS (SELECT 1 FROM dbo.dim_cliente WHERE codigo_cliente = -1)
BEGIN
    INSERT INTO dbo.dim_cliente (codigo_cliente, nombre_cliente, ciudad, region, pais)
    VALUES (-1, 'No identificado', 'No aplica', 'No aplica', 'No aplica');
END

INSERT INTO dbo.dim_cliente (codigo_cliente, nombre_cliente, ciudad, region, pais)
SELECT
    c.codigo_cliente,
    LTRIM(RTRIM(CAST(c.nombre_cliente AS VARCHAR(100)))),
    LTRIM(RTRIM(CAST(c.ciudad AS VARCHAR(50)))),
    LTRIM(RTRIM(CAST(c.region AS VARCHAR(50)))),
    LTRIM(RTRIM(CAST(c.pais AS VARCHAR(50))))
FROM Staging.dbo.stg_cliente c
WHERE c.codigo_cliente IS NOT NULL
  AND NOT EXISTS (
      SELECT 1 FROM dbo.dim_cliente dc WHERE dc.codigo_cliente = c.codigo_cliente
  );
GO

-- C. Cuarentena / rechazos (filas con motivo_rechazo NO nulo)
INSERT INTO dbo.rechazo_ventas (
    codigo_pedido, codigo_producto, codigo_cliente,
    fecha_raw, cantidad_raw, precio_raw, motivo_rechazo
)
SELECT
    codigo_pedido, codigo_producto, codigo_cliente,
    fecha_raw, cantidad_raw, precio_raw, motivo_rechazo
FROM Staging.dbo.v_ventas_transformadas
WHERE motivo_rechazo IS NOT NULL;
GO

-- D. Tabla de Hechos (filas válidas con motivo_rechazo IS NULL)
INSERT INTO dbo.fact_ventas (
    sk_tiempo, sk_producto, sk_cliente,
    codigo_pedido, estado_pedido, cantidad, precio_unidad
)
SELECT
    dt.sk_tiempo,
    dp.sk_producto,
    ISNULL(dc.sk_cliente, (SELECT sk_cliente FROM dbo.dim_cliente WHERE codigo_cliente = -1)),
    v.codigo_pedido,
    v.estado_pedido,
    v.cantidad_limpia,
    v.precio_limpio
FROM Staging.dbo.v_ventas_transformadas v
INNER JOIN dbo.dim_tiempo dt
    ON dt.fecha_completa = v.fecha_venta
INNER JOIN dbo.dim_producto dp
    ON dp.codigo_producto = v.codigo_producto
LEFT JOIN dbo.dim_cliente dc
    ON dc.codigo_cliente = v.codigo_cliente
WHERE v.motivo_rechazo IS NULL;
GO