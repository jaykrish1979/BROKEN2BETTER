# JASP PostgreSQL schema

Currency is **INR**. Phase 1 users: **Jayan** and **Shinoj**. OTP is skipped.

Local/dev storage is enough. DigitalOcean Spaces stays a stub (`SpacesObjectStorage`) until `STORAGE_BACKEND=spaces`.

## Apply

```bash
docker compose up -d postgres   # empty volume runs sql/001 + 002 + 003
cd apps/api && cp .env.example .env && npm install && npm run migration:run && npm run seed
```

## Tables

| table | purpose |
| --- | --- |
| `users` | Gmail + BCrypt `password_hash` + BCrypt `pin_hash`, optional `google_sub`. Stable UUIDs for Jayan/Shinoj. |
| `profiles` | Locale `en-IN`, currency `INR`, theme, timezone `Asia/Calcutta`. |
| `refresh_tokens` | SHA-256 of refresh token, expiry, revoke. |
| `categories` | System catalog + per-user custom. |
| `payment_methods` | System catalog (UPI, cash, cards, net banking) + custom. |
| `trips` / `trip_members` | Shared trip groups. |
| `expenses` | Personal (`owner_id` only) or shared. Optional `title`, mileage `distance_km` × `rate_inr_per_km`. `necessity` necessary/optional/luxury. |
| `expense_participants` | Split lines (equal / percentage / custom / shares). |
| `settlements` | Recorded paybacks. Suggested nets are computed, not stored. |
| `budgets` | Monthly overall or per-category. `visibility` personal (private) or shared (Roavan). 80%/100% flags in-app. |
| `recurring_expenses` | Templates; `POST /v1/recurring/:id/generate` materializes an expense. Shared templates are visible to both partners. |
| `monthly_reports` | Closeable personal (private) or Roavan (shared) period summaries. |
| `notifications` | In-app (push later). |
| `attachments` | Receipt files. `storage_backend` `local` or `spaces`. |
| `receipt_ocr_results` | ML Kit / future cloud parse. |
| `audit_logs` | Create/update/delete trail. |

### Phase 1 users

| id | email | password (after seed) | PIN (after seed) |
| --- | --- | --- | --- |
| `11111111-1111-4111-8111-111111111111` | jayan@jasp.local | `SEED_PASSWORD` (default `JaspPhase1!`) | `SEED_JAYAN_PIN` (default `2468`) |
| `22222222-2222-4222-8222-222222222222` | shinoj@jasp.local | same | `SEED_SHINOJ_PIN` (default `1357`) |

New members register with a Gmail address used as username only (nothing is emailed) and a unique PIN. Password is optional. App login is PIN-only (`POST /v1/auth/pin-login`). Dummy expenses are **not** seeded unless `FORCE_DEMO_SEED=1`.

## Super-admin

Jayan and Shinoj are equal partner super-admins. `/v1/admin/*` is guarded by `SuperAdminGuard`.

The shared household group is **Roavan**. Admin expense lists return **shared/Roavan rows only** — never personal lines, including either partner’s own.

Each person sees only their own personal expenses. Both see Roavan totals, each person’s share, who paid, and who owes whom.

## Isolation

Application queries:

- Personal expenses: `visibility = 'personal' AND owner_id = current user`
- Shared: row exists in `expense_participants` for the current user
- Super-admin shared: all shared rows (participant check skipped)

Postgres RLS (`003_rls.sql`) is defense in depth. Table owner `jasp` bypasses RLS (no `FORCE`). Connect as `jasp_app` / `jasp_app` to enforce policies. Per-request:

```sql
SELECT set_config('jasp.user_id', '<uuid>', true);
```

Helper: `withUserRls(dataSource, userId, fn)` in `rls.context.ts`.

## Settlements

`net[user] = merchant payments − own shares + paybacks sent − paybacks received`.

Positive net means others owe that user. `simplifyDebts` produces suggested transfers.

## Spaces later

1. Set `STORAGE_BACKEND=spaces` and Spaces env vars.
2. Implement `SpacesObjectStorage.put()`.
3. Keep `storage_key` as the object key; no table change.
