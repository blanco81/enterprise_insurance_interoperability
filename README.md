# enterprise

Plataforma de inteligencia de cartera empresarial multicompañía.

Monorepo de la Plataforma de Inteligencia de Cartera Empresarial Multicompañía. Backend y frontend forman una única solución; el backend es un monolito modular con arquitectura hexagonal.

## Stack y ejecución

- Python 3.14.4, FastAPI, Celery y LangGraph.
- PostgreSQL + pgvector y Neo4j Community/Cypher.
- Redis para Celery y colas internas de Langfuse.
- Nuxt 3.
- OpenTelemetry exportando trazas a Langfuse self-hosted.
- Cloudflare Workers AI para Llama 3.3 70B FP8 Fast y BGE-M3.

### Inicio automatizado

Desde la raíz del proyecto ejecuta únicamente:

```bash
./setup.sh
```

El script crea `.env` si falta, genera secretos locales, valida Docker Compose, inicia las bases y servicios de observabilidad, crea la base de Langfuse si falta, aplica restricciones de Neo4j y construye API, worker y frontend. No requiere crear manualmente el usuario/proyecto de Langfuse.

URLs locales: frontend `http://localhost:3000`, API `http://localhost:8000/docs`, Langfuse `http://localhost:3010`, Neo4j Browser `http://localhost:7474`. Las credenciales locales de Langfuse se imprimen al terminar y quedan en `.env`.

Cloudflare requiere un `CLOUDFLARE_ACCOUNT_ID` y `CLOUDFLARE_API_TOKEN` de una cuenta autorizada. El resto del entorno puede arrancar sin ellos, pero las funciones remotas de IA no estarán disponibles.

`.env` contiene secretos y no debe subirse al repositorio. La configuración es para desarrollo local, con puertos ligados a localhost.

## Dominio y persistencia

`Organization` es el contexto de aislamiento; `ClientCompany` representa la empresa asegurada. El dominio inicial incluye `Insurer`, `Policy`, `Coverage`, `Asset`, `Risk` y `Evidence`. PostgreSQL conserva datos relacionales/metadatos; Neo4j mantiene las relaciones de conocimiento. Los originales documentales se guardan fuera de ambas bases.
