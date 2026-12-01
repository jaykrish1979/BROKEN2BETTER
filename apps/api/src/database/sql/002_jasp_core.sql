-- JASP Phase 1 core schema. Extends 001_attachments.sql (users + attachments + OCR).
-- Applied on first docker compose (empty volume) and by TypeORM migration 1733060000000.

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- ---------------------------------------------------------------------------
-- Users / auth (keep Phase 1 UUIDs so attachments.owner_id FKs survive)
-- ---------------------------------------------------------------------------
ALTER TABLE users ADD COLUMN IF NOT EXISTS password_hash TEXT;
ALTER TABLE users ADD COLUMN IF NOT EXISTS google_sub TEXT;
ALTER TABLE users ADD COLUMN IF NOT EXISTS is_active BOOLEAN NOT NULL DEFAULT true;
ALTER TABLE users ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ NOT NULL DEFAULT now();

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint WHERE conname = 'users_google_sub_key'
    ) THEN
        ALTER TABLE users ADD CONSTRAINT users_google_sub_key UNIQUE (google_sub);
    END IF;
END $$;

CREATE TABLE IF NOT EXISTS profiles (
    user_id UUID PRIMARY KEY REFERENCES users (id) ON DELETE CASCADE,
    locale TEXT NOT NULL DEFAULT 'en-IN',
    currency TEXT NOT NULL DEFAULT 'INR',
    theme TEXT NOT NULL DEFAULT 'system'
        CHECK (theme IN ('light', 'dark', 'system')),
    timezone TEXT NOT NULL DEFAULT 'Asia/Calcutta',
    avatar_url TEXT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS refresh_tokens (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    token_hash TEXT NOT NULL,
    expires_at TIMESTAMPTZ NOT NULL,
    revoked_at TIMESTAMPTZ NULL,
    user_agent TEXT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS refresh_tokens_user_id_idx ON refresh_tokens (user_id);
CREATE INDEX IF NOT EXISTS refresh_tokens_token_hash_idx ON refresh_tokens (token_hash);

-- ---------------------------------------------------------------------------
-- Catalogs (system rows have owner_id NULL; custom rows belong to a user)
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS categories (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    owner_id UUID NULL REFERENCES users (id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    icon TEXT NULL,
    is_system BOOLEAN NOT NULL DEFAULT false,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX IF NOT EXISTS categories_system_name_idx
    ON categories (lower(name)) WHERE is_system;
CREATE UNIQUE INDEX IF NOT EXISTS categories_owner_name_idx
    ON categories (owner_id, lower(name)) WHERE owner_id IS NOT NULL;

CREATE TABLE IF NOT EXISTS payment_methods (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    owner_id UUID NULL REFERENCES users (id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    kind TEXT NOT NULL
        CHECK (kind IN ('upi', 'cash', 'credit_card', 'debit_card', 'net_banking', 'other')),
    is_system BOOLEAN NOT NULL DEFAULT false,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX IF NOT EXISTS payment_methods_system_name_idx
    ON payment_methods (lower(name)) WHERE is_system;
CREATE UNIQUE INDEX IF NOT EXISTS payment_methods_owner_name_idx
    ON payment_methods (owner_id, lower(name)) WHERE owner_id IS NOT NULL;

-- ---------------------------------------------------------------------------
-- Trips
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS trips (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    owner_id UUID NOT NULL REFERENCES users (id),
    name TEXT NOT NULL,
    place TEXT NULL,
    starts_on DATE NULL,
    ends_on DATE NULL,
    notes TEXT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    deleted_at TIMESTAMPTZ NULL
);
CREATE INDEX IF NOT EXISTS trips_owner_id_idx ON trips (owner_id);

CREATE TABLE IF NOT EXISTS trip_members (
    trip_id UUID NOT NULL REFERENCES trips (id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users (id),
    role TEXT NOT NULL DEFAULT 'member' CHECK (role IN ('owner', 'member')),
    joined_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (trip_id, user_id)
);
CREATE INDEX IF NOT EXISTS trip_members_user_id_idx ON trip_members (user_id);

-- ---------------------------------------------------------------------------
-- Expenses + splits
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS expenses (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    owner_id UUID NOT NULL REFERENCES users (id),
    paid_by_user_id UUID NOT NULL REFERENCES users (id),
    trip_id UUID NULL REFERENCES trips (id),
    category_id UUID NULL REFERENCES categories (id),
    payment_method_id UUID NULL REFERENCES payment_methods (id),
    visibility TEXT NOT NULL CHECK (visibility IN ('personal', 'shared')),
    split_method TEXT NOT NULL DEFAULT 'equal'
        CHECK (split_method IN ('equal', 'percentage', 'custom', 'shares')),
    necessity TEXT NOT NULL DEFAULT 'necessary'
        CHECK (necessity IN ('necessary', 'optional', 'luxury')),
    amount_inr NUMERIC(14, 2) NOT NULL CHECK (amount_inr > 0),
    currency TEXT NOT NULL DEFAULT 'INR',
    merchant TEXT NULL,
    note TEXT NULL,
    occurred_on DATE NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    deleted_at TIMESTAMPTZ NULL
);
CREATE INDEX IF NOT EXISTS expenses_owner_id_idx ON expenses (owner_id);
CREATE INDEX IF NOT EXISTS expenses_paid_by_idx ON expenses (paid_by_user_id);
CREATE INDEX IF NOT EXISTS expenses_occurred_on_idx ON expenses (occurred_on);
CREATE INDEX IF NOT EXISTS expenses_trip_id_idx ON expenses (trip_id);
CREATE INDEX IF NOT EXISTS expenses_category_id_idx ON expenses (category_id);
CREATE INDEX IF NOT EXISTS expenses_visibility_idx ON expenses (visibility);
CREATE INDEX IF NOT EXISTS expenses_merchant_idx ON expenses (lower(merchant));

CREATE TABLE IF NOT EXISTS expense_participants (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    expense_id UUID NOT NULL REFERENCES expenses (id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users (id),
    share_amount_inr NUMERIC(14, 2) NOT NULL,
    percentage NUMERIC(7, 4) NULL,
    shares NUMERIC(12, 4) NULL,
    UNIQUE (expense_id, user_id)
);
CREATE INDEX IF NOT EXISTS expense_participants_user_id_idx ON expense_participants (user_id);

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint WHERE conname = 'attachments_expense_id_fkey'
    ) THEN
        ALTER TABLE attachments
            ADD CONSTRAINT attachments_expense_id_fkey
            FOREIGN KEY (expense_id) REFERENCES expenses (id) ON DELETE SET NULL;
    END IF;
END $$;

-- ---------------------------------------------------------------------------
-- Settlements, budgets, recurring, notifications, audit
-- ---------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS settlements (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    from_user_id UUID NOT NULL REFERENCES users (id),
    to_user_id UUID NOT NULL REFERENCES users (id),
    amount_inr NUMERIC(14, 2) NOT NULL CHECK (amount_inr > 0),
    trip_id UUID NULL REFERENCES trips (id),
    note TEXT NULL,
    settled_on DATE NOT NULL DEFAULT CURRENT_DATE,
    created_by UUID NOT NULL REFERENCES users (id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CHECK (from_user_id <> to_user_id)
);
CREATE INDEX IF NOT EXISTS settlements_from_idx ON settlements (from_user_id);
CREATE INDEX IF NOT EXISTS settlements_to_idx ON settlements (to_user_id);
CREATE INDEX IF NOT EXISTS settlements_trip_idx ON settlements (trip_id);

CREATE TABLE IF NOT EXISTS budgets (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    owner_id UUID NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    category_id UUID NULL REFERENCES categories (id),
    year INT NOT NULL,
    month INT NOT NULL CHECK (month BETWEEN 1 AND 12),
    amount_inr NUMERIC(14, 2) NOT NULL CHECK (amount_inr >= 0),
    warn_at_percent INT NOT NULL DEFAULT 80 CHECK (warn_at_percent BETWEEN 1 AND 100),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX IF NOT EXISTS budgets_owner_category_month_idx
    ON budgets (owner_id, COALESCE(category_id, '00000000-0000-0000-0000-000000000000'), year, month);

CREATE TABLE IF NOT EXISTS recurring_expenses (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    owner_id UUID NOT NULL REFERENCES users (id),
    paid_by_user_id UUID NOT NULL REFERENCES users (id),
    category_id UUID NULL REFERENCES categories (id),
    payment_method_id UUID NULL REFERENCES payment_methods (id),
    visibility TEXT NOT NULL DEFAULT 'personal'
        CHECK (visibility IN ('personal', 'shared')),
    split_method TEXT NOT NULL DEFAULT 'equal'
        CHECK (split_method IN ('equal', 'percentage', 'custom', 'shares')),
    necessity TEXT NOT NULL DEFAULT 'necessary'
        CHECK (necessity IN ('necessary', 'optional', 'luxury')),
    amount_inr NUMERIC(14, 2) NOT NULL CHECK (amount_inr > 0),
    merchant TEXT NULL,
    note TEXT NULL,
    interval TEXT NOT NULL CHECK (interval IN ('daily', 'weekly', 'monthly', 'yearly')),
    next_run_on DATE NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT true,
    last_generated_on DATE NULL,
    participants JSONB NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS recurring_expenses_owner_id_idx ON recurring_expenses (owner_id);
CREATE INDEX IF NOT EXISTS recurring_expenses_next_run_idx ON recurring_expenses (next_run_on)
    WHERE is_active;

CREATE TABLE IF NOT EXISTS notifications (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    kind TEXT NOT NULL,
    title TEXT NOT NULL,
    body TEXT NOT NULL,
    payload JSONB NULL,
    read_at TIMESTAMPTZ NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS notifications_user_id_idx ON notifications (user_id, created_at DESC);

CREATE TABLE IF NOT EXISTS audit_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    actor_id UUID NULL REFERENCES users (id),
    action TEXT NOT NULL,
    entity_type TEXT NOT NULL,
    entity_id UUID NULL,
    metadata JSONB NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS audit_logs_actor_idx ON audit_logs (actor_id, created_at DESC);
CREATE INDEX IF NOT EXISTS audit_logs_entity_idx ON audit_logs (entity_type, entity_id);

-- ---------------------------------------------------------------------------
-- Catalogs + empty profiles for Phase 1 users
-- ---------------------------------------------------------------------------
INSERT INTO categories (id, owner_id, name, icon, is_system) VALUES
    ('33333333-3333-4333-8333-333333333331', NULL, 'Food', 'restaurant', true),
    ('33333333-3333-4333-8333-333333333332', NULL, 'Fuel', 'local_gas_station', true),
    ('33333333-3333-4333-8333-333333333333', NULL, 'Hotel', 'hotel', true),
    ('33333333-3333-4333-8333-333333333334', NULL, 'Travel', 'flight', true),
    ('33333333-3333-4333-8333-333333333335', NULL, 'Groceries', 'shopping_cart', true),
    ('33333333-3333-4333-8333-333333333336', NULL, 'Shopping', 'shopping_bag', true),
    ('33333333-3333-4333-8333-333333333337', NULL, 'Utilities', 'bolt', true),
    ('33333333-3333-4333-8333-333333333338', NULL, 'Entertainment', 'movie', true),
    ('33333333-3333-4333-8333-333333333339', NULL, 'Health', 'healing', true),
    ('33333333-3333-4333-8333-333333333330', NULL, 'Other', 'more_horiz', true)
ON CONFLICT (id) DO NOTHING;

INSERT INTO payment_methods (id, owner_id, name, kind, is_system) VALUES
    ('44444444-4444-4444-8444-444444444441', NULL, 'UPI', 'upi', true),
    ('44444444-4444-4444-8444-444444444442', NULL, 'Cash', 'cash', true),
    ('44444444-4444-4444-8444-444444444443', NULL, 'Credit card', 'credit_card', true),
    ('44444444-4444-4444-8444-444444444444', NULL, 'Debit card', 'debit_card', true),
    ('44444444-4444-4444-8444-444444444445', NULL, 'Net banking', 'net_banking', true)
ON CONFLICT (id) DO NOTHING;

INSERT INTO profiles (user_id, locale, currency, theme, timezone)
SELECT id, 'en-IN', 'INR', 'system', 'Asia/Calcutta' FROM users
ON CONFLICT (user_id) DO NOTHING;
