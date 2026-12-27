# Análisis de un e-commerce con SQL

Proyecto de análisis de datos sobre **Olist**, un marketplace de Brasil que
publicó ~100.000 pedidos reales (2016-2018). Lo planteo como si fuera el
área de datos de la empresa: llegan preguntas de negocio y las respondo con
SQL sobre una base PostgreSQL diseñada desde cero y cierro con
recomendaciones concretas. El dashboard en Power BI es el próximo paso.

**Herramientas:** PostgreSQL · SQL (CTEs, funciones de ventana, vistas, índices) · Git

## Preguntas de negocio

| # | Pregunta | Archivo |
|---|---|---|
| 1 | ¿Cómo vienen las ventas mes a mes y qué categorías crecen? | [analysis/01_ventas.sql](analysis/01_ventas.sql) |
| 2 | ¿Cuántos clientes vuelven a comprar? | [analysis/02_retencion.sql](analysis/02_retencion.sql) |
| 3 | ¿Quiénes son los mejores clientes? (segmentación RFM) | [analysis/03_rfm.sql](analysis/03_rfm.sql) |
| 4 | ¿Los envíos que llegan tarde bajan las reseñas? ¿Dónde pasa más? | [analysis/04_entregas.sql](analysis/04_entregas.sql) |
| 5 | ¿Qué vendedores generan más quejas? | [analysis/05_vendedores.sql](analysis/05_vendedores.sql) |

## Resultados principales

1. **Ventas.** La facturación de enero a agosto de 2018 fue **2,4 veces** la del mismo
   período de 2017 (+140 %). El pico fue **noviembre de 2017 (Black Friday)**, con
   7.421 pedidos, un 53 % más que el mes anterior. Desde 2018 las ventas se
   estabilizan en torno a 1 millón de reales por mes. Las categorías que más
   crecieron entre las 10 más vendidas son bebés (+264 %), relojes y regalos (+243 %)
   y salud y belleza (+211 %). **São Paulo, Río y Minas Gerais suman el 62,5 %** de la facturación.
2. **Recompra.** Solo el **3 % de los clientes volvió a comprar**. De los que volvieron,
   el 31 % lo hizo el mismo día (probablemente un segundo pedido de la misma compra) y
   la mitad volvió antes de los 28 días. La retención mes a mes nunca supera el 1 %.
3. **Clientes.** El **20 % de clientes que más gasta genera el 53,6 %** de la facturación.
   El segmento "Alto valor perdido" (gastaron mucho pero hace más de un año que no compran)
   es el 14,7 % de los clientes y el 27,4 % de la facturación.
4. **Entregas.** El 6,7 % de los pedidos llegó tarde. Esos pedidos tienen un puntaje
   promedio de **2,27 contra 4,29** de los que llegaron a tiempo, y las reseñas negativas
   (1 o 2 estrellas) suben del **9 % al 62 %**. Hasta 3 días de atraso el puntaje baja a 3,3;
   **desde 4 días se desploma a 2,1 o menos**. Los estados del nordeste tienen hasta 5 veces
   más atrasos: Alagoas 21,4 % contra São Paulo 4,5 %.
5. **Vendedores.** El 10 % de vendedores con peor desempeño tiene el 8,2 % de los pedidos
   pero el **16,4 % de las reseñas negativas**: el doble de lo que le correspondería.

### Recomendaciones
- **La prioridad es cumplir la fecha prometida.** Un atraso de más de 3 días casi
  garantiza una mala reseña. Conviene alertar a la logística cuando un pedido se acerca
  a la fecha estimada y prometer plazos más largos en los estados del nordeste.
- **Retener en lugar de solo adquirir.** Con 3 % de recompra, el negocio depende de
  conseguir clientes nuevos todo el tiempo. Una campaña de reactivación al segmento
  "Alto valor perdido" apunta al 27 % de la facturación histórica.
- **Seguimiento de vendedores.** Revisar con prioridad el 10 % con más quejas, que
  concentra el doble de reseñas negativas que su volumen.
- **Planificar el Black Friday** con stock y logística reforzados: es el mes de mayor demanda.

### Controles de calidad
- 775 pedidos no tienen ítems (casi todos cancelados o no disponibles): quedan fuera de las vistas.
- 249 pedidos tienen más de 1 real de diferencia entre lo pagado y lo facturado (intereses de cuotas, entre otros).
- 2 categorías no tienen traducción al inglés: se muestran con su nombre en portugués.
- Los datos van de septiembre de 2016 a octubre de 2018, pero 2016 y los meses posteriores a agosto de 2018 están incompletos, así que el análisis mensual usa enero 2017 a agosto 2018.

