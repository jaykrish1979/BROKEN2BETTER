# JASP mobile (Android)

Material 3 Flutter client for **Joint And Shared Payments**. Extends the OCR slice (on-device ML Kit) with the full Phase 1 screen set and a Nest `/v1` JWT client.

Personal expenses stay owner-private. Shared expenses, splits, and settlements are visible to participants. Currency is **INR**. Seeded users: **Jayan** (`jayan@jasp.local`) and **Shinoj** (`shinoj@jasp.local`). Demo password when the API is down: `jasp123`.

## Screens

Splash, Login, Register, Forgot Password, Home (this month, personal vs Roavan, category mix, who-owes-whom, tap to add), Expense list (search, date range, category, payment method, personal vs Roavan — Roavan lines stay here too), Add expense (OCR prefill + mileage), Expense details, Roavan tab (shared summary: who paid, who owes), Settlements, Budgets (personal private / Roavan shared, 80%/100%), Analytics (category, month, payment method), Monthly closeable reports, Receipts inbox, Recurring, Notifications, Profile, Settings.

Dark / light / system. Split methods: equal, exact amounts, percentage, shares. Necessity: necessary / optional / luxury. Categories and payment methods are seeded and customizable.

## Run on Android

Needs the Flutter SDK and an Android device or emulator **with Google Play** (ML Kit unbundled Latin model).

```bash
# API (optional — the app falls back to on-device demo data)
docker compose up -d postgres
cd apps/api && cp .env.example .env && npm install && npm run start:dev

# App
cd apps/mobile
flutter pub get
flutter test
flutter run
```

If `android/` is missing:

```bash
bash tool/bootstrap_android.sh
flutter run
```

Default API: `https://jasp.roavan.in/v1` (overridable in Settings). Local Nest: emulator `http://10.0.2.2:3000/v1`, physical device `http://<lan-ip>:3000/v1`.

Login tries `POST /v1/auth/login` (JWT + refresh). If that route is not up yet, seeded emails + `jasp123` open **local demo mode**. `Authorization: Bearer` and `X-User-Id` are both sent so the OCR attachment routes from PR #1 keep working.

Biometric unlock is a Settings flag. When the device has no hardware, unlock is treated as confirmed (stub).

## OCR prefill

Add expense → **OCR** (or Home → Scan receipt) → camera / gallery → ML Kit.

Supports printed INR receipts and **UPI screenshots** (Google Pay, PhonePe, Paytm). Prefills amount, merchant, date, a **category suggestion**, and **payment method from the UPI app** (falls back to UPI if the catalog only has that row). Line items go into notes when they can be read. Personal vs Roavan (shared) is never inferred from OCR.

Optional `POST /v1/attachments` + `/ocr`. Swap later: `CloudOcrEngine` → `POST /v1/ocr/cloud`.
