-- =====================================================================
-- Pregunta 4: ¿Los envíos que llegan tarde bajan las reseñas?
--             ¿En qué regiones pasa más?
-- Técnicas: CASE para agrupar en rangos, AVG condicional, comparación
-- con el promedio general mediante subconsulta.
-- Criterio: solo pedidos entregados y con reseña.
-- =====================================================================
SET search_path TO olist;

-- 4.a Puntaje promedio: a tiempo vs. tarde
SELECT CASE WHEN is_late THEN 'Llegó tarde' ELSE 'A tiempo' END AS entrega,
       COUNT(*)                                                 AS pedidos,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)       AS pedidos_pct,
       ROUND(AVG(review_score), 2)                              AS puntaje_promedio,
       ROUND(100.0 * AVG((review_score <= 2)::INT), 1)          AS reseñas_negativas_pct
FROM vw_orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NOT NULL
  AND review_score IS NOT NULL
GROUP BY is_late;

-- 4.b ¿Cuánto importa cuánto se atrasa? Puntaje según días de atraso
SELECT CASE
           WHEN days_late <= -10 THEN '1. 10+ días antes'
           WHEN days_late <= 0   THEN '2. 0-9 días antes'
           WHEN days_late <= 3   THEN '3. 1-3 días tarde'
           WHEN days_late <= 7   THEN '4. 4-7 días tarde'
           WHEN days_late <= 14  THEN '5. 8-14 días tarde'
           ELSE                       '6. 15+ días tarde'
       END                                             AS atraso,
       COUNT(*)                                        AS pedidos,
       ROUND(AVG(review_score), 2)                     AS puntaje_promedio,
       ROUND(100.0 * AVG((review_score <= 2)::INT), 1) AS reseñas_negativas_pct
FROM vw_orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NOT NULL
  AND review_score IS NOT NULL
GROUP BY 1
ORDER BY 1;

-- 4.c Estados con más atrasos, comparados con el promedio nacional
SELECT customer_state,
       COUNT(*)                                          AS pedidos_entregados,
       ROUND(100.0 * AVG(is_late::INT), 1)               AS atrasados_pct,
       ROUND(100.0 * AVG(is_late::INT)
             - (SELECT 100.0 * AVG(is_late::INT)
                FROM vw_orders
                WHERE order_status = 'delivered'
                  AND order_delivered_customer_date IS NOT NULL), 1)
                                                         AS dif_vs_promedio_pp,
       ROUND(AVG(delivery_days)::NUMERIC, 1)             AS dias_entrega_prom,
       ROUND(AVG(review_score), 2)                       AS puntaje_promedio
FROM vw_orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NOT NULL
GROUP BY customer_state
HAVING COUNT(*) >= 300
ORDER BY atrasados_pct DESC;
