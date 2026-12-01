# Sincronización automática de Pádel Cantabria

Este bloque añade un ejecutor Dart independiente para GitHub Actions. Reutiliza los métodos de extracción federativa del servicio Flutter, pero elimina las dependencias de SQLite/Flutter y escribe los resultados en la API Cloudflare.

## Archivos

- `backend_sync/`: paquete Dart independiente y ejecutor `bin/sync.dart`.
- `.github/workflows/sync-federation.yml`: ejecución programada cada 15 minutos y ejecución manual.

## Secretos necesarios en GitHub

En Settings → Secrets and variables → Actions → New repository secret, crear:

- `PADEL_API_URL`: `https://padel-cantabria-api.colleraanuarbecoach.workers.dev/`
- `SYNC_API_KEY`: el mismo valor secreto configurado en Cloudflare. No subirlo al repositorio ni compartirlo en capturas.

## Requisito previo en Cloudflare

El Worker debe aceptar `POST /internal/v1/competition` con autenticación Bearer `SYNC_API_KEY`, y hacer UPSERT en `competitions`. El endpoint `/internal/v1/data` y `/internal/v1/sync-run` ya están contemplados en la API inicial.

## Ejecución

Tras añadir los secretos, abrir Actions → Sincronizar Federación Cántabra → Run workflow para la primera ejecución manual. Después GitHub Actions lo ejecutará con la programación cron.

GitHub Actions no garantiza el minuto exacto de ejecución: las tareas programadas pueden retrasarse cuando hay carga. En repositorios públicos, GitHub puede desactivar los schedules tras 60 días sin actividad del repositorio.
