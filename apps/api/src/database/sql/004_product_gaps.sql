-- Partner-product extras: mileage, Roavan vs personal budgets, closeable monthly reports.
-- Applied by TypeORM migration 1733070000000.

ALTER TABLE expenses ADD COLUMN IF NOT EXISTS title TEXT NULL;
ALTER TABLE expenses ADD COLUMN IF NOT EXISTS distance_km NUMERIC(10, 2) NULL;
ALTER TABLE expenses ADD COLUMN IF NOT EXISTS rate_inr_per_km NUMERIC(10, 2) NULL;

ALTER TABLE budgets ADD COLUMN IF NOT EXISTS visibility TEXT NOT NULL DEFAULT 'personal';

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint WHERE conname = 'budgets_visibility_check'
    ) THEN
        ALTER TABLE budgets
            ADD CONSTRAINT budgets_visibility_check
            CHECK (visibility IN ('personal', 'shared'));
    END IF;
END $$;

DROP INDEX IF EXISTS budgets_owner_category_month_idx;
CREATE UNIQUE INDEX IF NOT EXISTS budgets_personal_month_idx
    ON budgets (owner_id, COALESCE(category_id, '00000000-0000-0000-0000-000000000000'), year, month)
    WHERE visibility = 'personal';
CREATE UNIQUE INDEX IF NOT EXISTS budgets_shared_month_idx
    ON budgets (COALESCE(category_id, '00000000-0000-0000-0000-000000000000'), year, month)
    WHERE visibility = 'shared';

INSERT INTO categories (id, owner_id, name, icon, is_system) VALUES
    ('33333333-3333-4333-8333-33333333333a', NULL, 'Mileage', 'directions_car', true),
    ('33333333-3333-4333-8333-33333333333b', NULL, 'Rent', 'home', true),
    ('33333333-3333-4333-8333-33333333333c', NULL, 'Internet', 'wifi', true)
ON CONFLICT (id) DO NOTHING;

CREATE TABLE IF NOT EXISTS monthly_reports (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    visibility TEXT NOT NULL CHECK (visibility IN ('personal', 'shared')),
    owner_id UUID NULL REFERENCES users (id) ON DELETE CASCADE,
    year INT NOT NULL,
    month INT NOT NULL CHECK (month BETWEEN 1 AND 12),
    status TEXT NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'closed')),
    snapshot JSONB NOT NULL DEFAULT '{}'::jsonb,
    closed_at TIMESTAMPTZ NULL,
    closed_by UUID NULL REFERENCES users (id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CHECK (
        (visibility = 'personal' AND owner_id IS NOT NULL)
        OR (visibility = 'shared' AND owner_id IS NULL)
    )
);
CREATE UNIQUE INDEX IF NOT EXISTS monthly_reports_personal_idx
    ON monthly_reports (owner_id, year, month)
    WHERE visibility = 'personal';
CREATE UNIQUE INDEX IF NOT EXISTS monthly_reports_shared_idx
    ON monthly_reports (year, month)
    WHERE visibility = 'shared';

ALTER TABLE monthly_reports ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS monthly_reports_visible ON monthly_reports;
CREATE POLICY monthly_reports_visible ON monthly_reports
    USING (
        (visibility = 'personal' AND owner_id = jasp_current_user_id())
        OR visibility = 'shared'
    )
    WITH CHECK (
        (visibility = 'personal' AND owner_id = jasp_current_user_id())
        OR visibility = 'shared'
    );

DROP POLICY IF EXISTS budgets_owner ON budgets;
CREATE POLICY budgets_owner ON budgets
    USING (
        (visibility = 'personal' AND owner_id = jasp_current_user_id())
        OR visibility = 'shared'
    )
    WITH CHECK (
        (visibility = 'personal' AND owner_id = jasp_current_user_id())
        OR visibility = 'shared'
    );

DROP POLICY IF EXISTS recurring_owner ON recurring_expenses;
CREATE POLICY recurring_owner ON recurring_expenses
    USING (
        owner_id = jasp_current_user_id()
        OR visibility = 'shared'
    )
    WITH CHECK (
        owner_id = jasp_current_user_id()
        OR visibility = 'shared'
    );

GRANT SELECT, INSERT, UPDATE, DELETE ON monthly_reports TO jasp_app;
