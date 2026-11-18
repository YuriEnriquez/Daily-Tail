ALTER TABLE user_profiles ADD COLUMN photo_data TEXT;

CREATE TABLE IF NOT EXISTS user_pets (
  firebase_uid TEXT NOT NULL,
  pet_id TEXT NOT NULL,
  name TEXT NOT NULL,
  type TEXT NOT NULL,
  breed TEXT NOT NULL,
  birthday TEXT,
  age_years INTEGER,
  profile_photo TEXT,
  cover_photo TEXT,
  bio TEXT NOT NULL DEFAULT '',
  avatar INTEGER NOT NULL DEFAULT 0,
  updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (firebase_uid, pet_id)
);
CREATE INDEX IF NOT EXISTS user_pets_uid_idx ON user_pets(firebase_uid);

CREATE TABLE IF NOT EXISTS user_reminders (
  firebase_uid TEXT NOT NULL,
  reminder_id TEXT NOT NULL,
  kind TEXT NOT NULL,
  title TEXT NOT NULL,
  pet_name TEXT NOT NULL DEFAULT '',
  due_at TEXT NOT NULL,
  repeat_days INTEGER NOT NULL DEFAULT 0,
  alarm INTEGER NOT NULL DEFAULT 1,
  notes TEXT NOT NULL DEFAULT '',
  last_done TEXT,
  updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (firebase_uid, reminder_id)
);
CREATE INDEX IF NOT EXISTS user_reminders_uid_due_idx ON user_reminders(firebase_uid, due_at);

CREATE TABLE IF NOT EXISTS user_calendar_events (
  firebase_uid TEXT NOT NULL,
  event_id TEXT NOT NULL,
  event_date TEXT NOT NULL,
  title TEXT NOT NULL,
  kind TEXT NOT NULL,
  event_time TEXT NOT NULL DEFAULT '',
  pet_name TEXT,
  updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (firebase_uid, event_id)
);
CREATE INDEX IF NOT EXISTS user_calendar_events_uid_date_idx ON user_calendar_events(firebase_uid, event_date);

CREATE TABLE IF NOT EXISTS user_reminder_preferences (
  firebase_uid TEXT PRIMARY KEY NOT NULL,
  appointments INTEGER NOT NULL DEFAULT 1,
  activities INTEGER NOT NULL DEFAULT 1,
  birthdays INTEGER NOT NULL DEFAULT 1,
  updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);
