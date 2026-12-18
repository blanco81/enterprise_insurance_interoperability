# Neo4j y Cypher

El grafo inicial contempla estos tipos de nodos:

- `Organization`
- `ClientCompany`
- `Insurer`
- `Policy`
- `Coverage`
- `Asset`
- `Risk`
- `Evidence`

Relaciones de referencia (se irán incorporando por casos de uso):

```cypher
(:Organization)-[:HAS_CLIENT]->(:ClientCompany)
(:ClientCompany)-[:HAS_POLICY]->(:Policy)
(:Policy)-[:ISSUED_BY]->(:Insurer)
(:Policy)-[:INCLUDES_COVERAGE]->(:Coverage)
(:ClientCompany)-[:HAS_ASSET]->(:Asset)
(:Asset)-[:EXPOSED_TO]->(:Risk)
(:Coverage)-[:PROTECTS]->(:Asset)
(:Coverage)-[:COVERS_RISK]->(:Risk)
(:Evidence)-[:SUPPORTS]->(:Policy|:Coverage|:Asset|:Risk)
```

Los nodos con información privada de una correduría deben incluir `tenant_id`.
Las consultas de negocio deben filtrar por el tenant del contexto autenticado o
de desarrollo. No confiar en filtros construidos por el LLM ni en valores del
cliente HTTP. Revisar que las relaciones no permitan atravesar datos de otro
tenant.

Temporalidad: distinguir vigencia (`valid_from`, `valid_to`) del registro en
el sistema (`recorded_at`). Las modificaciones contractuales se modelarán como
eventos/documentos vinculados a la póliza, según los casos reales del piloto.
