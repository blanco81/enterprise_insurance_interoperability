#!/usr/bin/env bash
set -euo pipefail

# Crea una base independiente para Langfuse en la misma instancia PostgreSQL.
# POSTGRES_USER se recibe del entorno del contenedor oficial de PostgreSQL.
psql --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" \
  --set=langfuse_owner="$POSTGRES_USER" \
  --set=ON_ERROR_STOP=1 <<'SQL'
CREATE DATABASE langfuse OWNER :"langfuse_owner";
SQL
