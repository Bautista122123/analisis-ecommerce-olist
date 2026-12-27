-- =====================================================================
-- 03_views.sql
-- Vistas de negocio reutilizables. Las consultas de analysis/ y el
-- dashboard de Power BI leen de acá, así la lógica vive en un solo lugar.
-- =====================================================================
SET search_path TO olist;

-- Una fila por pedido, con todo lo necesario para analizar.
CREATE OR REPLACE VIEW vw_orders AS
WITH items AS (
    SELECT order_id,
           COUNT(*)            AS n_items,
           SUM(price)          AS product_revenue,
           SUM(freight_value)  AS freight_revenue
    FROM order_items
    GROUP BY order_id
), reviews AS (
    -- si un pedido tiene más de una reseña, usamos la más reciente
    SELECT DISTINCT ON (order_id) order_id, review_score
    FROM order_reviews
    ORDER BY order_id, review_answer_timestamp DESC NULLS LAST
)
SELECT
    o.order_id,
    c.customer_unique_id,
    c.customer_state,
    o.order_status,
    o.order_purchase_timestamp,
    DATE_TRUNC('month', o.order_purchase_timestamp)::DATE AS purchase_month,
    i.n_items,
    i.product_revenue,
    i.freight_revenue,
    i.product_revenue + i.freight_revenue                  AS total_revenue,
    o.order_delivered_customer_date,
    o.order_estimated_delivery_date,
    -- días que tardó en llegar
    EXTRACT(EPOCH FROM (o.order_delivered_customer_date - o.order_purchase_timestamp)) / 86400.0
                                                           AS delivery_days,
    -- días de atraso respecto de lo prometido (negativo = llegó antes)
    (o.order_delivered_customer_date::DATE - o.order_estimated_delivery_date::DATE)
                                                           AS days_late,
    (o.order_delivered_customer_date::DATE > o.order_estimated_delivery_date::DATE)
                                                           AS is_late,
    r.review_score
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
JOIN items     i ON i.order_id    = o.order_id      -- descarta pedidos sin ítems
LEFT JOIN reviews r ON r.order_id = o.order_id;

-- Una fila por ítem vendido, con categoría y vendedor.
CREATE OR REPLACE VIEW vw_order_items AS
SELECT
    oi.order_id,
    oi.order_item_id,
    oi.seller_id,
    s.seller_state,
    oi.product_id,
    COALESCE(t.product_category_name_english,
             p.product_category_name, 'unknown')  AS category,
    oi.price,
    oi.freight_value,
    o.order_status,
    o.order_purchase_timestamp,
    DATE_TRUNC('month', o.order_purchase_timestamp)::DATE AS purchase_month
FROM order_items oi
JOIN orders   o ON o.order_id   = oi.order_id
JOIN products p ON p.product_id = oi.product_id
JOIN sellers  s ON s.seller_id  = oi.seller_id
LEFT JOIN category_translation t ON t.product_category_name = p.product_category_name;
