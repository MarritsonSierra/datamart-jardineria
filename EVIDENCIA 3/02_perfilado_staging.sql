USE Staging;
GO

-- A. Conteo de filas en las tablas de Staging
SELECT 'stg_categoria' AS tabla, COUNT(*) AS total_filas FROM dbo.stg_categoria
UNION ALL
SELECT 'stg_cliente', COUNT(*) FROM dbo.stg_cliente
UNION ALL
SELECT 'stg_detalle_pedido', COUNT(*) FROM dbo.stg_detalle_pedido
UNION ALL
SELECT 'stg_empleado', COUNT(*) FROM dbo.stg_empleado
UNION ALL
SELECT 'stg_oficina', COUNT(*) FROM dbo.stg_oficina
UNION ALL
SELECT 'stg_pago', COUNT(*) FROM dbo.stg_pago
UNION ALL
SELECT 'stg_pedido', COUNT(*) FROM dbo.stg_pedido
UNION ALL
SELECT 'stg_producto', COUNT(*) FROM dbo.stg_producto;

-- B. Perfilar productos por ID de Categoria y detectar espacios en nombres
SELECT 
    p.Categoria AS id_categoria,
    COUNT(*) AS cantidad_productos,
    SUM(CASE WHEN p.nombre IS NULL OR LTRIM(RTRIM(p.nombre)) = '' THEN 1 ELSE 0 END) AS sin_nombre,
    SUM(CASE WHEN p.nombre <> LTRIM(RTRIM(p.nombre)) THEN 1 ELSE 0 END) AS nombres_con_espacios,
    SUM(CASE WHEN p.precio_venta IS NULL OR p.precio_venta <= 0 THEN 1 ELSE 0 END) AS precio_raro
FROM dbo.stg_producto p
GROUP BY p.Categoria
ORDER BY cantidad_productos DESC;

-- C. Perfilar estados de pedidos y fechas nulas
SELECT 
    estado,
    COUNT(*) AS total_pedidos,
    SUM(CASE WHEN fecha_pedido IS NULL THEN 1 ELSE 0 END) AS sin_fecha_pedido,
    SUM(CASE WHEN fecha_entrega IS NULL THEN 1 ELSE 0 END) AS sin_fecha_entrega
FROM dbo.stg_pedido
GROUP BY estado;

-- D. Perfilar cantidades o precios nulos, cero o negativos en stg_detalle_pedido
SELECT 
    COUNT(*) AS filas_raras_detalle
FROM dbo.stg_detalle_pedido
WHERE TRY_CONVERT(INT, cantidad) IS NULL OR TRY_CONVERT(INT, cantidad) <= 0
   OR TRY_CONVERT(DECIMAL(15,2), precio_unidad) IS NULL OR TRY_CONVERT(DECIMAL(15,2), precio_unidad) < 0;