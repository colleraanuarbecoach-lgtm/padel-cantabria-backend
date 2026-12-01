-- Esquema compatible con las cuatro tablas creadas desde la consola D1.
-- IF NOT EXISTS permite aplicar esta migración sin borrar ni recrear tablas.
CREATE TABLE IF NOT EXISTS competitions (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  url TEXT NOT NULL,
  dates TEXT DEFAULT '',
  competition_type TEXT DEFAULT 'senior',
  season TEXT DEFAULT '',
  is_historical INTEGER DEFAULT 0,
  updated_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS current_data (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  data_type TEXT NOT NULL,
  data_key TEXT NOT NULL,
  competition_id TEXT,
  payload TEXT NOT NULL,
  source_updated_at TEXT NOT NULL,
  stored_at TEXT NOT NULL,
  UNIQUE(data_type, data_key)
);

CREATE TABLE IF NOT EXISTS data_history (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  data_type TEXT NOT NULL,
  data_key TEXT NOT NULL,
  competition_id TEXT,
  payload TEXT NOT NULL,
  source_updated_at TEXT NOT NULL,
  stored_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS sync_runs (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  started_at TEXT NOT NULL,
  finished_at TEXT,
  status TEXT NOT NULL,
  records_read INTEGER DEFAULT 0,
  records_created INTEGER DEFAULT 0,
  records_updated INTEGER DEFAULT 0,
  errors TEXT DEFAULT ''
);

CREATE INDEX IF NOT EXISTS idx_current_type ON current_data(data_type);
CREATE INDEX IF NOT EXISTS idx_current_competition ON current_data(competition_id);
CREATE INDEX IF NOT EXISTS idx_history_type_key ON data_history(data_type, data_key);
CREATE INDEX IF NOT EXISTS idx_history_date ON data_history(source_updated_at);
CREATE INDEX IF NOT EXISTS idx_history_competition ON data_history(competition_id);
CREATE INDEX IF NOT EXISTS idx_sync_started ON sync_runs(started_at);
CREATE INDEX IF NOT EXISTS idx_competitions_season ON competitions(season);
