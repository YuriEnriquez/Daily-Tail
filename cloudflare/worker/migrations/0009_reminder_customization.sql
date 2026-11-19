ALTER TABLE user_reminder_preferences
  ADD COLUMN default_reminder_mode TEXT NOT NULL DEFAULT 'alarm';
ALTER TABLE user_reminder_preferences
  ADD COLUMN default_alert_volume TEXT NOT NULL DEFAULT 'normal';
ALTER TABLE user_reminder_preferences
  ADD COLUMN default_alert_sound TEXT NOT NULL DEFAULT 'default';
