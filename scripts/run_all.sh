#!/usr/bin/env bash
# Crea todo desde cero y corre los análisis.
# Uso (desde la raíz del repo):  bash scripts/run_all.sh olist
set -euo pipefail
DB="${1:-olist}"
PSQL="psql -X -q -v ON_ERROR_STOP=1 -d $DB"

$PSQL -f sql/01_schema.sql
$PSQL -f scripts/load.sql
$PSQL -f sql/02_quality_checks.sql
$PSQL -f sql/03_views.sql
$PSQL -f sql/04_indexes.sql

mkdir -p results
for f in analysis/*.sql; do
  echo "Corriendo $f"
  $PSQL -f "$f" > "results/$(basename "$f" .sql).txt"
done
echo "Listo. Resultados en results/"
