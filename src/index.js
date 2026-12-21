import { scheduled } from './scheduled_handler.js';

const cors = {
  'access-control-allow-origin': '*',
  'access-control-allow-methods': 'GET,POST,OPTIONS',
  'access-control-allow-headers': 'content-type,authorization',
  'access-control-max-age': '86400',
};

function json(data, status = 200, extraHeaders = {}) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { ...cors, 'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store', ...extraHeaders },
  });
}

function isAuthorized(request, env) {
  const header = request.headers.get('authorization') || '';
  return Boolean(env.SYNC_API_KEY) && header === `Bearer ${env.SYNC_API_KEY}`;
}

function validTimestamp(value) {
  return typeof value === 'string' && Number.isFinite(Date.parse(value));
}

function parsePayload(value) {
  try { return JSON.parse(value); } catch { return null; }
}

export default {
  scheduled,
  async fetch(request, env) {
    const url = new URL(request.url);
    if (request.method === 'OPTIONS') return new Response(null, { status: 204, headers: cors });

    try {
      if (url.pathname === '/health' && request.method === 'GET') {
        const row = await env.db.prepare('SELECT COUNT(*) AS total FROM current_data').first();
        const competitions = await env.db.prepare('SELECT COUNT(*) AS total FROM competitions').first();
        return json({ ok: true, service: 'padel-cantabria-api', version: env.API_VERSION || 'v1', records: row?.total ?? 0, competitions: competitions?.total ?? 0 });
      }

      if (url.pathname === '/api/v1/keys' && request.method === 'GET') {
        const { results = [] } = await env.db.prepare('SELECT data_type, data_key, competition_id, source_updated_at, stored_at, validated_at FROM current_data ORDER BY data_type, data_key').all();
        return json({ data: results });
      }

      if (url.pathname === '/api/v1/competitions' && request.method === 'GET') {
        const { results = [] } = await env.db.prepare('SELECT id, name, url, dates, competition_type, season, is_historical, updated_at FROM competitions ORDER BY season DESC, name').all();
        return json({ data: results });
      }

      const dataMatch = url.pathname.match(/^\/api\/v1\/data\/(.+)$/);
      if (dataMatch && request.method === 'GET') {
        const dataKey = decodeURIComponent(dataMatch[1]);
        const dataType = url.searchParams.get('type') || 'generic';
        const row = await env.db.prepare('SELECT data_type, data_key, competition_id, payload, source_updated_at, stored_at, validated_at FROM current_data WHERE data_type = ? AND data_key = ?').bind(dataType, dataKey).first();
        if (!row) return json({ error: 'not_found', dataType, dataKey }, 404);
        return json({ ...row, payload: parsePayload(row.payload) });
      }

      const historyMatch = url.pathname.match(/^\/api\/v1\/history\/(.+)$/);
      if (historyMatch && request.method === 'GET') {
        const dataKey = decodeURIComponent(historyMatch[1]);
        const dataType = url.searchParams.get('type') || 'generic';
        const limit = Math.min(Math.max(Number(url.searchParams.get('limit') || 50), 1), 200);
        const { results = [] } = await env.db.prepare('SELECT id, data_type, data_key, competition_id, payload, source_updated_at, stored_at FROM data_history WHERE data_type = ? AND data_key = ? ORDER BY source_updated_at DESC, id DESC LIMIT ?').bind(dataType, dataKey, limit).all();
        return json({ data: results.map(row => ({ ...row, payload: parsePayload(row.payload) })) });
      }

      if (url.pathname === '/internal/v1/competition' && request.method === 'POST') {
        if (!isAuthorized(request, env)) return json({ error: 'unauthorized' }, 401);
        let body;
        try { body = await request.json(); } catch { return json({ error: 'invalid_json' }, 400); }
        if (![body?.id, body?.name, body?.url].every(v => typeof v === 'string' && v.trim()) || !validTimestamp(body?.updatedAt)) {
          return json({ error: 'required_fields', required: ['id', 'name', 'url', 'updatedAt'] }, 400);
        }
        await env.db.prepare(`INSERT INTO competitions (id, name, url, dates, competition_type, season, is_historical, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?) ON CONFLICT(id) DO UPDATE SET name=excluded.name, url=excluded.url, dates=excluded.dates, competition_type=excluded.competition_type, season=excluded.season, is_historical=excluded.is_historical, updated_at=excluded.updated_at WHERE competitions.name IS NOT excluded.name OR competitions.url IS NOT excluded.url OR competitions.dates IS NOT excluded.dates OR competitions.competition_type IS NOT excluded.competition_type OR competitions.season IS NOT excluded.season OR competitions.is_historical IS NOT excluded.is_historical`).bind(
          body.id.trim(), body.name.trim(), body.url.trim(), String(body.dates || ''), String(body.competitionType || 'senior'), String(body.season || ''), body.isHistorical ? 1 : 0, body.updatedAt,
        ).run();
        return json({ ok: true, stored: true, id: body.id });
      }

      if (url.pathname === '/internal/v1/data' && request.method === 'POST') {
        if (!isAuthorized(request, env)) return json({ error: 'unauthorized' }, 401);
        let body;
        try { body = await request.json(); } catch { return json({ error: 'invalid_json' }, 400); }
        const dataType = typeof body?.dataType === 'string' && body.dataType.trim() ? body.dataType.trim() : 'generic';
        const dataKey = typeof body?.dataKey === 'string' ? body.dataKey.trim() : typeof body?.key === 'string' ? body.key.trim() : '';
        const { payload, competitionId = null, sourceUpdatedAt } = body || {};
        if (!dataKey || payload === undefined || !validTimestamp(sourceUpdatedAt)) return json({ error: 'required_fields', required: ['dataKey (or key)', 'payload', 'sourceUpdatedAt'] }, 400);
        const serialized = JSON.stringify(payload);
        if (serialized.length > 900000) return json({ error: 'payload_too_large' }, 413);
        const previous = await env.db.prepare('SELECT payload, competition_id, source_updated_at FROM current_data WHERE data_type = ? AND data_key = ?').bind(dataType, dataKey).first();
        if (previous && Date.parse(previous.source_updated_at) > Date.parse(sourceUpdatedAt)) return json({ ok: true, ignored: true, reason: 'older_version', currentSourceUpdatedAt: previous.source_updated_at });
        if (previous && previous.payload === serialized && previous.competition_id === competitionId) return json({ ok: true, unchanged: true, dataType, dataKey });
        const now = new Date().toISOString();
        const upsertCurrent = env.db.prepare(
          'INSERT INTO current_data (data_type, data_key, competition_id, payload, source_updated_at, stored_at) VALUES (?, ?, ?, ?, ?, ?) ON CONFLICT(data_type, data_key) DO UPDATE SET competition_id=excluded.competition_id, payload=excluded.payload, source_updated_at=excluded.source_updated_at, stored_at=excluded.stored_at WHERE excluded.source_updated_at >= current_data.source_updated_at'
        ).bind(dataType, dataKey, competitionId, serialized, sourceUpdatedAt, now);

        if (previous) {
          // Keep exactly one backup per data key: replace the older backup
          // with the current version before updating current_data.
          await env.db.batch([
            env.db.prepare('DELETE FROM data_history WHERE data_type = ? AND data_key = ?')
              .bind(dataType, dataKey),
            env.db.prepare('INSERT INTO data_history (data_type, data_key, competition_id, payload, source_updated_at, stored_at) VALUES (?, ?, ?, ?, ?, ?)')
              .bind(dataType, dataKey, previous.competition_id, previous.payload, previous.source_updated_at, now),
            upsertCurrent,
          ]);
        } else {
          // First insert has no previous version to back up.
          await upsertCurrent.run();
        }
        return json({ ok: true, stored: true, dataType, dataKey, sourceUpdatedAt });
      }

      if (url.pathname === '/internal/v1/validate' && request.method === 'POST') {
        if (!isAuthorized(request, env)) return json({ error: 'unauthorized' }, 401);
        let body;
        try { body = await request.json(); } catch { return json({ error: 'invalid_json' }, 400); }
        const items = Array.isArray(body?.items) ? body.items : [];
        if (items.length < 1 || items.length > 500) {
          return json({ error: 'invalid_items', required: '1..500 items' }, 400);
        }
        const seen = new Set();
        const unique = [];
        for (const item of items) {
          const dataType = typeof item?.dataType === 'string' ? item.dataType.trim() : '';
          const dataKey = typeof item?.dataKey === 'string' ? item.dataKey.trim() : '';
          const key = `${dataType}|${dataKey}`;
          if (!dataType || !dataKey || seen.has(key)) continue;
          seen.add(key);
          unique.push([dataType, dataKey]);
        }
        if (!unique.length) return json({ error: 'no_valid_items' }, 400);
        const validatedAt = new Date().toISOString();
        const statements = unique.map(([dataType, dataKey]) =>
          env.db.prepare('UPDATE current_data SET validated_at = ? WHERE data_type = ? AND data_key = ?')
            .bind(validatedAt, dataType, dataKey)
        );
        const results = await env.db.batch(statements);
        const updated = results.reduce((sum, result) => sum + Number(result.meta?.changes || 0), 0);
        return json({ ok: true, validatedAt, requested: unique.length, updated });
      }

      if (url.pathname === '/internal/v1/sync-heartbeat' && request.method === 'POST') {
        if (!isAuthorized(request, env)) return json({ error: 'unauthorized' }, 401);
        let body;
        try { body = await request.json(); } catch { return json({ error: 'invalid_json' }, 400); }
        const runId = String(body?.runId || '').trim();
        const progressAt = validTimestamp(body?.progressAt) ? body.progressAt : new Date().toISOString();
        const status = ['running', 'completed', 'error'].includes(body?.status) ? body.status : 'running';
        const stage = typeof body?.stage === 'string' ? body.stage.slice(0, 200) : '';
        if (!runId) return json({ error: 'required_fields', required: ['runId'] }, 400);
        await env.db.prepare(`INSERT INTO sync_heartbeats (run_id, started_at, last_progress_at, status, stage)
          VALUES (?, ?, ?, ?, ?)
          ON CONFLICT(run_id) DO UPDATE SET last_progress_at=excluded.last_progress_at,
          status=excluded.status, stage=excluded.stage`).bind(runId, progressAt, progressAt, status, stage).run();
        return json({ ok: true, runId, status, progressAt });
      }

      if (url.pathname === '/internal/v1/sync-run' && request.method === 'POST') {
        if (!isAuthorized(request, env)) return json({ error: 'unauthorized' }, 401);
        let body;
        try { body = await request.json(); } catch { return json({ error: 'invalid_json' }, 400); }
        if (!validTimestamp(body?.startedAt) || !['running', 'ok', 'partial', 'error'].includes(body?.status)) return json({ error: 'invalid_sync_run', required: ['startedAt', 'status'] }, 400);
        const result = await env.db.prepare('INSERT INTO sync_runs (started_at, finished_at, status, records_read, records_created, records_updated, errors) VALUES (?, ?, ?, ?, ?, ?, ?)').bind(
          body.startedAt, validTimestamp(body.finishedAt) ? body.finishedAt : null, body.status,
          Number.isInteger(body.recordsRead) ? body.recordsRead : 0,
          Number.isInteger(body.recordsCreated) ? body.recordsCreated : 0,
          Number.isInteger(body.recordsUpdated) ? body.recordsUpdated : 0,
          typeof body.errors === 'string' ? body.errors.slice(0, 10000) : '',
        ).run();
        return json({ ok: true, id: result.meta?.last_row_id ?? null });
      }
      return json({ error: 'not_found' }, 404);
    } catch (error) {
      return json({ error: 'internal_error', message: String(error?.message || error) }, 500);
    }
  },
};
