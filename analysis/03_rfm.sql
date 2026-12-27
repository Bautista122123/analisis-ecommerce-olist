-- =====================================================================
-- Pregunta 3: ¿Quiénes son los mejores clientes?
-- Segmentación RFM: Recencia (cuándo compró por última vez),
-- Frecuencia (cuántas veces) y Monto (cuánto gastó).
-- Técnicas: NTILE, CASE, CTE, vista materializable para Power BI.
-- Criterio: la "fecha de hoy" es el día siguiente a la última compra
-- del dataset, no la fecha real.
-- Nota: como casi todos compran una sola vez, la frecuencia se puntúa
-- con reglas fijas en lugar de quintiles.
-- =====================================================================
SET search_path TO olist;

CREATE OR REPLACE VIEW vw_customer_rfm AS
WITH referencia AS (
    SELECT MAX(order_purchase_timestamp)::DATE + 1 AS hoy FROM vw_orders
), base AS (
    SELECT o.customer_unique_id,
           (r.hoy - MAX(o.order_purchase_timestamp)::DATE) AS recencia_dias,
           COUNT(*)                                        AS frecuencia,
           SUM(o.total_revenue)                            AS monto
    FROM vw_orders o CROSS JOIN referencia r
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
    GROUP BY o.customer_unique_id, r.hoy
), puntajes AS (
    SELECT *,
           6 - NTILE(5) OVER (ORDER BY recencia_dias) AS r_score,  -- 5 = compró hace poco
           CASE WHEN frecuencia >= 3 THEN 5
                WHEN frecuencia  = 2 THEN 4
                ELSE 1 END                            AS f_score,
           NTILE(5) OVER (ORDER BY monto)             AS m_score   -- 5 = gastó más
    FROM base
)
SELECT *,
       CASE
           WHEN f_score >= 4 AND r_score >= 4                 THEN 'Campeones'
           WHEN f_score >= 4                                  THEN 'Leales en riesgo'
           WHEN r_score >= 4 AND m_score >= 4                 THEN 'Nuevos de alto valor'
           WHEN r_score >= 4                                  THEN 'Nuevos'
           WHEN r_score <= 2 AND m_score >= 4                 THEN 'Alto valor perdido'
           WHEN r_score <= 2                                  THEN 'Perdidos'
           ELSE 'En observación'
       END AS segmento
FROM puntajes;

-- 3.a Tamaño y valor de cada segmento
SELECT segmento,
       COUNT(*)                                                        AS clientes,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)              AS clientes_pct,
       ROUND(SUM(monto), 0)                                            AS facturacion,
       ROUND(100.0 * SUM(monto) / SUM(SUM(monto)) OVER (), 1)          AS facturacion_pct,
       ROUND(AVG(monto), 2)                                            AS gasto_promedio,
       ROUND(AVG(recencia_dias), 0)                                    AS recencia_prom_dias
FROM vw_customer_rfm
GROUP BY segmento
ORDER BY facturacion DESC;

-- 3.b Regla de Pareto: ¿qué % de la facturación genera el 20 % de
--     clientes que más gasta?
WITH ranking AS (
    SELECT monto,
           NTILE(5) OVER (ORDER BY monto DESC) AS quintil
    FROM vw_customer_rfm
)
SELECT ROUND(100.0 * SUM(monto) FILTER (WHERE quintil = 1) / SUM(monto), 1)
       AS facturacion_top20_clientes_pct
FROM ranking;
