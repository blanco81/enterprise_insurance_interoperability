#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT_DIR"
COMPOSE_FILE="${COMPOSE_FILE:-docker-compose.yml}"
ENV_FILE="${ENV_FILE:-.env}"

log() { printf '\n[%s] %s\n' "$(date '+%H:%M:%S')" "$*"; }
die() { printf '\nERROR: %s\n' "$*" >&2; exit 1; }

command -v docker >/dev/null 2>&1 || die "Docker no está instalado o no está en PATH."
docker compose version >/dev/null 2>&1 || die "Se necesita Docker Compose v2 (docker compose)."
command -v openssl >/dev/null 2>&1 || die "Se necesita OpenSSL para generar secretos locales."
[[ -f "$COMPOSE_FILE" ]] || die "No se encuentra $COMPOSE_FILE. Ejecuta setup.sh desde la raíz del proyecto generado."
[[ -f .env.example ]] || die "No se encuentra .env.example."

if [[ ! -f "$ENV_FILE" ]]; then
  cp .env.example "$ENV_FILE"
  log "Creado $ENV_FILE desde .env.example"
fi

# Carga las variables locales (el archivo generado usa asignaciones shell válidas).
set -a
# shellcheck disable=SC1090
source "$ENV_FILE"
set +a

set_env() {
  local key="$1" value="$2" tmp
  tmp="$(mktemp)"
  local stored="$value"
  # .env también debe poder cargarse como shell; citar valores con espacios.
  if [[ "$value" == *[[:space:]]* ]]; then stored="'$value'"; fi
  if grep -qE "^${key}=" "$ENV_FILE"; then
    awk -v key="$key" -v value="$stored" 'BEGIN{FS=OFS="="} $1==key {$0=key "=" value; found=1} {print} END{if(!found) print key "=" value}' "$ENV_FILE" > "$tmp"
  else
    cat "$ENV_FILE" > "$tmp"
    printf '\n%s=%s\n' "$key" "$stored" >> "$tmp"
  fi
  cat "$tmp" > "$ENV_FILE"
  rm -f "$tmp"
  export "$key=$value"
}


# Migrar únicamente los puertos predeterminados de versiones anteriores.
# Los valores personalizados del usuario se conservan.
migrate_default_port() {
  local key="$1" old="$2" new="$3" current="${!1:-}"
  if [[ "$current" == "$old" ]]; then
    set_env "$key" "$new"
    log "Puerto predeterminado actualizado: $key $old -> $new"
  fi
}
migrate_default_port POSTGRES_PORT 5432 15432
migrate_default_port NEO4J_HTTP_PORT 7474 17474
migrate_default_port NEO4J_BOLT_PORT 7687 17687
migrate_default_port REDIS_PORT 6379 16379
migrate_default_port CLICKHOUSE_HTTP_PORT 8123 18123
migrate_default_port CLICKHOUSE_NATIVE_PORT 9009 19009
migrate_default_port MINIO_API_PORT 9000 19002
migrate_default_port MINIO_CONSOLE_PORT 9001 19003
migrate_default_port API_PORT 8000 18000
migrate_default_port FRONTEND_PORT 3000 13000
migrate_default_port LANGFUSE_PORT 3000 13010
migrate_default_port LANGFUSE_PORT 3010 13010
if [[ "${CORS_ORIGINS:-}" == '["http://localhost:3000"]' ]]; then
  set_env CORS_ORIGINS '["http://localhost:13000"]'
fi

# Evitar que dos servicios intenten publicar el mismo puerto del host.
validate_unique_host_ports() {
  local -A owners=()
  local key port
  for key in POSTGRES_PORT NEO4J_HTTP_PORT NEO4J_BOLT_PORT REDIS_PORT \
             CLICKHOUSE_HTTP_PORT CLICKHOUSE_NATIVE_PORT MINIO_API_PORT \
             MINIO_CONSOLE_PORT LANGFUSE_PORT API_PORT FRONTEND_PORT; do
    port="${!key:-}"
    [[ -n "$port" ]] || continue
    if [[ -n "${owners[$port]:-}" ]]; then
      die "Conflicto: $key y ${owners[$port]} publican ambos el puerto $port. Ajusta uno de esos valores en $ENV_FILE."
    fi
    owners[$port]="$key"
  done
}
validate_unique_host_ports

