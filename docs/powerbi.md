# Dashboard en Power BI: plan (próximo paso)

> Todavía no está hecho. Este documento es el plan para armarlo.

Tiempo estimado: 2 a 3 horas. Necesitás Power BI Desktop (gratis, Windows)
y la base `olist` ya cargada con `scripts/run_all.sh`.

## 1. Cargar los datos

**Opción A, rápida (CSV):** las tres vistas ya exportadas a CSV
(`pedidos.csv`, `items.csv`, `clientes_rfm.csv`).
1. Antes de cargar: Archivo → Opciones y configuración → Opciones →
   *Archivo actual* → Configuración regional → **Inglés (Estados Unidos)**.
   Si no, Power BI lee `29.99` como 2999.
2. Inicio → Obtener datos → Texto/CSV → elegí cada archivo → **Cargar**.

**Opción B, conectado a la base:** Inicio → Obtener datos → Base de datos
PostgreSQL. Servidor `localhost`, base `olist`, modo **Importar**, y elegí
`vw_orders`, `vw_order_items` y `vw_customer_rfm` del esquema `olist`.

**Relaciones** (Vista de modelo, arrastrar una columna sobre la otra):
- `items[order_id]` → `pedidos[order_id]` (muchos a uno).
- `clientes_rfm[customer_unique_id]` → `pedidos[customer_unique_id]` (uno a muchos).

## 2. Medidas DAX (Modelado → Nueva medida)
```DAX
Pedidos = COUNTROWS ( FILTER ( pedidos, NOT pedidos[order_status] IN { "canceled", "unavailable" } ) )
Facturación = CALCULATE ( SUM ( pedidos[total_revenue] ), NOT pedidos[order_status] IN { "canceled", "unavailable" } )
Ticket promedio = DIVIDE ( [Facturación], [Pedidos] )
% Atrasados = CALCULATE ( AVERAGE ( pedidos[is_late] ), pedidos[order_status] = "delivered" )
Puntaje promedio = AVERAGE ( pedidos[review_score] )
Clientes = DISTINCTCOUNT ( pedidos[customer_unique_id] )
```
Con la opción B, `is_late` llega como Verdadero/Falso: cambiá su tipo a
Número entero en Power Query para que el promedio dé el porcentaje.

## 3. Páginas del dashboard
**Página 1 · Resumen de ventas**
- Tarjetas: Facturación, Pedidos, Ticket promedio, Clientes.
- Línea: Facturación por `purchase_month`.
- Barras: Top 10 categorías (`items[category]` por suma de `price`).
- Mapa o barras: Facturación por `customer_state`.

**Página 2 · Clientes**
- Barras: clientes y facturación por `segmento` (clientes_rfm).
- Tarjeta: % de clientes que volvieron a comprar.
- Tabla: segmentos con gasto promedio y recencia promedio.

**Página 3 · Entregas y satisfacción** (la más importante)
- Barras: Puntaje promedio a tiempo vs. tarde.
- Barras: Puntaje promedio por `rango_atraso` (en la opción B, crear la columna
  con la misma lógica que `analysis/04_entregas.sql`).
- Barras: % Atrasados por estado.

Agregá en cada página un segmentador de fecha y uno de estado.

## 4. Entregables para el repo
- Guardá el archivo como `powerbi/olist_dashboard.pbix`.
- Exportá una captura de cada página a `docs/img/` (pagina1.png, etc.).
  El README las muestra.
