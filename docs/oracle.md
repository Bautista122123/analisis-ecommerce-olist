# Cómo sería este proyecto en Oracle Database

Todo el proyecto está en PostgreSQL. Este documento muestra qué cambia si
la empresa usa Oracle, que es común en bancos y empresas grandes de Argentina.
La lógica (JOINs, CTEs, funciones de ventana) es la misma: cambia la sintaxis.

| Tema | PostgreSQL (este repo) | Oracle |
|---|---|---|
| Texto | `VARCHAR(32)`, `TEXT` | `VARCHAR2(32)`, `CLOB` |
| Números | `INT`, `NUMERIC(10,2)` | `NUMBER(10)`, `NUMBER(10,2)` |
| Booleano | `BOOLEAN` (`is_late`) | No existe en tablas hasta 23ai: se usa `NUMBER(1)` con 0/1 |
| Esquemas | `CREATE SCHEMA olist` | El esquema es el usuario: `CREATE USER olist ...` |
| Autoincremental | `GENERATED ALWAYS AS IDENTITY` o `SERIAL` | `GENERATED ALWAYS AS IDENTITY` (12c+) o `SEQUENCE` + trigger |
| Truncar fecha a mes | `DATE_TRUNC('month', ts)` | `TRUNC(ts, 'MM')` |
| Diferencia en meses | `AGE()` + `EXTRACT` | `MONTHS_BETWEEN(a, b)` |
| Resta de fechas | `fecha1::DATE - fecha2::DATE` → días | `TRUNC(f1) - TRUNC(f2)` → días |
| Conversión | `valor::INT` | `CAST(valor AS NUMBER)` |
| Agregado condicional | `COUNT(*) FILTER (WHERE ...)` | `COUNT(CASE WHEN ... THEN 1 END)` |
| Primera fila por grupo | `DISTINCT ON (order_id)` | `ROW_NUMBER() OVER (...)` y filtrar `= 1` |
| Limitar filas | `LIMIT 10` | `FETCH FIRST 10 ROWS ONLY` (12c+) |
| Carga de CSV | `\copy` en psql | SQL*Loader, tablas externas o SQL Developer |
| Procedimientos | PL/pgSQL | PL/SQL |

## Ejemplo: tasa de recompra (consulta 2.a)

PostgreSQL:
```sql
SELECT ROUND(100.0 * COUNT(*) FILTER (WHERE n_pedidos > 1) / COUNT(*), 2)
FROM compras;
```

Oracle:
```sql
SELECT ROUND(100 * COUNT(CASE WHEN n_pedidos > 1 THEN 1 END) / COUNT(*), 2)
FROM compras;
```

## Ejemplo: procedimiento que recalcula un resumen mensual

PL/SQL (Oracle):
```sql
CREATE OR REPLACE PROCEDURE refrescar_resumen_mensual AS
BEGIN
  DELETE FROM resumen_mensual;
  INSERT INTO resumen_mensual (mes, pedidos, facturacion)
  SELECT TRUNC(order_purchase_timestamp, 'MM'), COUNT(*), SUM(total_revenue)
  FROM vw_orders
  WHERE order_status NOT IN ('canceled', 'unavailable')
  GROUP BY TRUNC(order_purchase_timestamp, 'MM');
  COMMIT;
END;
/
```
