# JASP (Joint And Shared Payments)

Android-first Flutter + **NestJS** + **PostgreSQL** expense app. Phase 1 users: **Jayan** and **Shinoj**. Currency: **INR**. OTP is skipped.

This repository also still has unrelated billing CSVs / HTML at the root.

```
apps/mobile   Flutter Android app (Material 3, JWT client, OCR prefill)
apps/api      NestJS REST: auth, expenses, splits, settlements, budgets, recurring, insights, OCR, super-admin
apps/web      Super-admin PWA (Material 3, installable). Roavan shared group only
testdata/     Shared INR receipt fixtures
```

## Run the Android app

```bash
cd apps/mobile
flutter pub get
flutter test
flutter run    # Android device / Play emulator
```

If `android/` is missing: `bash apps/mobile/tool/bootstrap_android.sh`.

Default API URL is `https://jasp.roavan.in/v1` (change in Settings). Login uses JWT (`POST /v1/auth/login`) with seed accounts `jayan@jasp.local` / `JaspPhase1!` (or `shinoj@jasp.local`). If the API is down, the app falls back to on-device demo data with `jayan@jasp.local` / `jasp123`.

Full screen list and OCR notes: [apps/mobile/README.md](apps/mobile/README.md).

## Receipt OCR (chosen approach)

**On-device Google ML Kit text recognition** via `google_mlkit_text_recognition`.

Why:

- No paid cloud Vision / Textract bill for Phase 1
- Works offline after the Latin model is available (Play services on the device)
- Fits Android-first

The Flutter `OcrEngine` interface is the swap point. Default: `MlKitOcrEngine`. Later: `CloudOcrEngine` → `POST /v1/ocr/cloud` (currently **501**). Nest can also re-parse `rawText` with the same INR heuristics (`reparse: true`).

Storage is **local disk** (`apps/api/uploads`). DigitalOcean Spaces is stubbed (`SpacesObjectStorage`); no Spaces credentials required.

## Super-admin PWA

Installable console for **Jayan** and **Shinoj** (equal partner super-admins). It manages users, catalogs, budgets, settlements, settings, and **Roavan** (shared) expenses.

Personal expenses stay private to each owner. The admin UI never lists personal lines. Roavan expenses show totals, each person’s share, who paid, and who owes whom.

```bash
docker compose up -d postgres
cd apps/api && cp .env.example .env && npm install && npm run migration:run && npm run seed && npm run start:dev
# other terminal
cd apps/web && npm install && npm test && npm run dev
```

Open http://127.0.0.1:5173 and sign in as `jayan@jasp.local` or `shinoj@jasp.local` / `JaspPhase1!`. Vite proxies `/v1` to the local API. Against the deployed API: `VITE_API_BASE=https://jasp.roavan.in/v1 npm run dev`.

Whole stack including the PWA on port 4173: `docker compose up --build`.

Details: [apps/web/README.md](apps/web/README.md).

## How to run the API

```bash
docker compose up -d postgres
cd apps/api
cp .env.example .env
npm install
npm test
npm run migration:run
npm run seed
npm run start:dev
```

Or the whole stack:

```bash
docker compose up --build
```

- Health: http://localhost:3000/v1/health
- OpenAPI UI: http://localhost:3000/v1/docs
- OpenAPI JSON: http://localhost:3000/v1/docs-json

`npm run seed` upserts Jayan and Shinoj only. Demo merchants (Local tiffin, Saffron Kitchen, Baga Inn, HP Petrol Pump) stay off unless you set `SEED_DEMO=1`. The API image bakes `SKIP_DEMO_SEED=1` so a container restart cannot restore dummy rows.

Seed logins (password from `SEED_PASSWORD`, default **`JaspPhase1!`**):

| Person | email |
| --- | --- |
| Jayan | `jayan@jasp.local` |
| Shinoj | `shinoj@jasp.local` |

```bash
curl -s -X POST localhost:3000/v1/auth/login \
  -H 'Content-Type: application/json' \
  -d '{"email":"jayan@jasp.local","password":"JaspPhase1!"}'
```

Use `Authorization: Bearer <accessToken>` on later calls. The Flutter client also sends `X-User-Id` (Jayan / Shinoj UUIDs) so OCR attachment routes keep working.

Google Sign-In is **stubbed** (`POST /v1/auth/google` → 501). OTP is not implemented.

## API surface

| Area | Routes |
| --- | --- |
| Auth | `POST /v1/auth/register` `login` `refresh` `logout` `google` · `GET /v1/auth/me` |
| Users | `GET/PATCH /v1/users/me` · `GET /v1/users` |
| Super-admin | `/v1/admin/*` (Jayan only). Expenses are **Roavan/shared only** — no personal lines |
| Catalogs | `/v1/categories` · `/v1/payment-methods` |
| Expenses | CRUD + search/filters on `GET /v1/expenses` |
| Splits | `equal` `percentage` `custom` `shares` |
| Trips | `/v1/trips` + members |
| Settlements | `/v1/settlements` `summary` `suggested` `POST /v1/settlements/settle-up` |
| Budgets | `/v1/budgets` + `/:id/status` (80%/100% flags) |
| Recurring | `/v1/recurring` `/:id/generate` `run-due` |
| Insights | `/v1/insights/dashboard?range=today\|month\|year` + by category/payment/necessity/month/merchants |
| Reports | `GET /v1/reports/monthly?year=&month=` · `POST /v1/reports/monthly/close` |
| Search | `GET /v1/search?q=` |
| Export | `GET /v1/exports/expenses.pdf` · `GET /v1/exports/trips/:id/pdf` |
| OCR | `POST /v1/attachments` · `POST /v1/attachments/:id/ocr` · `POST /v1/ocr/cloud` (501) |
| Notifications | `/v1/notifications` |

Personal expenses are private to `owner_id`. Shared expenses are visible to `expense_participants`. Postgres RLS is in `apps/api/src/database/sql/003_rls.sql`.

Schema notes: `apps/api/src/database/SCHEMA.md`.

## Run OCR on Android

Needs the Flutter SDK. From `apps/mobile`:

```bash
flutter pub get
flutter test
flutter run
```

If `android/` is missing: `bash apps/mobile/tool/bootstrap_android.sh`.

Permissions: `CAMERA`, `READ_MEDIA_IMAGES` (and `READ_EXTERNAL_STORAGE` maxSdk 32). Details: `apps/mobile/android_setup/README.md`.

How to test:

1. Physical Android device or emulator **with Google Play** (ML Kit unbundled model).
2. Open Scan bill → camera (focus / torch / crop / retake) or Gallery → review raw OCR + mapped fields → confirm merchant / amount / date. UPI screenshots (GPay, PhonePe, Paytm) work the same way.
3. Optional: with the deployed API, default is `https://jasp.roavan.in/v1`. Local Nest on an emulator is `http://10.0.2.2:3000/v1`. Post metadata + OCR.
4. Parser-only (no device): `flutter test` uses `testdata/receipts`.

## Swap to cloud OCR later

1. Implement `POST /v1/ocr/cloud` (Vision or Textract) instead of the 501 stub.
2. In Flutter, construct `CloudOcrEngine(api)` instead of `MlKitOcrEngine()`.
3. Store `engine: cloud_vision` or `textract` on `receipt_ocr_results`.
4. Optionally set `STORAGE_BACKEND=spaces` and implement `SpacesObjectStorage`.

No table changes required.
