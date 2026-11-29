CREATE TABLE IF NOT EXISTS portal_accounts (
  firebase_uid TEXT PRIMARY KEY NOT NULL,
  email TEXT NOT NULL,
  display_name TEXT NOT NULL DEFAULT '',
  role TEXT NOT NULL CHECK (role IN ('admin', 'seller')),
  shop_id TEXT,
  status TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'pending', 'suspended')),
  last_login_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS portal_accounts_role_idx
  ON portal_accounts(role, status);

CREATE TABLE IF NOT EXISTS portal_login_logs (
  log_id TEXT PRIMARY KEY NOT NULL,
  firebase_uid TEXT NOT NULL,
  email TEXT NOT NULL,
  role TEXT NOT NULL CHECK (role IN ('admin', 'seller')),
  portal TEXT NOT NULL CHECK (portal IN ('admin', 'seller')),
  user_agent TEXT NOT NULL DEFAULT '',
  logged_in_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS portal_login_logs_uid_idx
  ON portal_login_logs(firebase_uid, logged_in_at DESC);
