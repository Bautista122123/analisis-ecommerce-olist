-- =====================================================================
-- load.sql
-- Carga los CSV originales de Olist en las tablas.
-- Correr desde la raíz del repo, con los CSV dentro de data/:
--     psql -d olist -f scripts/load.sql
-- Usa \copy (comando de psql): lee el archivo desde tu computadora.
-- =====================================================================

SET search_path TO olist;
\set ON_ERROR_STOP on

\echo 'Cargando dimensiones...'
\copy customers            FROM 'data/olist_customers_dataset.csv'            WITH (FORMAT csv, HEADER true)
\copy sellers              FROM 'data/olist_sellers_dataset.csv'              WITH (FORMAT csv, HEADER true)
\copy category_translation FROM 'data/product_category_name_translation.csv'  WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy products             FROM 'data/olist_products_dataset.csv'             WITH (FORMAT csv, HEADER true)

\echo 'Cargando hechos...'
\copy orders               FROM 'data/olist_orders_dataset.csv'               WITH (FORMAT csv, HEADER true)
\copy order_items          FROM 'data/olist_order_items_dataset.csv'          WITH (FORMAT csv, HEADER true)
\copy order_payments       FROM 'data/olist_order_payments_dataset.csv'       WITH (FORMAT csv, HEADER true)
\copy order_reviews        FROM 'data/olist_order_reviews_dataset.csv'        WITH (FORMAT csv, HEADER true)

ANALYZE;

\echo 'Filas cargadas por tabla:'
SELECT 'customers' AS tabla, COUNT(*) FROM customers UNION ALL
SELECT 'sellers',              COUNT(*) FROM sellers UNION ALL
SELECT 'products',             COUNT(*) FROM products UNION ALL
SELECT 'category_translation', COUNT(*) FROM category_translation UNION ALL
SELECT 'orders',               COUNT(*) FROM orders UNION ALL
SELECT 'order_items',          COUNT(*) FROM order_items UNION ALL
SELECT 'order_payments',       COUNT(*) FROM order_payments UNION ALL
SELECT 'order_reviews',        COUNT(*) FROM order_reviews;
