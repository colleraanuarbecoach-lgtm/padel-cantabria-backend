// Handler del Cron de Cloudflare.
// Distingue una sincronización lenta pero viva de otra realmente bloqueada.
// El heartbeat lo envía backend_sync/bin/sync.dart al arrancar y cada 5 minutos,
// además de hacerlo al terminar cada grupo.
//
// Una ejecución queued antigua no debe bloquear indefinidamente nuevas
// sincronizaciones. El workflow usa un concurrency group con una sola ejecución
// pendiente: al despachar una nueva, GitHub sustituye la pendiente anterior.
// Las ejecuciones in_progress sí se protegen para evitar solapamientos reales.

const QUEUED_LIMIT_MS = 15 * 60 * 1000;
const HEARTBEAT_LIMIT_MS = 20 * 60 * 1000;
const HARD_RUN_LIMIT_MS = 60 * 60 * 1000;

export async function scheduled(controller, env, ctx) {
  const token = env.GITHUB_TOKEN;
  const repository = env.GITHUB_REPOSITORY || 'colleraanuarbecoach-lgtm/padel-cantabria-backend';
  const workflowFile = env.GITHUB_WORKFLOW_FILE || 'sync-federation.yml';
  const branch = env.GITHUB_BRANCH || 'main';
  if (!token) {
    console.error('[cron-sync] Falta el secreto GITHUB_TOKEN.');
    return;
  }

  const headers = {
    Accept: 'application/vnd.github+json',
    Authorization: `Bearer ${token}`,
    'X-GitHub-Api-Version': '2022-11-28',
    'User-Agent': 'PadelCantabria-Cloudflare-Scheduler',
  };
  const apiBase = `https://api.github.com/repos/${repository}`;
  const workflowPath = `/actions/workflows/${encodeURIComponent(workflowFile)}`;
  const runsUrl = `${apiBase}${workflowPath}/runs?branch=${encodeURIComponent(branch)}&per_page=20`;

  try {
    const runsResponse = await fetch(runsUrl, { method: 'GET', headers });
    if (!runsResponse.ok) {
      console.error('[cron-sync] No se pudo consultar GitHub:', runsResponse.status, await runsResponse.text());
      return;
    }

    const data = await runsResponse.json();
    const runs = data.workflow_runs || [];
    const now = Date.now();

    // Una ejecución que ya está ejecutándose tiene prioridad sobre cualquier
    // ejecución pendiente: nunca lanzamos otra mientras esta siga viva.
    const running = runs.find(run => run.status === 'in_progress');

    if (running) {
      const started = Date.parse(running.run_started_at || running.created_at || '') || now;
      let heartbeat = null;
      let reason = null;

      try {
        heartbeat = await env.db.prepare(
          'SELECT last_progress_at, status, stage FROM sync_heartbeats WHERE run_id = ?'
        ).bind(String(running.id)).first();
      } catch (error) {
        // Si no se puede leer el heartbeat, se aplica únicamente el límite duro.
        console.error('[cron-sync] No se pudo leer heartbeat; se aplica únicamente el límite duro:', String(error));
      }

      const lastProgress = Date.parse(heartbeat?.last_progress_at || '') || started;
      const runAge = now - started;
      const idleAge = now - lastProgress;

      if (runAge > HARD_RUN_LIMIT_MS) {
        reason = 'hard_run_timeout';
      } else if (idleAge > HEARTBEAT_LIMIT_MS) {
        reason = 'heartbeat_timeout';
      }

      if (!reason) {
        console.log('[cron-sync] Sincronización en ejecución y con margen de actividad; se conserva.', {
          runId: running.id,
          runNumber: running.run_number,
          heartbeatAt: heartbeat?.last_progress_at || null,
        });
        return;
      }

      console.warn('[cron-sync] Ejecución en curso sin progreso; se solicita cancelación.', {
        runId: running.id,
        runNumber: running.run_number,
        reason,
      });
      const cancel = await fetch(`${apiBase}/actions/runs/${running.id}/cancel`, {
        method: 'POST',
        headers,
      });
      if (![202, 409].includes(cancel.status)) {
        console.error('[cron-sync] No se pudo cancelar la ejecución bloqueada:', cancel.status, await cancel.text());
      }
      // No despachar en este ciclo mientras GitHub resuelve la cancelación
      // de un trabajo que sí llegó a empezar.
      return;
    }

    // Si solo queda una ejecución queued, respetamos una espera normal de
    // hasta 15 minutos. Pasado ese plazo, no intentamos cancelar (GitHub puede
    // devolver 409 en estados anómalos): despachamos una nueva ejecución.
    // El concurrency group del workflow mantiene como máximo una pendiente y
    // reemplaza la pendiente anterior cuando llega un dispatch más reciente.
    const queued = runs
      .filter(run => run.status === 'queued')
      .sort((a, b) => Date.parse(b.created_at || '') - Date.parse(a.created_at || ''))[0];

    if (queued) {
      const created = Date.parse(queued.created_at || '') || now;
      const queuedAge = now - created;
      if (queuedAge <= QUEUED_LIMIT_MS) {
        console.log('[cron-sync] Hay una ejecución pendiente reciente; se espera.', {
          runId: queued.id,
          runNumber: queued.run_number,
          queuedAgeMs: queuedAge,
        });
        return;
      }

      console.warn('[cron-sync] Hay una ejecución queued antigua. Se omite su cancelación y se lanza un dispatch nuevo para sustituir la pendiente.', {
        runId: queued.id,
        runNumber: queued.run_number,
        queuedAgeMs: queuedAge,
      });
    }

    const dispatch = await fetch(`${apiBase}${workflowPath}/dispatches`, {
      method: 'POST',
      headers: { ...headers, 'Content-Type': 'application/json' },
      body: JSON.stringify({ ref: branch }),
    });
    if (dispatch.status !== 204) {
      console.error('[cron-sync] GitHub rechazó el dispatch:', dispatch.status, await dispatch.text());
      return;
    }

    console.log('[cron-sync] Dispatch de sincronización enviado correctamente.', {
      workflow: workflowFile,
      branch,
      replacedStaleQueuedRun: Boolean(queued),
    });
  } catch (error) {
    console.error('[cron-sync] Error inesperado:', String(error));
  }
}