random_hex() { openssl rand -hex "${1:-32}"; }
ensure_secret() {
  local key="$1" bytes="${2:-32}" current
  current="${!key:-}"
  if [[ -z "$current" || "$current" == change-me-local || "$current" == *_dev_only* || "$current" == change_this* ]]; then
    set_env "$key" "$(random_hex "$bytes")"
  fi
}

log "Generando secretos que falten (sin sobrescribir los existentes)"
ensure_secret POSTGRES_PASSWORD
ensure_secret NEO4J_PASSWORD
ensure_secret REDIS_PASSWORD
ensure_secret CLICKHOUSE_PASSWORD
ensure_secret MINIO_ROOT_PASSWORD
ensure_secret LANGFUSE_NEXTAUTH_SECRET
ensure_secret LANGFUSE_SALT
ensure_secret LANGFUSE_INIT_USER_PASSWORD

if [[ -z "${LANGFUSE_INIT_PROJECT_PUBLIC_KEY:-}" ]]; then
  set_env LANGFUSE_INIT_PROJECT_PUBLIC_KEY "pk-lf-$(random_hex 20)"
fi
if [[ -z "${LANGFUSE_INIT_PROJECT_SECRET_KEY:-}" ]]; then
  set_env LANGFUSE_INIT_PROJECT_SECRET_KEY "sk-lf-$(random_hex 32)"
fi
# Mantener las credenciales que usa el SDK de la aplicación sincronizadas con el proyecto inicial.
set_env LANGFUSE_PUBLIC_KEY "${LANGFUSE_INIT_PROJECT_PUBLIC_KEY}"
set_env LANGFUSE_SECRET_KEY "${LANGFUSE_INIT_PROJECT_SECRET_KEY}"
OTEL_BASIC="$(printf '%s:%s' "$LANGFUSE_INIT_PROJECT_PUBLIC_KEY" "$LANGFUSE_INIT_PROJECT_SECRET_KEY" | base64 | tr -d '\n')"
set_env OTEL_EXPORTER_OTLP_HEADERS "Authorization=Basic ${OTEL_BASIC}"

# La única credencial que no puede generarse localmente es la de la cuenta Cloudflare.
# Se solicita aquí de forma opcional, sin editar archivos manualmente.
if [[ -t 0 ]]; then
  if [[ -z "${CLOUDFLARE_ACCOUNT_ID:-}" ]]; then
    read -r -p "Cloudflare Account ID (Enter para configurar IA más adelante): " CF_ACCOUNT_ID
    [[ -n "$CF_ACCOUNT_ID" ]] && set_env CLOUDFLARE_ACCOUNT_ID "$CF_ACCOUNT_ID"
  fi
  if [[ -z "${CLOUDFLARE_API_TOKEN:-}" && -n "${CLOUDFLARE_ACCOUNT_ID:-}" ]]; then
    read -r -s -p "Cloudflare API Token (entrada oculta; Enter para omitir): " CF_API_TOKEN
    printf '\n'
    [[ -n "$CF_API_TOKEN" ]] && set_env CLOUDFLARE_API_TOKEN "$CF_API_TOKEN"
  fi
fi

# Recargar el entorno con los valores recién generados.
set -a
# shellcheck disable=SC1090
source "$ENV_FILE"
set +a

log "Validando configuración de Docker Compose"
docker compose --env-file "$ENV_FILE" -f "$COMPOSE_FILE" config --quiet

DC=(docker compose --env-file "$ENV_FILE" -f "$COMPOSE_FILE")

wait_healthy() {
  local container="$1" timeout="${2:-180}" elapsed=0 status
  while (( elapsed < timeout )); do
    status="$(docker inspect -f '{{if .State.Health}}{{.State.Health.Status}}{{else}}{{.State.Status}}{{end}}' "$container" 2>/dev/null || true)"
    if [[ "$status" == healthy || "$status" == running ]]; then
      return 0
    fi
    if [[ "$status" == unhealthy || "$status" == exited || "$status" == dead ]]; then
      docker logs --tail 80 "$container" >&2 || true
      die "El contenedor $container terminó en estado $status."
    fi
    sleep 3
    elapsed=$((elapsed + 3))
  done
  docker logs --tail 80 "$container" >&2 || true
  die "Tiempo de espera agotado esperando $container."
}

