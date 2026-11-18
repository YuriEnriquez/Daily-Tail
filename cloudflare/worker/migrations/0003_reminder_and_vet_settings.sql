ALTER TABLE user_reminders ADD COLUMN repeat_minutes INTEGER NOT NULL DEFAULT 0;
UPDATE user_reminders SET repeat_minutes = repeat_days * 1440 WHERE repeat_days > 0;
ALTER TABLE user_reminders ADD COLUMN reminder_mode TEXT NOT NULL DEFAULT 'alarm';
ALTER TABLE user_reminders ADD COLUMN sound_name TEXT NOT NULL DEFAULT 'default';
ALTER TABLE user_reminders ADD COLUMN volume_level TEXT NOT NULL DEFAULT 'normal';
ALTER TABLE user_reminder_preferences ADD COLUMN trusted_vet_name TEXT NOT NULL DEFAULT '';
ALTER TABLE user_reminder_preferences ADD COLUMN trusted_vet_phone TEXT NOT NULL DEFAULT '';
