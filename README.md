# Pádel Cantabria — backend central

Backend inicial: Cloudflare Worker + D1. La extracción programada de la Federación se conectará en una fase posterior mediante GitHub Actions, adaptando el servicio Dart existente sin eliminar las consultas directas de Flutter.

## 1. Crear la base D1

```bash
npm install -g wrangler
wrangler login
wrangler d1 create padel-cantabria
```

Copiar el `database_id` devuelto a `wrangler.toml`, sustituyendo `REEMPLAZAR_CON_DATABASE_ID`.

## 2. Crear el secreto de ingesta

Generar una clave larga aleatoria y guardarla como secreto del Worker:

```bash
wrangler secret put INGEST_TOKEN
```

No incluir esta clave en el repositorio ni en Flutter.

## 3. Crear las tablas

```bash
wrangler d1 migrations apply padel-cantabria --remote
```

## 4. Publicar el Worker

```bash
wrangler deploy
```

## Endpoints

- `GET /health`
- `GET /api/v1/keys`
- `GET /api/v1/data/{key}`
- `GET /api/v1/history/{key}?limit=50` (máximo 200)
- `POST /internal/v1/data` (requiere `Authorization: Bearer <INGEST_TOKEN>`)

Ejemplo de carga autenticada:

```json
{
  "key": "liga/28942/M/fase1/grupo1/clasificacion",
  "sourceUpdatedAt": "2026-12-01T14:00:00Z",
  "contentHash": "sha256-opcional",
  "payload": { "equipos": [] }
}
```

La API rechaza cargas antiguas si ya existe una versión más reciente. Cada cambio aceptado se conserva en `data_history`.

## Estado de esta entrega

Esta primera entrega prepara la API y el almacenamiento. Todavía NO consulta automáticamente la Federación: antes hay que desacoplar del servicio Flutter las dependencias de `CacheFederacionLocal` y `JugadoresLocalDb`, y definir los conjuntos de datos a exportar. No se debe configurar aún una tarea de extracción ficticia.
