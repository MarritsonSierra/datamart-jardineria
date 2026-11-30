USE DataMart_Jardineria;
GO

SELECT 
    'detalle_pedido' AS tabla,
    (SELECT COUNT(*) FROM jardineria.dbo.detalle_pedido) AS filas_origen,
    (SELECT COUNT(*) FROM Staging.dbo.stg_detalle_pedido) AS filas_staging,
    (SELECT SUM(cantidad) FROM jardineria.dbo.detalle_pedido) AS suma_cantidad_origen,
    (SELECT SUM(cantidad) FROM Staging.dbo.stg_detalle_pedido) AS suma_cantidad_staging,
    CASE 
        WHEN (SELECT COUNT(*) FROM jardineria.dbo.detalle_pedido) = (SELECT COUNT(*) FROM Staging.dbo.stg_detalle_pedido)
         AND (SELECT SUM(cantidad) FROM jardineria.dbo.detalle_pedido) = (SELECT SUM(cantidad) FROM Staging.dbo.stg_detalle_pedido)
        THEN 'APROBADA - Cuadratura Origen vs Staging exacta'
        ELSE 'REVISAR - Diferencia entre Origen y Staging'
    END AS estado_prueba_staging;

SELECT 
    (SELECT COUNT(*) FROM Staging.dbo.stg_detalle_pedido) AS total_staging,
    (SELECT COUNT(*) FROM dbo.fact_ventas) AS total_fact_ventas,
    (SELECT COUNT(*) FROM dbo.rechazo_ventas) AS total_cuarentena,
    (SELECT COUNT(*) FROM dbo.fact_ventas) + (SELECT COUNT(*) FROM dbo.rechazo_ventas) AS suma_destino,
    CASE 
        WHEN (SELECT COUNT(*) FROM Staging.dbo.stg_detalle_pedido) = 
             ((SELECT COUNT(*) FROM dbo.fact_ventas) + (SELECT COUNT(*) FROM dbo.rechazo_ventas))
        THEN 'APROBADA - Sin pérdida de registros (231 válidos + 54 cuarentena)'
        ELSE 'REVISAR - Diferencia de conteo'
    END AS estado_prueba_completitud;


SELECT 
    SUM(CASE WHEN dt.sk_tiempo IS NULL THEN 1 ELSE 0 END) AS huerfanos_tiempo,
    SUM(CASE WHEN dp.sk_producto IS NULL THEN 1 ELSE 0 END) AS huerfanos_producto,
    SUM(CASE WHEN dc.sk_cliente IS NULL THEN 1 ELSE 0 END) AS huerfanos_cliente,
    CASE 
        WHEN SUM(CASE WHEN dt.sk_tiempo IS NULL OR dp.sk_producto IS NULL OR dc.sk_cliente IS NULL THEN 1 ELSE 0 END) = 0
        THEN 'APROBADA - Integridad referencial al 100%'
        ELSE 'FALLIDA - Existen llaves huérfanas'
    END AS estado_integridad_referencial
FROM dbo.fact_ventas fv
LEFT JOIN dbo.dim_tiempo dt ON fv.sk_tiempo = dt.sk_tiempo
LEFT JOIN dbo.dim_producto dp ON fv.sk_producto = dp.sk_producto
LEFT JOIN dbo.dim_cliente dc ON fv.sk_cliente = dc.sk_cliente;


SELECT 
    SUM(CASE WHEN cantidad <= 0 OR cantidad IS NULL THEN 1 ELSE 0 END) AS cantidades_invalidas,
    SUM(CASE WHEN precio_unidad < 0 OR precio_unidad IS NULL THEN 1 ELSE 0 END) AS precios_invalidos,
    SUM(CASE WHEN valor_venta <> (cantidad * precio_unidad) THEN 1 ELSE 0 END) AS errores_calculo_venta,
    SUM(CASE WHEN estado_pedido = 'Rechazado' THEN 1 ELSE 0 END) AS pedidos_rechazados_filtrados,
    CASE 
        WHEN SUM(CASE WHEN cantidad <= 0 OR cantidad IS NULL OR precio_unidad < 0 OR precio_unidad IS NULL 
                      OR valor_venta <> (cantidad * precio_unidad) OR estado_pedido = 'Rechazado' THEN 1 ELSE 0 END) = 0
        THEN 'APROBADA - Reglas de negocio cumplidas'
        ELSE 'FALLIDA - Datos inválidos en fact_ventas'
    END AS estado_reglas_negocio
FROM dbo.fact_ventas;


SELECT 
    (SELECT COUNT(*) - COUNT(DISTINCT codigo_producto) FROM dbo.dim_producto) AS productos_duplicados,
    (SELECT COUNT(*) - COUNT(DISTINCT codigo_cliente) FROM dbo.dim_cliente) AS clientes_duplicados,
    (SELECT COUNT(*) - COUNT(DISTINCT fecha_completa) FROM dbo.dim_tiempo) AS fechas_duplicadas,
    CASE 
        WHEN (SELECT COUNT(*) - COUNT(DISTINCT codigo_producto) FROM dbo.dim_producto) = 0
         AND (SELECT COUNT(*) - COUNT(DISTINCT codigo_cliente) FROM dbo.dim_cliente) = 0
         AND (SELECT COUNT(*) - COUNT(DISTINCT fecha_completa) FROM dbo.dim_tiempo) = 0
        THEN 'APROBADA - Sin duplicados en dimensiones'
        ELSE 'FALLIDA - Existen duplicados'
    END AS estado_unicidad;


SELECT 
    motivo_rechazo,
    COUNT(*) AS registros_aislados
FROM dbo.rechazo_ventas
GROUP BY motivo_rechazo;
