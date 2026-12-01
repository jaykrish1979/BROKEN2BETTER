-- JASP Phase 1 (OCR slice): users stub + receipt attachments.
-- Applied automatically on first `docker compose up` (empty volume).
-- Also mirrored by TypeORM migration 1733050000000-CreateAttachmentsAndOcr.ts
--
-- Spaces is NOT required. storage_backend defaults to 'local'.
-- When auth lands, keep users.id stable so attachments.owner_id FKs survive.

CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE TABLE IF NOT EXISTS users (
    id UUID PRIMARY KEY,
    email TEXT NOT NULL UNIQUE,
    display_name TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Phase 1: Jayan and Shinoj only. Skip OTP.
INSERT INTO users (id, email, display_name) VALUES
    ('11111111-1111-4111-8111-111111111111', 'jayan@jasp.local', 'Jayan'),
    ('22222222-2222-4222-8222-222222222222', 'shinoj@jasp.local', 'Shinoj')
ON CONFLICT (id) DO NOTHING;

CREATE TABLE IF NOT EXISTS attachments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    owner_id UUID NOT NULL REFERENCES users (id),
    expense_id UUID NULL,
    original_filename TEXT NOT NULL,
    mime_type TEXT NOT NULL,
    byte_size BIGINT NOT NULL CHECK (byte_size >= 0),
    storage_backend TEXT NOT NULL DEFAULT 'local'
        CHECK (storage_backend IN ('local', 'spaces')),
    -- local: relative path under UPLOADS_DIR
    -- spaces: object key (filled when STORAGE_BACKEND=spaces)
    -- pending: metadata recorded before bytes are uploaded
    storage_key TEXT NOT NULL,
    checksum_sha256 TEXT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    deleted_at TIMESTAMPTZ NULL
);

CREATE INDEX IF NOT EXISTS attachments_owner_id_idx ON attachments (owner_id);
CREATE INDEX IF NOT EXISTS attachments_expense_id_idx ON attachments (expense_id)
    WHERE expense_id IS NOT NULL;

-- Client-side (ML Kit) or future cloud OCR output, keyed to an attachment.
CREATE TABLE IF NOT EXISTS receipt_ocr_results (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    attachment_id UUID NOT NULL REFERENCES attachments (id) ON DELETE CASCADE,
    engine TEXT NOT NULL
        CHECK (engine IN ('mlkit', 'cloud_vision', 'textract', 'manual')),
    raw_text TEXT NULL,
    parsed_amount_inr NUMERIC(14, 2) NULL,
    parsed_merchant TEXT NULL,
    parsed_date DATE NULL,
    confidence JSONB NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS receipt_ocr_results_attachment_id_idx
    ON receipt_ocr_results (attachment_id);
