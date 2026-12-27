# Dashboard en Power BI: plan (próximo paso)

> Todavía no está hecho. Este documento es el plan para armarlo.

Tiempo estimado: 2 a 3 horas. Necesitás Power BI Desktop (gratis, Windows)
y la base `olist` ya cargada con `scripts/run_all.sh`.

## 1. Conectar a PostgreSQL
1. Inicio → Obtener datos → Base de datos PostgreSQL.
2. Servidor: `localhost` · Base de datos: `olist` · Modo: **Importar**.
3. Elegí estas vistas del esquema `olist` (no las tablas crudas):
   - `vw_orders` (una fila por pedido)
   - `vw_order_items` (una fila por ítem)
   - `vw_customer_rfm` (una fila por cliente)
4. Relación: `vw_order_items[order_id]` → `vw_orders[order_id]` (muchos a uno).
   `vw_customer_rfm[customer_unique_id]` → `vw_orders[customer_unique_id]` (uno a muchos).

## 2. Medidas DAX (Modelado → Nueva medida)
```DAX
Pedidos = COUNTROWS ( FILTER ( vw_orders, NOT vw_orders[order_status] IN { "canceled", "unavailable" } ) )
Facturación = CALCULATE ( SUM ( vw_orders[total_revenue] ), NOT vw_orders[order_status] IN { "canceled", "unavailable" } )
Ticket promedio = DIVIDE ( [Facturación], [Pedidos] )
% Atrasados = CALCULATE ( AVERAGE ( vw_orders[is_late] ), vw_orders[order_status] = "delivered" )
Puntaje promedio = AVERAGE ( vw_orders[review_score] )
Clientes = DISTINCTCOUNT ( vw_orders[customer_unique_id] )
```
Si `is_late` llega como Verdadero/Falso, cambiá su tipo a Número entero
en Power Query para que el promedio dé el porcentaje.

## 3. Páginas del dashboard
**Página 1 · Resumen de ventas**
- Tarjetas: Facturación, Pedidos, Ticket promedio, Clientes.
- Línea: Facturación por `purchase_month`.
- Barras: Top 10 categorías (`vw_order_items[category]` por suma de `price`).
- Mapa o barras: Facturación por `customer_state`.

**Página 2 · Clientes**
- Barras: clientes y facturación por `segmento` (vw_customer_rfm).
- Tarjeta: % de clientes que volvieron a comprar.
- Tabla: segmentos con gasto promedio y recencia promedio.

**Página 3 · Entregas y satisfacción** (la más importante)
- Barras: Puntaje promedio a tiempo vs. tarde.
- Barras: Puntaje promedio por rango de días de atraso (crear la columna con
  la misma lógica que `analysis/04_entregas.sql`).
- Barras: % Atrasados por estado.

Agregá en cada página un segmentador de fecha y uno de estado.

## 4. Entregables para el repo
- Guardá el archivo como `powerbi/olist_dashboard.pbix`.
- Exportá una captura de cada página a `docs/img/` (pagina1.png, etc.).
  El README las muestra.
