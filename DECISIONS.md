# Decisiones de arquitectura

## D01 — Monolito modular hexagonal

Una aplicación FastAPI con `domain`, `ports`, `services` y `adapters`. No se
introducen microservicios ni un framework adicional de inyección.

## D02 — PostgreSQL y Neo4j con responsabilidades explícitas

PostgreSQL persiste datos relacionales y metadatos operativos. Neo4j mantiene
las relaciones del grafo de conocimiento. No se replica el mismo modelo
completo en ambos motores sin una necesidad concreta.

## D03 — Neo4j y Cypher

Neo4j Community es el motor inicial del grafo. Cypher es el lenguaje de
consulta. Las restricciones se versionan en `neo4j/constraints/`, separadas
de las migraciones Alembic.

## D04 — Contexto organizacional desde el inicio

`Organization` es el tenant. Los casos de uso reciben un `TenantContext`
construido en el backend. No se confía en un identificador de organización
suministrado libremente por el cliente HTTP. Las consultas deben filtrar por
organización y las pruebas deben comprobar aislamiento entre tenants.

## D05 — Autenticación y autorización aplazadas, no la seguridad

La autenticación, sesiones, roles y permisos funcionales se implementarán
posteriormente. Desde el inicio se mantienen separación organizacional,
configuración segura, datos sintéticos, auditoría técnica y protección del
entorno local.

## D06 — Temporalidad y procedencia

Distinguir la vigencia en el mundo real (`valid_from`, `valid_to`) del momento
en que el sistema registró el dato (`recorded_at`). Los cambios contractuales
se representarán como eventos/documentos de modificación vinculados a la
póliza, evitando crear simultáneamente varias abstracciones de versión sin
necesidad demostrada.

## D07 — LGPD y minimización

Usar datos sintéticos o anonimizados en pruebas. Los datos seudonimizados
siguen requiriendo protección. No registrar contenido documental sensible en
logs ni enviar datos personales a proveedores externos sin evaluación previa.
