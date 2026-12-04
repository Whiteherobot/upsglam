#!/bin/bash
# Aplica las migraciones en orden sobre la base de DATABASE_URL.
set -e
cd "$(dirname "$0")/migraciones"
for archivo in *.sql; do
  echo "Aplicando $archivo"
  psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -q -f "$archivo"
done
