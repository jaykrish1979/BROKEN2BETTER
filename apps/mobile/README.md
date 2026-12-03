# JASP mobile (Android)

Material 3 Flutter client for **Joint And Shared Payments**. Extends the OCR slice (on-device ML Kit) with the full Phase 1 screen set and a Nest `/v1` JWT client.

Personal expenses stay owner-private. Shared expenses, splits, and settlements are visible to participants. Currency is **INR**. Each member registers with **Gmail as a username** (nothing is sent) and a **unique PIN**. Sign in with that PIN only. Password is optional. Jayan and Shinoj are equal. Seeded PINs when the API is down: Jayan `2468`, Shinoj `1357`. No dummy expenses are inserted.

## Screens

Splash, Login, Register, Forgot Password, Home (this month, personal vs Roavan, category mix, who-owes-whom, tap to add), Expense list (search, date range, category, payment method, personal vs Roavan — Roavan lines stay here too), Add expense (OCR prefill + mileage), Expense details, Roavan tab (shared summary: who paid, who owes), Settlements, Budgets (personal private / Roavan shared, 80%/100%), Analytics (category, month, payment method), Monthly closeable reports, Receipts inbox, Recurring, Notifications, Profile, Settings.

Dark / light / system. Split methods: equal, exact amounts, percentage, shares. Necessity: necessary / optional / luxury. Categories and payment methods are seeded and customizable.

## Run on Android

Needs the Flutter SDK and an Android device or emulator **with Google Play** (ML Kit unbundled Latin model).

```bash
# API (optional — PIN login still works offline, without dummy expenses)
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

Login is PIN-only (`POST /v1/auth/pin-login`). If that route is not up yet, the partner PINs open **local mode with no dummy expenses**. `Authorization: Bearer` and `X-User-Id` are both sent so the OCR attachment routes from PR #1 keep working. No email or OTP is sent.

Biometric unlock is a Settings flag. When the device has no hardware, unlock is treated as confirmed (stub).

## OCR prefill

Add expense → **OCR** (or Home → Scan receipt) opens a camera with tap-to-focus, torch, crop, and retake. Gallery and Play services auto-crop (perspective) are available. On-device ML Kit reads the photo; a contrast pass runs if the first read is thin. Heuristics fill amount, merchant, date, payment, and line items **only when those values appear on the bill or UPI screenshot** — totals are never invented. Review raw text + mapped fields, edit, then save. Optional `POST /v1/attachments` + `/ocr`. Swap later: `CloudOcrEngine` → `POST /v1/ocr/cloud`.
