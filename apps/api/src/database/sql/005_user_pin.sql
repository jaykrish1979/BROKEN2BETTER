-- Member-chosen login PIN (BCrypt). Password remains for PWA / recovery.
ALTER TABLE users ADD COLUMN IF NOT EXISTS pin_hash TEXT;
