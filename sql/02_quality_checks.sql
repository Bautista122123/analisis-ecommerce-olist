-- =====================================================================
-- 02_quality_checks.sql
-- Controles de calidad antes de analizar. Cada consulta debería
-- devolver 0 o un número que se explica en el README.
-- =====================================================================
SET search_path TO olist;

-- 1. Pedidos sin ítems (no generan ingreso)
SELECT COUNT(*) AS pedidos_sin_items
FROM orders o
WHERE NOT EXISTS (SELECT 1 FROM order_items i WHERE i.order_id = o.order_id);

-- 2. Pedidos "delivered" sin fecha de entrega
SELECT COUNT(*) AS entregados_sin_fecha
FROM orders
WHERE order_status = 'delivered' AND order_delivered_customer_date IS NULL;

-- 3. Fechas incoherentes: entregado antes de comprar
SELECT COUNT(*) AS fechas_incoherentes
FROM orders
WHERE order_delivered_customer_date < order_purchase_timestamp;

-- 4. Diferencia entre lo pagado y lo facturado (ítems + envío)
WITH facturado AS (
    SELECT order_id, SUM(price + freight_value) AS total_items
    FROM order_items GROUP BY order_id
), pagado AS (
    SELECT order_id, SUM(payment_value) AS total_pagado
    FROM order_payments GROUP BY order_id
)
SELECT COUNT(*) AS pedidos_con_diferencia_mayor_1
FROM facturado f JOIN pagado p USING (order_id)
WHERE ABS(f.total_items - p.total_pagado) > 1;

-- 5. Categorías de producto sin traducción al inglés
SELECT DISTINCT p.product_category_name
FROM products p
LEFT JOIN category_translation t USING (product_category_name)
WHERE p.product_category_name IS NOT NULL
  AND t.product_category_name IS NULL;

-- 6. Rango temporal de los datos (para no comparar meses incompletos)
SELECT MIN(order_purchase_timestamp) AS primera_compra,
       MAX(order_purchase_timestamp) AS ultima_compra
FROM orders;
