-- =====================================================================
-- Pregunta 1: ¿Cómo vienen las ventas mes a mes y qué categorías crecen?
-- Técnicas: GROUP BY, CTE, funciones de ventana (LAG, SUM OVER), FILTER
-- Criterio: se excluyen pedidos cancelados o no disponibles, y los meses
-- con muy pocos pedidos al principio y al final del período.
-- =====================================================================
SET search_path TO olist;

-- 1.a Evolución mensual: pedidos, facturación, ticket promedio y
--     crecimiento contra el mes anterior.
WITH mensual AS (
    SELECT purchase_month,
           COUNT(*)                AS pedidos,
           SUM(total_revenue)      AS facturacion,
           AVG(total_revenue)      AS ticket_promedio
    FROM vw_orders
    WHERE order_status NOT IN ('canceled', 'unavailable')
      -- 2016 tiene meses casi vacíos y después de 2018-08 los datos se cortan
      AND purchase_month BETWEEN '2017-01-01' AND '2018-08-01'
    GROUP BY purchase_month
)
SELECT purchase_month,
       pedidos,
       ROUND(facturacion, 0)                                     AS facturacion,
       ROUND(ticket_promedio, 2)                                 AS ticket_promedio,
       ROUND(100.0 * (facturacion / LAG(facturacion) OVER w - 1), 1)
                                                                 AS crec_vs_mes_ant_pct,
       ROUND(SUM(facturacion) OVER (ORDER BY purchase_month), 0) AS facturacion_acumulada
FROM mensual
WINDOW w AS (ORDER BY purchase_month)
ORDER BY purchase_month;

-- 1.b Top 10 categorías por facturación y su crecimiento interanual.
--     Se comparan enero-agosto de 2017 contra enero-agosto de 2018,
--     porque los datos de 2018 terminan en agosto.
WITH por_categoria AS (
    SELECT category,
           SUM(price) FILTER (WHERE purchase_month BETWEEN '2017-01-01' AND '2017-08-01') AS ventas_2017,
           SUM(price) FILTER (WHERE purchase_month BETWEEN '2018-01-01' AND '2018-08-01') AS ventas_2018
    FROM vw_order_items
    WHERE order_status NOT IN ('canceled', 'unavailable')
    GROUP BY category
)
SELECT category,
       ROUND(ventas_2017, 0) AS ventas_ene_ago_2017,
       ROUND(ventas_2018, 0) AS ventas_ene_ago_2018,
       ROUND(100.0 * (ventas_2018 / NULLIF(ventas_2017, 0) - 1), 1) AS crecimiento_pct,
       RANK() OVER (ORDER BY ventas_2018 DESC NULLS LAST)           AS ranking_2018
FROM por_categoria
ORDER BY ventas_2018 DESC NULLS LAST
LIMIT 10;

-- 1.c Participación de cada estado en la facturación (concentración).
SELECT customer_state,
       COUNT(*)                                                     AS pedidos,
       ROUND(SUM(total_revenue), 0)                                 AS facturacion,
       ROUND(100.0 * SUM(total_revenue) / SUM(SUM(total_revenue)) OVER (), 1) AS participacion_pct,
       ROUND(100.0 * SUM(SUM(total_revenue)) OVER (ORDER BY SUM(total_revenue) DESC)
             / SUM(SUM(total_revenue)) OVER (), 1)                  AS participacion_acum_pct
FROM vw_orders
WHERE order_status NOT IN ('canceled', 'unavailable')
GROUP BY customer_state
ORDER BY facturacion DESC;
