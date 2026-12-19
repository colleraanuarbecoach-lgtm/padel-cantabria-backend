// Handler del evento Cron de Cloudflare.
// Este archivo es un módulo independiente y válido.
// En src/index.js importa esta función y expórtala como propiedad `scheduled`.

export async function scheduled(controller, env, ctx) {
  const token = env.GITHUB_TOKEN;
  const repository =
    env.GITHUB_REPOSITORY || 'colleraanuarbecoach-lgtm/padel-cantabria-backend';
  const workflowFile = env.GITHUB_WORKFLOW_FILE || 'sync-federation.yml';
  const branch = env.GITHUB_BRANCH || 'main';
  const maxActiveMinutes = 25;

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
  const runsUrl =
    `${apiBase}${workflowPath}/runs?branch=${encodeURIComponent(branch)}&per_page=10`;

  try {
    const runsResponse = await fetch(runsUrl, { method: 'GET', headers });

    if (!runsResponse.ok) {
      const detail = await runsResponse.text();
      console.error('[cron-sync] No se pudo consultar el estado de GitHub:', runsResponse.status, detail);
      return;
    }

    const runsData = await runsResponse.json();
    const activeRun = (runsData.workflow_runs || []).find(
      (run) => run.status === 'queued' || run.status === 'in_progress',
    );

    if (activeRun) {
      const activeSince = Date.parse(activeRun.run_started_at || activeRun.created_at);
      const ageMinutes = Number.isFinite(activeSince) ? (Date.now() - activeSince) / 60000 : 0;

      if (ageMinutes <= maxActiveMinutes) {
        console.log('[cron-sync] Ya hay una sincronización activa; se omite este intervalo.', {
          runId: activeRun.id, runNumber: activeRun.run_number, status: activeRun.status,
          ageMinutes: Math.round(ageMinutes),
        });
        return;
      }

      console.warn('[cron-sync] La sincronización activa supera el límite; se solicita su cancelación.', {
        runId: activeRun.id, runNumber: activeRun.run_number, status: activeRun.status,
        ageMinutes: Math.round(ageMinutes),
      });

      const cancelResponse = await fetch(`${apiBase}/actions/runs/${activeRun.id}/cancel`, {
        method: 'POST', headers,
      });

      if (![202, 409].includes(cancelResponse.status)) {
        const detail = await cancelResponse.text();
        console.error('[cron-sync] No se pudo cancelar la ejecución atascada; no se lanzará otra.', cancelResponse.status, detail);
        return;
      }
    }

    const dispatchResponse = await fetch(`${apiBase}${workflowPath}/dispatches`, {
      method: 'POST',
      headers: { ...headers, 'Content-Type': 'application/json' },
      body: JSON.stringify({ ref: branch }),
    });

    if (dispatchResponse.status !== 204) {
      const detail = await dispatchResponse.text();
      console.error('[cron-sync] GitHub rechazó el dispatch:', dispatchResponse.status, detail);
      return;
    }

    console.log('[cron-sync] Workflow de Federación lanzado correctamente.', {
      repository, workflowFile, branch,
      scheduledTime: new Date(controller.scheduledTime).toISOString(),
    });
  } catch (error) {
    console.error('[cron-sync] Error al solicitar la sincronización:', String(error?.message || error));
  }
}
