USE Staging;
GO

CREATE OR ALTER VIEW dbo.v_ventas_transformadas AS
SELECT
    dp.ID_pedido AS codigo_pedido,
    LTRIM(RTRIM(CAST(dp.ID_producto AS VARCHAR(20)))) AS codigo_producto,
    ISNULL(pe.ID_cliente, -1) AS codigo_cliente,
    LTRIM(RTRIM(CAST(pe.estado AS VARCHAR(25)))) AS estado_pedido,

    TRY_CONVERT(DATE, pe.fecha_pedido) AS fecha_venta,
    CAST(pe.fecha_pedido AS VARCHAR(50)) AS fecha_raw,

    TRY_CONVERT(INT, dp.cantidad) AS cantidad_limpia,
    CAST(dp.cantidad AS VARCHAR(50)) AS cantidad_raw,

    TRY_CONVERT(DECIMAL(15,2), dp.precio_unidad) AS precio_limpio,
    CAST(dp.precio_unidad AS VARCHAR(50)) AS precio_raw,

    CASE
        WHEN pe.fecha_pedido IS NULL OR TRY_CONVERT(DATE, pe.fecha_pedido) IS NULL
            THEN 'Fecha de pedido nula o inválida'
        WHEN dp.ID_producto IS NULL OR LTRIM(RTRIM(CAST(dp.ID_producto AS VARCHAR(20)))) = ''
            THEN 'Código de producto faltante'
        WHEN TRY_CONVERT(INT, dp.cantidad) IS NULL OR TRY_CONVERT(INT, dp.cantidad) <= 0
            THEN 'Cantidad nula, cero o negativa'
        WHEN TRY_CONVERT(DECIMAL(15,2), dp.precio_unidad) IS NULL OR TRY_CONVERT(DECIMAL(15,2), dp.precio_unidad) < 0
            THEN 'Precio unitario nulo o negativo'
        WHEN LTRIM(RTRIM(CAST(pe.estado AS VARCHAR(25)))) = 'Rechazado'
            THEN 'Pedido en estado Rechazado'
        ELSE NULL
    END AS motivo_rechazo
FROM dbo.stg_detalle_pedido dp
LEFT JOIN dbo.stg_pedido pe
    ON dp.ID_pedido = pe.ID_pedido;
GO