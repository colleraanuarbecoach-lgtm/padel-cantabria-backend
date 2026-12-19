// Handler del Cron de Cloudflare.
// Distingue una sincronización lenta pero viva de otra realmente bloqueada.
// El heartbeat lo envía backend_sync/bin/sync.dart al arrancar y cada 5 minutos,
// además de hacerlo al terminar cada grupo.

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
    const active = (data.workflow_runs || []).find(r => r.status === 'queued' || r.status === 'in_progress');
    if (active) {
      const now = Date.now();
      const created = Date.parse(active.created_at || '') || now;
      const started = Date.parse(active.run_started_at || active.created_at || '') || now;
      let reason = null;
      let heartbeat = null;

      if (active.status === 'queued' && now - created > QUEUED_LIMIT_MS) {
        reason = 'queued_timeout';
      } else if (active.status === 'in_progress') {
        try {
          heartbeat = await env.db.prepare(
            'SELECT last_progress_at, status, stage FROM sync_heartbeats WHERE run_id = ?'
          ).bind(String(active.id)).first();
        } catch (error) {
          // Si la tabla no se ha migrado, no se cancela una ejecución solo por falta de heartbeat.
          console.error('[cron-sync] No se pudo leer heartbeat; se aplica únicamente el límite duro:', String(error));
        }
        const lastProgress = Date.parse(heartbeat?.last_progress_at || '') || started;
        const runAge = now - started;
        const idleAge = now - lastProgress;
        if (runAge > HARD_RUN_LIMIT_MS) reason = 'hard_run_timeout';
        else if (idleAge > HEARTBEAT_LIMIT_MS) reason = 'heartbeat_timeout';
      }

      if (!reason) {
        console.log('[cron-sync] Sincronización activa y no bloqueada; se conserva.', {
          runId: active.id, runNumber: active.run_number, status: active.status,
          heartbeatAt: heartbeat?.last_progress_at || null,
        });
        return;
      }

      console.warn('[cron-sync] Ejecución sin progreso o bloqueada; se solicita cancelación.', {
        runId: active.id, runNumber: active.run_number, reason,
      });
      const cancel = await fetch(`${apiBase}/actions/runs/${active.id}/cancel`, { method: 'POST', headers });
      if (![202, 409].includes(cancel.status)) {
        console.error('[cron-sync] No se pudo cancelar la ejecución bloqueada:', cancel.status, await cancel.text());
      }
      // No se despacha otra en este mismo ciclo: esperamos a que GitHub
      // confirme la cancelación para no solapar dos sincronizaciones.
      return;
    }

    const dispatch = await fetch(`${apiBase}${workflowPath}/dispatches`, {
      method: 'POST', headers: { ...headers, 'Content-Type': 'application/json' },
      body: JSON.stringify({ ref: branch }),
    });
    if (dispatch.status !== 204) {
      console.error('[cron-sync] GitHub rechazó el dispatch:', dispatch.status, await dispatch.text());
      return;
    }

    } catch (error) {
    console.error('[cron-sync] Error inesperado:', String(error));
  }
}
