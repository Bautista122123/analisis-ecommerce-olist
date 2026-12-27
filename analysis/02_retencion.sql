-- =====================================================================
-- Pregunta 2: ¿Cuántos clientes vuelven a comprar?
-- Técnicas: CTE encadenadas, MIN() OVER, AGE/fechas, matriz de cohortes
-- con COUNT(DISTINCT) FILTER.
-- Criterio: el cliente real es customer_unique_id (customer_id cambia
-- en cada pedido).
-- =====================================================================
SET search_path TO olist;

-- 2.a Tasa de recompra general
WITH compras AS (
    SELECT customer_unique_id, COUNT(*) AS n_pedidos
    FROM vw_orders
    WHERE order_status NOT IN ('canceled', 'unavailable')
    GROUP BY customer_unique_id
)
SELECT COUNT(*)                                           AS clientes,
       COUNT(*) FILTER (WHERE n_pedidos > 1)              AS clientes_que_volvieron,
       ROUND(100.0 * COUNT(*) FILTER (WHERE n_pedidos > 1) / COUNT(*), 2) AS tasa_recompra_pct,
       ROUND(AVG(n_pedidos), 3)                           AS pedidos_por_cliente
FROM compras;

-- 2.b Cohortes: de los clientes que compraron por primera vez en cada
--     mes, ¿qué % volvió a comprar 1, 2, 3 y 6 meses después?
WITH pedidos AS (
    SELECT customer_unique_id, purchase_month
    FROM vw_orders
    WHERE order_status NOT IN ('canceled', 'unavailable')
), con_cohorte AS (
    SELECT customer_unique_id,
           purchase_month,
           MIN(purchase_month) OVER (PARTITION BY customer_unique_id) AS cohorte
    FROM pedidos
), con_offset AS (
    SELECT customer_unique_id,
           cohorte,
           (EXTRACT(YEAR  FROM AGE(purchase_month, cohorte)) * 12 +
            EXTRACT(MONTH FROM AGE(purchase_month, cohorte)))::INT AS mes_n
    FROM con_cohorte
)
SELECT cohorte,
       COUNT(DISTINCT customer_unique_id) FILTER (WHERE mes_n = 0) AS clientes_nuevos,
       ROUND(100.0 * COUNT(DISTINCT customer_unique_id) FILTER (WHERE mes_n = 1)
             / COUNT(DISTINCT customer_unique_id) FILTER (WHERE mes_n = 0), 2) AS mes_1_pct,
       ROUND(100.0 * COUNT(DISTINCT customer_unique_id) FILTER (WHERE mes_n = 2)
             / COUNT(DISTINCT customer_unique_id) FILTER (WHERE mes_n = 0), 2) AS mes_2_pct,
       ROUND(100.0 * COUNT(DISTINCT customer_unique_id) FILTER (WHERE mes_n = 3)
             / COUNT(DISTINCT customer_unique_id) FILTER (WHERE mes_n = 0), 2) AS mes_3_pct,
       ROUND(100.0 * COUNT(DISTINCT customer_unique_id) FILTER (WHERE mes_n = 6)
             / COUNT(DISTINCT customer_unique_id) FILTER (WHERE mes_n = 0), 2) AS mes_6_pct
FROM con_offset
GROUP BY cohorte
HAVING COUNT(DISTINCT customer_unique_id) FILTER (WHERE mes_n = 0) >= 100
ORDER BY cohorte;

-- 2.c ¿Cuánto tarda en volver el que vuelve? (días entre 1.ª y 2.ª compra)
WITH ordenados AS (
    SELECT customer_unique_id,
           order_purchase_timestamp,
           ROW_NUMBER() OVER (PARTITION BY customer_unique_id
                              ORDER BY order_purchase_timestamp) AS n
    FROM vw_orders
    WHERE order_status NOT IN ('canceled', 'unavailable')
), primera_segunda AS (
    SELECT customer_unique_id,
           MAX(order_purchase_timestamp) FILTER (WHERE n = 2)
         - MAX(order_purchase_timestamp) FILTER (WHERE n = 1) AS gap
    FROM ordenados
    WHERE n <= 2
    GROUP BY customer_unique_id
    HAVING COUNT(*) = 2
)
SELECT COUNT(*)                                                       AS clientes,
       ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP
             (ORDER BY EXTRACT(EPOCH FROM gap) / 86400)::NUMERIC, 0)  AS mediana_dias,
       ROUND(100.0 * COUNT(*) FILTER (WHERE gap < INTERVAL '1 day') / COUNT(*), 1)
                                                                      AS mismo_dia_pct
FROM primera_segunda;