## Modelo de datos

```mermaid
erDiagram
    CUSTOMERS ||--o{ ORDERS : realiza
    ORDERS ||--|{ ORDER_ITEMS : contiene
    ORDERS ||--o{ ORDER_PAYMENTS : "se paga con"
    ORDERS ||--o{ ORDER_REVIEWS : recibe
    PRODUCTS ||--o{ ORDER_ITEMS : "se vende en"
    SELLERS ||--o{ ORDER_ITEMS : vende
    CATEGORY_TRANSLATION |o--o{ PRODUCTS : traduce

    CUSTOMERS { varchar customer_id PK
                varchar customer_unique_id
                char customer_state }
    ORDERS { varchar order_id PK
             varchar customer_id FK
             varchar order_status
             timestamp order_purchase_timestamp
             timestamp order_delivered_customer_date
             timestamp order_estimated_delivery_date }
    ORDER_ITEMS { varchar order_id PK,FK
                  int order_item_id PK
                  varchar product_id FK
                  varchar seller_id FK
                  numeric price
                  numeric freight_value }
    ORDER_PAYMENTS { varchar order_id PK,FK
                     int payment_sequential PK
                     varchar payment_type
                     numeric payment_value }
    ORDER_REVIEWS { varchar review_id PK
                    varchar order_id PK,FK
                    smallint review_score }
    PRODUCTS { varchar product_id PK
               varchar product_category_name }
    SELLERS { varchar seller_id PK
              char seller_state }
    CATEGORY_TRANSLATION { varchar product_category_name PK
                           varchar product_category_name_english }
```

Decisiones de diseño:
- `customer_id` cambia en cada pedido; el cliente real es `customer_unique_id`.
  Sin esta distinción, la tasa de recompra da 0 %.
- `order_reviews` usa clave compuesta porque un mismo `review_id` aparece en
  más de un pedido en los datos originales.
- `products` no tiene FK a `category_translation`: hay categorías sin traducción
  (se detectan en los controles de calidad).
- La lógica de negocio vive en **vistas** (`vw_orders`, `vw_order_items`,
  `vw_customer_rfm`), que usan las consultas y que va a usar el dashboard de Power BI.

## Estructura

```
sql/01_schema.sql          Tablas, claves y restricciones
scripts/load.sql           Carga de los CSV con \copy
sql/02_quality_checks.sql  Controles de calidad de datos
sql/03_views.sql           Vistas de negocio
sql/04_indexes.sql         Índices y prueba de rendimiento
analysis/                  Una consulta por pregunta de negocio
docs/powerbi.md            Plan del dashboard de Power BI (próximo paso)
docs/oracle.md             Qué cambiaría en Oracle Database
```

## Cómo correrlo

Requisitos: PostgreSQL 14+ y los CSV de Kaggle (ver [data/README.md](data/README.md)).

Windows: doble clic en `scripts/run_all.bat` (pide la contraseña de `postgres`).

Linux o Mac:
```bash
createdb olist
bash scripts/run_all.sh olist
```

Los resultados de cada análisis quedan en `results/`.

## Índices: antes y después

Medido con `EXPLAIN ANALYZE` en PostgreSQL 16 (consultas en `sql/04_indexes.sql`).

| Consulta | Sin índices | Con índices |
|---|---|---|
| Ítems vendidos por un vendedor | 9,2 ms | 0,5 ms (18 veces más rápido) |
| Historial de pedidos de un cliente | 22,9 ms | 0,3 ms (77 veces más rápido) |
| Ventas por estado de un trimestre | 51,6 ms | 49,9 ms (casi igual) |

Los índices aceleran las búsquedas puntuales. En una consulta que lee buena parte de la
tabla, PostgreSQL la recorre entera igual, así que el índice casi no cambia nada.

## Próximos pasos
- Dashboard en Power BI conectado a las vistas (plan en [docs/powerbi.md](docs/powerbi.md)).
- Automatizar la carga diaria con Python y GitHub Actions.
- Llevar el mismo análisis a Databricks con Spark SQL.

## Autor
Bautista Serra Brau · Estudiante de Ingeniería en Informática (UADE)
[LinkedIn](https://www.linkedin.com/in/bautista-serra-brau)
