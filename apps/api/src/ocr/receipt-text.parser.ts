/**
 * Server-side INR receipt heuristics.
 * Keep in lockstep with apps/mobile/lib/features/receipts/data/receipt_parser.dart
 * (on-device ML Kit is the primary engine; this re-parses rawText for cloud/manual paths).
 */

export type ReceiptParseConfidence = {
  amount: number;
  merchant: number;
  date: number;
};

export type ParsedReceipt = {
  merchant: string | null;
  amountPaise: number | null;
  amountInr: string | null;
  date: string | null;
  confidence: ReceiptParseConfidence;
};

const TOTAL_HINT =
  /\b(grand\s*total|net\s*amount|amount\s*payable|amount\s*due|total\s*amount|total)\b/i;
const RUPEE_HINT = /₹|\brs\.?\b|\binr\b/i;
const SKIP_MERCHANT =
  /\b(tax\s*invoice|invoice|bill\s*no|gstin|gst|cin|phone|tel|mobile|cash|card|total|thank|date|time|address|pincode|subtotal|cgst|sgst|igst|customer\s*copy|original|duplicate|rate\/l|volume|vehicle|product|you\s*saved)\b/i;
const DATE_NUMERIC =
  /\b(\d{1,2})[/\-.](\d{1,2})[/\-.](\d{2,4})\b/;
const DATE_NAMED =
  /\b(\d{1,2})\s+(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[a-z]*\.?\s+(\d{2,4})\b/i;
const AMOUNT =
  /(?:₹|Rs\.?|INR)?\s*([0-9]{1,3}(?:,[0-9]{2,3})+|[0-9]+)(?:\.(\d{1,2}))?/gi;

const MONTHS: Record<string, number> = {
  jan: 1,
  feb: 2,
  mar: 3,
  apr: 4,
  may: 5,
  jun: 6,
  jul: 7,
  aug: 8,
  sep: 9,
  oct: 10,
  nov: 11,
  dec: 12,
};

function toPaise(rupees: string, fraction: string | undefined): number | null {
  const whole = rupees.replace(/,/g, '');
  if (!whole) return null;
  const n = Number.parseInt(whole, 10);
  if (!Number.isFinite(n) || n > 10_000_000) return null;
  const frac = (fraction ?? '00').padEnd(2, '0').slice(0, 2);
  const p = Number.parseInt(frac, 10);
  return n * 100 + p;
}

function isYearLike(paise: number): boolean {
  const rupees = paise / 100;
  return Number.isInteger(rupees) && rupees >= 2000 && rupees <= 2035;
}

function pad2(n: number): string {
  return n.toString().padStart(2, '0');
}

function normalizeYear(year: number): number | null {
  if (year < 100) {
    return year >= 70 ? 1900 + year : 2000 + year;
  }
  if (year < 2000 || year > 2035) return null;
  return year;
}

function isoDate(year: number, month: number, day: number): string | null {
  if (month < 1 || month > 12 || day < 1 || day > 31) return null;
  const dt = new Date(Date.UTC(year, month - 1, day));
  if (
    dt.getUTCFullYear() !== year ||
    dt.getUTCMonth() !== month - 1 ||
    dt.getUTCDate() !== day
  ) {
    return null;
  }
  return `${year}-${pad2(month)}-${pad2(day)}`;
}

function parseNumericDate(raw: string): string | null {
  const m = raw.match(DATE_NUMERIC);
  if (!m) return null;
  const a = Number.parseInt(m[1], 10);
  const b = Number.parseInt(m[2], 10);
  const year = normalizeYear(Number.parseInt(m[3], 10));
  if (year == null) return null;
  // INR receipts: day first. If first part > 12 it must be D/M/Y.
  if (a > 12) return isoDate(year, b, a);
  if (b > 12) return isoDate(year, a, b);
  return isoDate(year, b, a);
}

function parseNamedDate(raw: string): string | null {
  const m = raw.match(DATE_NAMED);
  if (!m) return null;
  const day = Number.parseInt(m[1], 10);
  const month = MONTHS[m[2].slice(0, 3).toLowerCase()];
  const year = normalizeYear(Number.parseInt(m[3], 10));
  if (!month || year == null) return null;
  return isoDate(year, month, day);
}

function extractDate(text: string): { value: string | null; confidence: number } {
  const named = parseNamedDate(text);
  if (named) return { value: named, confidence: 0.86 };
  const numeric = parseNumericDate(text);
  if (numeric) return { value: numeric, confidence: 0.8 };
  return { value: null, confidence: 0 };
}

function extractAmount(text: string): { paise: number | null; confidence: number } {
  const lines = text.split(/\r?\n/);
  let best: { paise: number; score: number } | null = null;

  for (const line of lines) {
    AMOUNT.lastIndex = 0;
    let match: RegExpExecArray | null;
    while ((match = AMOUNT.exec(line)) !== null) {
      const paise = toPaise(match[1], match[2]);
      if (paise == null || paise < 100) continue;
      if (isYearLike(paise)) continue;
      let score = paise / 100_000;
      if (TOTAL_HINT.test(line)) score += 12;
      if (RUPEE_HINT.test(line)) score += 3;
      if (/\b(subtotal|cgst|sgst|igst|cess|discount|you\s*saved)\b/i.test(line)) {
        score -= 8;
      }
      if (!best || score > best.score) {
        best = { paise, score };
      }
    }
  }

  if (!best) return { paise: null, confidence: 0 };
  const confidence = best.score >= 12 ? 0.92 : best.score >= 3 ? 0.75 : 0.55;
  return { paise: best.paise, confidence };
}

function looksLikeMerchant(line: string): boolean {
  const trimmed = line.trim();
  if (trimmed.length < 3) return false;
  if (SKIP_MERCHANT.test(trimmed)) return false;
  if (DATE_NUMERIC.test(trimmed) || DATE_NAMED.test(trimmed)) return false;
  if (!/[A-Za-z]{3,}/.test(trimmed)) return false;
  if (/^\d/.test(trimmed) && !/[A-Za-z]{4,}/.test(trimmed)) return false;
  return true;
}

function extractMerchant(text: string): { value: string | null; confidence: number } {
  const lines = text
    .split(/\r?\n/)
    .map((l) => l.trim())
    .filter(Boolean);

  for (const line of lines) {
    const welcome = line.match(/^welcome\s+to\s+(.+)$/i);
    if (welcome?.[1] && looksLikeMerchant(welcome[1])) {
      return { value: welcome[1].trim(), confidence: 0.9 };
    }
  }

  for (const line of lines.slice(0, 8)) {
    if (looksLikeMerchant(line)) {
      return { value: line.replace(/\s+/g, ' '), confidence: 0.72 };
    }
  }

  return { value: null, confidence: 0 };
}

export function paiseToInr(paise: number): string {
  const sign = paise < 0 ? '-' : '';
  const abs = Math.abs(paise);
  const rupees = Math.floor(abs / 100);
  const fraction = pad2(abs % 100);
  return `${sign}${rupees}.${fraction}`;
}

export function parseReceiptText(rawText: string): ParsedReceipt {
  const amount = extractAmount(rawText);
  const merchant = extractMerchant(rawText);
  const date = extractDate(rawText);
  return {
    merchant: merchant.value,
    amountPaise: amount.paise,
    amountInr: amount.paise == null ? null : paiseToInr(amount.paise),
    date: date.value,
    confidence: {
      amount: amount.confidence,
      merchant: merchant.confidence,
      date: date.confidence,
    },
  };
}
