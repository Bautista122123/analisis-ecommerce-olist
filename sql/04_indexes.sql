-- =====================================================================
-- 04_indexes.sql
-- Índices sobre las columnas que más se usan en JOINs y filtros.
-- Medición: correr el bloque "PRUEBA" antes y después de crear los
-- índices y comparar el "Execution Time" (ver README, sección Índices).
-- =====================================================================
SET search_path TO olist;

-- ---------- PRUEBA (copiar y correr antes y después) ----------
-- Son búsquedas puntuales, como las que hace un dashboard al hacer clic
-- en un vendedor o en un cliente.
-- EXPLAIN ANALYZE
-- SELECT * FROM order_items WHERE seller_id = '1ca7077d890b907f89be8c954a02686a';
--
-- EXPLAIN ANALYZE
-- SELECT o.* FROM orders o JOIN customers c USING (customer_id)
-- WHERE c.customer_unique_id = '8d50f5eadf50201ccdcedfb9e2ac8455';
--
-- Nota: una consulta que lee 3 meses enteros casi no mejora (de 52 ms a
-- 50 ms), porque recorre buena parte de la tabla igual. Los índices
-- sirven cuando se filtra una porción chica de los datos.

-- Claves foráneas (PostgreSQL no las indexa solo)
CREATE INDEX IF NOT EXISTS idx_orders_customer     ON orders (customer_id);
CREATE INDEX IF NOT EXISTS idx_items_product       ON order_items (product_id);
CREATE INDEX IF NOT EXISTS idx_items_seller        ON order_items (seller_id);
CREATE INDEX IF NOT EXISTS idx_reviews_order       ON order_reviews (order_id);

-- Filtros frecuentes
CREATE INDEX IF NOT EXISTS idx_orders_purchase_ts  ON orders (order_purchase_timestamp);
CREATE INDEX IF NOT EXISTS idx_orders_status       ON orders (order_status);
CREATE INDEX IF NOT EXISTS idx_customers_unique    ON customers (customer_unique_id);

ANALYZE;
