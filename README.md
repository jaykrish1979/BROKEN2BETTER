# JASP (Joint And Shared Payments)

Android-first Flutter + NestJS + PostgreSQL expense app. Phase 1 users: **Jayan** and **Shinoj**. Currency: **INR**. OTP is skipped.

This repository also still has unrelated billing CSVs / HTML at the root.

```
apps/mobile   Flutter Android app (Material 3, JWT client, OCR prefill)
apps/api      NestJS: attachment metadata, optional file, OCR result ingest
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

Default API URL on the emulator is `http://10.0.2.2:3000/v1`. Login tries JWT (`POST /v1/auth/login`). Until that Nest slice exists, use `jayan@jasp.local` / `jasp123` (or `shinoj@jasp.local`) for on-device demo data.

Full screen list and OCR notes: [apps/mobile/README.md](apps/mobile/README.md).

## Receipt OCR (chosen approach)

**On-device Google ML Kit text recognition** via `google_mlkit_text_recognition`.

Why:

- No paid cloud Vision / Textract bill for Phase 1
- Works offline after the Latin model is available (Play services on the device)
- Fits Android-first

The Flutter `OcrEngine` interface is the swap point. Default: `MlKitOcrEngine`. Later: `CloudOcrEngine` → `POST /v1/ocr/cloud` (currently **501**). Nest can also re-parse `rawText` with the same INR heuristics (`reparse: true`).

Storage is **local disk** (`apps/api/uploads`). DigitalOcean Spaces is stubbed (`SpacesObjectStorage`); no Spaces credentials required.

## Run the API

```bash
docker compose up -d postgres
cd apps/api
cp .env.example .env
npm install
npm test
npm run start:dev
```

Postgres first boot applies `apps/api/src/database/sql/001_attachments.sql` (users stub + attachments + OCR results). Schema notes: `apps/api/src/database/SCHEMA.md`.

On an existing volume:

```bash
cd apps/api && npm run migration:run
```

Smoke:

```bash
curl -s localhost:3000/v1/health
# {"ok":true,"slice":"receipt-ocr"}

curl -s -X POST localhost:3000/v1/attachments \
  -H 'Content-Type: application/json' \
  -H 'X-User-Id: 11111111-1111-4111-8111-111111111111' \
  -d '{"originalFilename":"receipt.jpg","mimeType":"image/jpeg","byteSize":2048}'
```

Phase 1 header identities (until JWT):

| Person | `X-User-Id` |
| --- | --- |
| Jayan | `11111111-1111-4111-8111-111111111111` |
| Shinoj | `22222222-2222-4222-8222-222222222222` |

## Run OCR on Android

Needs the Flutter SDK (this slice does not vendor the SDK). From `apps/mobile`:

```bash
flutter create --org com.jasp --project-name jasp_mobile --platforms android .
# merge permissions from android_setup/AndroidManifest.permissions.xml
# set minSdk to 24 in android/app/build.gradle(.kts)
flutter pub get
flutter test
flutter run
```

Permissions: `CAMERA`, `READ_MEDIA_IMAGES` (and `READ_EXTERNAL_STORAGE` maxSdk 32). Details: `apps/mobile/android_setup/README.md`.

How to test:

1. Physical Android device or emulator **with Google Play** (ML Kit unbundled model).
2. Open the demo screen → Camera or Gallery → confirm merchant / amount / date prefills.
3. Optional: with API running, emulator uses `http://10.0.2.2:3000/v1` (`AttachmentsApi.baseUrl`). Post metadata + OCR.
4. Parser-only (no device): `flutter test` uses `testdata/receipts`.

## Swap to cloud OCR later

1. Implement `POST /v1/ocr/cloud` (Vision or Textract) instead of the 501 stub.
2. In Flutter, construct `CloudOcrEngine(api)` instead of `MlKitOcrEngine()`.
3. Store `engine: cloud_vision` or `textract` on `receipt_ocr_results`.
4. Optionally set `STORAGE_BACKEND=spaces` and implement `SpacesObjectStorage`.

No table changes required.
