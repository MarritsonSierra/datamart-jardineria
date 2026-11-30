USE DataMart_Jardineria;
GO

-- 1. Producto más vendido
SELECT TOP 5
    dp.codigo_producto,
    dp.nombre_producto,
    dp.categoria,
    SUM(fv.cantidad) AS total_unidades_vendidas,
    SUM(fv.valor_venta) AS total_ingresos
FROM dbo.fact_ventas fv
INNER JOIN dbo.dim_producto dp ON fv.sk_producto = dp.sk_producto
GROUP BY dp.codigo_producto, dp.nombre_producto, dp.categoria
ORDER BY total_unidades_vendidas DESC;

-- 2. Categoría con más productos
SELECT TOP 5
    categoria,
    COUNT(*) AS cantidad_productos
FROM dbo.dim_producto
GROUP BY categoria
ORDER BY cantidad_productos DESC;

-- 3. Año con más ventas
SELECT TOP 5
    dt.anio,
    SUM(fv.valor_venta) AS total_ventas,
    SUM(fv.cantidad) AS total_unidades
FROM dbo.fact_ventas fv
INNER JOIN dbo.dim_tiempo dt ON fv.sk_tiempo = dt.sk_tiempo
GROUP BY dt.anio
ORDER BY total_ventas DESC;