-- Row Level Security as defense in depth. Application services still filter by
-- owner / participant. Table owner `jasp` bypasses RLS (no FORCE) so migrations
-- and seed keep working. Connect as `jasp_app` to enforce policies.
--
-- Per request (inside a transaction):
--   SELECT set_config('jasp.user_id', '<uuid>', true);

CREATE OR REPLACE FUNCTION jasp_current_user_id() RETURNS uuid
LANGUAGE plpgsql STABLE AS $$
BEGIN
    RETURN NULLIF(current_setting('jasp.user_id', true), '')::uuid;
EXCEPTION WHEN OTHERS THEN
    RETURN NULL;
END;
$$;

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'jasp_app') THEN
        CREATE ROLE jasp_app LOGIN PASSWORD 'jasp_app';
    END IF;
END $$;

DO $$
BEGIN
    EXECUTE format('GRANT CONNECT ON DATABASE %I TO jasp_app', current_database());
EXCEPTION WHEN OTHERS THEN
    NULL;
END $$;
GRANT USAGE ON SCHEMA public TO jasp_app;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO jasp_app;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO jasp_app;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO jasp_app;

ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE refresh_tokens ENABLE ROW LEVEL SECURITY;
ALTER TABLE categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE payment_methods ENABLE ROW LEVEL SECURITY;
ALTER TABLE trips ENABLE ROW LEVEL SECURITY;
ALTER TABLE trip_members ENABLE ROW LEVEL SECURITY;
ALTER TABLE expenses ENABLE ROW LEVEL SECURITY;
ALTER TABLE expense_participants ENABLE ROW LEVEL SECURITY;
ALTER TABLE settlements ENABLE ROW LEVEL SECURITY;
ALTER TABLE budgets ENABLE ROW LEVEL SECURITY;
ALTER TABLE recurring_expenses ENABLE ROW LEVEL SECURITY;
ALTER TABLE notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE attachments ENABLE ROW LEVEL SECURITY;
ALTER TABLE receipt_ocr_results ENABLE ROW LEVEL SECURITY;
ALTER TABLE audit_logs ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS profiles_self ON profiles;
CREATE POLICY profiles_self ON profiles
    USING (user_id = jasp_current_user_id())
    WITH CHECK (user_id = jasp_current_user_id());

DROP POLICY IF EXISTS refresh_tokens_self ON refresh_tokens;
CREATE POLICY refresh_tokens_self ON refresh_tokens
    USING (user_id = jasp_current_user_id())
    WITH CHECK (user_id = jasp_current_user_id());

DROP POLICY IF EXISTS categories_visible ON categories;
CREATE POLICY categories_visible ON categories
    FOR SELECT USING (is_system OR owner_id = jasp_current_user_id());
DROP POLICY IF EXISTS categories_write ON categories;
CREATE POLICY categories_write ON categories
    FOR ALL USING (owner_id = jasp_current_user_id() AND NOT is_system)
    WITH CHECK (owner_id = jasp_current_user_id() AND NOT is_system);

DROP POLICY IF EXISTS payment_methods_visible ON payment_methods;
CREATE POLICY payment_methods_visible ON payment_methods
    FOR SELECT USING (is_system OR owner_id = jasp_current_user_id());
DROP POLICY IF EXISTS payment_methods_write ON payment_methods;
CREATE POLICY payment_methods_write ON payment_methods
    FOR ALL USING (owner_id = jasp_current_user_id() AND NOT is_system)
    WITH CHECK (owner_id = jasp_current_user_id() AND NOT is_system);

DROP POLICY IF EXISTS trips_member ON trips;
CREATE POLICY trips_member ON trips
    USING (
        owner_id = jasp_current_user_id()
        OR EXISTS (
            SELECT 1 FROM trip_members tm
            WHERE tm.trip_id = trips.id AND tm.user_id = jasp_current_user_id()
        )
    )
    WITH CHECK (owner_id = jasp_current_user_id());

