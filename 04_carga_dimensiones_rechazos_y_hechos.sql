USE DataMart_Jardineria;
GO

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