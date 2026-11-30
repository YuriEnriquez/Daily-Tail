-- Driver accounts are a separate operational roster linked to Firebase Auth.
-- Passwords are intentionally never stored in D1; authentication stays in Firebase.
CREATE TABLE IF NOT EXISTS delivery_drivers (
  firebase_uid TEXT PRIMARY KEY NOT NULL,
  email TEXT NOT NULL,
  display_name TEXT NOT NULL,
  photo_url TEXT NOT NULL DEFAULT '',
  status TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'inactive')),
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE UNIQUE INDEX IF NOT EXISTS delivery_drivers_email_idx
  ON delivery_drivers(email COLLATE NOCASE);

CREATE INDEX IF NOT EXISTS delivery_drivers_status_name_idx
  ON delivery_drivers(status, display_name COLLATE NOCASE);
