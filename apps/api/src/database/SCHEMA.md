# Attachments schema (receipt OCR slice)

Local/dev storage is enough. DigitalOcean Spaces is a later swap, not a Phase 1 dependency.

## Tables

### `users` (stub)

Stable UUIDs for Jayan and Shinoj so `attachments.owner_id` can FK before the auth slice lands. Email + password JWT is out of this PR. OTP is skipped.

| id | email | display_name |
| --- | --- | --- |
| `11111111-1111-4111-8111-111111111111` | jayan@jasp.local | Jayan |
| `22222222-2222-4222-8222-222222222222` | shinoj@jasp.local | Shinoj |

### `attachments`

Receipt image (or metadata-only row if the file is still on-device).

| column | notes |
| --- | --- |
| `owner_id` | Phase 1 user. Header `X-User-Id` until JWT. |
| `expense_id` | Nullable. Expenses table is not in this slice. |
| `storage_backend` | `local` (default) or `spaces` (unused). |
| `storage_key` | Path under `UPLOADS_DIR`, or `pending/{owner}/{uuid}` when no bytes yet. |
| `checksum_sha256` | Set when bytes are stored. |
| `deleted_at` | Soft delete. |

### `receipt_ocr_results`

On-device ML Kit (or later cloud) parse posted by the app.

| column | notes |
| --- | --- |
| `engine` | `mlkit` now; `cloud_vision` / `textract` reserved. |
| `parsed_amount_inr` | INR, rupees with paise. |
| `confidence` | JSON `{ amount, merchant, date }` 0–1. |

## Apply

```bash
docker compose up -d postgres   # runs sql/001_attachments.sql on empty volume
# or, against an existing DB:
cd apps/api && npm run migration:run
```

## Spaces later

1. Set `STORAGE_BACKEND=spaces` and Spaces env vars.
2. Implement `SpacesObjectStorage` (stub in `src/attachments/storage/spaces-storage.ts`).
3. Keep `storage_key` as the object key; no table change required.