wait_completed() {
  local container="$1" timeout="${2:-120}" elapsed=0 state exit_code
  while (( elapsed < timeout )); do
    read -r state exit_code < <(docker inspect -f '{{.State.Status}} {{.State.ExitCode}}' "$container" 2>/dev/null || true)
    if [[ "$state" == exited ]]; then
      [[ "${exit_code:-1}" == 0 ]] && return 0
      docker logs --tail 80 "$container" >&2 || true
      die "La tarea de inicialización $container terminó con código ${exit_code:-desconocido}."
    fi
    if [[ "$state" == dead ]]; then
      docker logs --tail 80 "$container" >&2 || true
      die "La tarea de inicialización $container terminó en estado dead."
    fi
    sleep 2
    elapsed=$((elapsed + 2))
  done
  docker logs --tail 80 "$container" >&2 || true
  die "Tiempo de espera agotado esperando la tarea $container."
}

log "Iniciando PostgreSQL, Neo4j, Redis y ClickHouse"
"${DC[@]}" up -d postgres neo4j redis clickhouse
wait_healthy portfolio-postgres 180
wait_healthy portfolio-neo4j 240
wait_healthy portfolio-redis 120
wait_healthy portfolio-clickhouse 180

log "Preparando automáticamente el volumen de MinIO"
"${DC[@]}" up -d --force-recreate minio-data-init
wait_completed portfolio-minio-data-init 60
"${DC[@]}" up -d minio
wait_healthy portfolio-minio 120

log "Creando automáticamente el bucket de Langfuse en MinIO"
"${DC[@]}" up -d --force-recreate minio-init
wait_completed portfolio-minio-init 120

log "Asegurando base de datos independiente para Langfuse"
DB_EXISTS="$("${DC[@]}" exec -T postgres psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -tAc "SELECT 1 FROM pg_database WHERE datname='langfuse'")"
if [[ "$DB_EXISTS" != "1" ]]; then
  "${DC[@]}" exec -T postgres psql -v ON_ERROR_STOP=1 -U "$POSTGRES_USER" -d "$POSTGRES_DB" -c "CREATE DATABASE langfuse OWNER \"$POSTGRES_USER\";"
fi

log "Aplicando restricciones e índices de Neo4j automáticamente"
"${DC[@]}" exec -T neo4j cypher-shell -u "$NEO4J_USER" -p "$NEO4J_PASSWORD" -f /tmp/portfolio-constraints.cypher

log "Construyendo e iniciando API, Celery, Langfuse y frontend"
"${DC[@]}" up -d --build
wait_healthy portfolio-langfuse-web 300
wait_healthy portfolio-api 240
wait_healthy portfolio-frontend 180
wait_running() {
  local container="$1" timeout="${2:-90}" elapsed=0 status
  while (( elapsed < timeout )); do
    status="$(docker inspect -f '{{.State.Status}}' "$container" 2>/dev/null || true)"
    [[ "$status" == running ]] && return 0
    [[ "$status" == exited || "$status" == dead ]] && { docker logs --tail 80 "$container" >&2 || true; die "$container no permanece activo."; }
    sleep 3
    elapsed=$((elapsed + 3))
  done
  docker logs --tail 80 "$container" >&2 || true
  die "Tiempo de espera agotado esperando $container."
}
wait_running portfolio-celery-worker 90
wait_running portfolio-langfuse-worker 90

log "Inicialización completada"
printf '\nAplicación:       http://localhost:%s\n' "$FRONTEND_PORT"
printf 'API:              http://localhost:%s/docs\n' "$API_PORT"
printf 'Langfuse:         http://localhost:%s\n' "$LANGFUSE_PORT"
printf 'Neo4j Browser:    http://localhost:%s\n' "$NEO4J_HTTP_PORT"
printf 'MinIO Console:    http://localhost:%s\n' "$MINIO_CONSOLE_PORT"
printf '\nUsuario inicial Langfuse: %s\n' "$LANGFUSE_INIT_USER_EMAIL"
printf 'Contraseña inicial Langfuse: %s\n' "$LANGFUSE_INIT_USER_PASSWORD"
printf '\nLas credenciales y claves generadas quedan guardadas en %s. No lo subas al repositorio.\n' "$ENV_FILE"
if [[ -z "${CLOUDFLARE_API_TOKEN:-}" || -z "${CLOUDFLARE_ACCOUNT_ID:-}" ]]; then
  printf '\nAVISO: Cloudflare AI no queda operativo hasta proporcionar CLOUDFLARE_ACCOUNT_ID y CLOUDFLARE_API_TOKEN en %s. El resto del entorno puede arrancar.\n' "$ENV_FILE"
fi
