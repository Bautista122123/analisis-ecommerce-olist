-- =====================================================================
-- Pregunta 5: ¿Qué vendedores generan más quejas?
-- Técnicas: JOIN entre vistas, HAVING, DENSE_RANK, CTE.
-- Criterio: vendedores con al menos 30 pedidos, para que el promedio
-- signifique algo. Un pedido con varios vendedores cuenta para cada uno.
-- =====================================================================
SET search_path TO olist;

WITH pedidos_vendedor AS (
    SELECT DISTINCT i.seller_id, i.seller_state, o.order_id,
           o.review_score, o.is_late, o.order_status
    FROM vw_order_items i
    JOIN vw_orders o ON o.order_id = i.order_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
), metricas AS (
    SELECT seller_id,
           seller_state,
           COUNT(*)                                          AS pedidos,
           ROUND(AVG(review_score), 2)                       AS puntaje_promedio,
           ROUND(100.0 * AVG((review_score <= 2)::INT), 1)   AS reseñas_negativas_pct,
           ROUND(100.0 * AVG(is_late::INT)
                 FILTER (WHERE order_status = 'delivered'), 1) AS atrasados_pct
    FROM pedidos_vendedor
    GROUP BY seller_id, seller_state
    HAVING COUNT(*) >= 30
)
SELECT DENSE_RANK() OVER (ORDER BY reseñas_negativas_pct DESC) AS ranking_quejas,
       seller_id,
       seller_state,
       pedidos,
       puntaje_promedio,
       reseñas_negativas_pct,
       atrasados_pct
FROM metricas
ORDER BY reseñas_negativas_pct DESC
LIMIT 15;

-- 5.b ¿Las quejas están concentradas? Se toma el 10 % de vendedores
--     (con 30+ pedidos) con mayor % de reseñas negativas y se compara
--     su parte de los pedidos con su parte de las reseñas negativas.
WITH por_vendedor AS (
    SELECT i.seller_id,
           COUNT(DISTINCT o.order_id)                                    AS pedidos,
           COUNT(DISTINCT o.order_id) FILTER (WHERE o.review_score <= 2) AS negativas
    FROM vw_order_items i
    JOIN vw_orders o ON o.order_id = i.order_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
    GROUP BY i.seller_id
    HAVING COUNT(DISTINCT o.order_id) >= 30
), deciles AS (
    SELECT *, NTILE(10) OVER (ORDER BY 1.0 * negativas / pedidos DESC) AS decil
    FROM por_vendedor
)
SELECT ROUND(100.0 * SUM(pedidos)   FILTER (WHERE decil = 1) / SUM(pedidos), 1)   AS pedidos_del_peor_10pct,
       ROUND(100.0 * SUM(negativas) FILTER (WHERE decil = 1) / SUM(negativas), 1) AS negativas_del_peor_10pct
FROM deciles;
