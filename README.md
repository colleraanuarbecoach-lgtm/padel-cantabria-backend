# Pádel Cantabria — backend central

Backend de lectura y almacenamiento central: Cloudflare Worker + D1. Esta entrega adapta el Worker al esquema D1 que ya se ha creado manualmente en la cuenta del usuario (`padel-cantabria-db`). No borra ni recrea las tablas existentes.

## Estado de esta entrega

- API de salud y consulta de claves, datos actuales e históricos.
- Ingesta protegida por `INGEST_TOKEN`.
- Conservación de versiones en `data_history`.
- Rechazo de cargas cuya fecha de origen sea anterior a la versión actual.
- Registro protegido de ejecuciones de sincronización.
- **Todavía no extrae automáticamente la web de la Federación.** Esa adaptación requiere desacoplar y portar la lógica de `federacion_service.dart`, que depende de SQLite y de `JugadoresLocalDb`. No se activa un cron ficticio.
- La app Flutter debe seguir haciendo sus consultas directas; la API central se añadirá como fuente complementaria/fallback.

## Base D1 vinculada

`wrangler.toml` ya contiene el nombre y el ID de la base D1 creada:

- Nombre: `padel-cantabria-db`
- ID: `d70f4509-8d54-4f5d-8578-493447b0ac3f`

## Requisitos locales

Node.js 20 o posterior y npm.

```bash
npm install
npx wrangler login
```

## Aplicar migración compatible

La migración utiliza `CREATE TABLE IF NOT EXISTS` y `CREATE INDEX IF NOT EXISTS`. Como las cuatro tablas ya existen, no las elimina ni cambia sus columnas.

```bash
npx wrangler d1 migrations apply padel-cantabria-db --remote
```

Si Wrangler informa que las tablas ya existen, es correcto; confirma que se han creado los índices.

## Crear secreto de ingesta

Genera una cadena aleatoria larga y ejecuta:

```bash
npx wrangler secret put INGEST_TOKEN
```

Pega el valor secreto cuando Wrangler lo solicite. No lo guardes en GitHub como texto del repositorio ni en Flutter. Para usarlo desde GitHub Actions se añadirá como GitHub Actions Secret cuando se implemente el extractor.

## Desplegar

```bash
npx wrangler deploy
```

Guarda la URL `*.workers.dev` que Wrangler muestre al finalizar.

## Endpoints

- `GET /health`
- `GET /api/v1/keys`
- `GET /api/v1/competitions`
- `GET /api/v1/data/{dataKey}?type={dataType}`
- `GET /api/v1/history/{dataKey}?type={dataType}&limit=50` (máximo 200)
- `POST /internal/v1/data` (Bearer `INGEST_TOKEN`)
- `POST /internal/v1/sync-run` (Bearer `INGEST_TOKEN`)

### Ejemplo de ingesta

```json
{
  "dataType": "classification",
  "dataKey": "liga/28942/M/fase1/grupo1/clasificacion",
  "competitionId": "28942",
  "sourceUpdatedAt": "2026-12-01T14:00:00Z",
  "payload": { "equipos": [] }
}
```

La clave única es la combinación `data_type + data_key`. Cada nueva versión aceptada se guarda en `data_history` y actualiza `current_data`. Las cargas anteriores a la versión actual se ignoran.