DROP POLICY IF EXISTS trip_members_visible ON trip_members;
CREATE POLICY trip_members_visible ON trip_members
    USING (
        user_id = jasp_current_user_id()
        OR EXISTS (
            SELECT 1 FROM trip_members tm
            WHERE tm.trip_id = trip_members.trip_id AND tm.user_id = jasp_current_user_id()
        )
    );

DROP POLICY IF EXISTS expenses_isolation ON expenses;
CREATE POLICY expenses_isolation ON expenses
    USING (
        CASE
            WHEN visibility = 'personal' THEN owner_id = jasp_current_user_id()
            WHEN visibility = 'shared' THEN EXISTS (
                SELECT 1 FROM expense_participants ep
                WHERE ep.expense_id = expenses.id
                  AND ep.user_id = jasp_current_user_id()
            )
            ELSE false
        END
    )
    WITH CHECK (owner_id = jasp_current_user_id());

DROP POLICY IF EXISTS expense_participants_visible ON expense_participants;
CREATE POLICY expense_participants_visible ON expense_participants
    USING (
        user_id = jasp_current_user_id()
        OR EXISTS (
            SELECT 1 FROM expense_participants ep
            WHERE ep.expense_id = expense_participants.expense_id
              AND ep.user_id = jasp_current_user_id()
        )
        OR EXISTS (
            SELECT 1 FROM expenses e
            WHERE e.id = expense_participants.expense_id
              AND e.owner_id = jasp_current_user_id()
        )
    );

DROP POLICY IF EXISTS settlements_party ON settlements;
CREATE POLICY settlements_party ON settlements
    USING (
        from_user_id = jasp_current_user_id()
        OR to_user_id = jasp_current_user_id()
        OR created_by = jasp_current_user_id()
    )
    WITH CHECK (
        from_user_id = jasp_current_user_id()
        OR to_user_id = jasp_current_user_id()
        OR created_by = jasp_current_user_id()
    );

DROP POLICY IF EXISTS budgets_owner ON budgets;
CREATE POLICY budgets_owner ON budgets
    USING (owner_id = jasp_current_user_id())
    WITH CHECK (owner_id = jasp_current_user_id());

DROP POLICY IF EXISTS recurring_owner ON recurring_expenses;
CREATE POLICY recurring_owner ON recurring_expenses
    USING (owner_id = jasp_current_user_id())
    WITH CHECK (owner_id = jasp_current_user_id());

DROP POLICY IF EXISTS notifications_owner ON notifications;
CREATE POLICY notifications_owner ON notifications
    USING (user_id = jasp_current_user_id())
    WITH CHECK (user_id = jasp_current_user_id());

DROP POLICY IF EXISTS attachments_owner ON attachments;
CREATE POLICY attachments_owner ON attachments
    USING (owner_id = jasp_current_user_id())
    WITH CHECK (owner_id = jasp_current_user_id());

DROP POLICY IF EXISTS ocr_via_attachment ON receipt_ocr_results;
CREATE POLICY ocr_via_attachment ON receipt_ocr_results
    USING (
        EXISTS (
            SELECT 1 FROM attachments a
            WHERE a.id = receipt_ocr_results.attachment_id
              AND a.owner_id = jasp_current_user_id()
        )
    )
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM attachments a
            WHERE a.id = receipt_ocr_results.attachment_id
              AND a.owner_id = jasp_current_user_id()
        )
    );

DROP POLICY IF EXISTS audit_actor ON audit_logs;
CREATE POLICY audit_actor ON audit_logs
    FOR SELECT USING (actor_id = jasp_current_user_id());
DROP POLICY IF EXISTS audit_insert ON audit_logs;
CREATE POLICY audit_insert ON audit_logs
    FOR INSERT WITH CHECK (
        actor_id IS NULL OR actor_id = jasp_current_user_id()
    );
