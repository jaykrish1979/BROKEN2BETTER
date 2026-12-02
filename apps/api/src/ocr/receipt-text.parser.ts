/**
 * Server-side INR / UPI receipt heuristics.
 * Keep in lockstep with apps/mobile/lib/features/receipts/data/receipt_parser.dart
 * Never invents amounts: a number must appear with currency, a total/paid
 * label, or a money decimal. Line items are not summed.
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
  source?: 'receipt' | 'upi';
  upiApp?: string | null;
};

const TOTAL_HINT =
  /\b(grand\s*tota[l1]|net\s*amount|amount\s*payab[l1]e|amount\s*due|total\s*amount|tota[l1]|paid\s+successfully|you\s+paid|paid)\b/i;
const STRONG_TOTAL =
  /\b(grand\s*tota[l1]|net\s*amount|amount\s*payab[l1]e|amount\s*due|total\s*amount)\b/i;
const RUPEE_HINT = /₹|\brs\.?\b|\binr\b/i;
const SKIP_MERCHANT =
  /\b(tax\s*invoice|invoice|bill\s*no|gstin|gst|cin|phone|tel|mobile|cash|card|total|thank|date|time|address|pincode|subtotal|cgst|sgst|igst|customer\s*copy|original|duplicate|rate\/l|volume|vehicle|product|you\s*saved|google\s*pay|\bgpay\b|phone\s*pe|paytm|bhim|upi|transaction|successful|completed|powered\s*by|order\s*id|ref\s*no|utr|rrn|debited|credited|from|paid\s+to|paid\s+from|paid\s+successfully|payment\s+successful|hdfc|icici|\bsbi\b|axis|kotak|yes\s*bank|welcome\s+to)\b/i;
const DATE_NUMERIC = /\b(\d{1,2})[/\-.](\d{1,2})[/\-.](\d{2,4})\b/;
const DATE_NAMED =
  /\b(\d{1,2})\s+(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[a-z]*\.?\s+(\d{2,4})\b/i;
const DATE_NAMED_MD =
  /\b(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[a-z]*\.?\s+(\d{1,2}),?\s+(\d{2,4})\b/i;
const DATE_ISO = /\b(20\d{2})-(\d{2})-(\d{2})\b/;
const CURRENCY_AMOUNT =
  /(?:₹|Rs\.?\s*|INR\s+)\s*([0-9]{1,3}(?:,[0-9]{2,3})+|[0-9]+)(?:\.(\d{1,2}))?/gi;
const DECIMAL_AMOUNT = /\b([0-9]{1,3}(?:,[0-9]{2,3})+|[0-9]{1,7})\.(\d{2})\b/g;
const GROUPED_AMOUNT = /\b([0-9]{1,3}(?:,[0-9]{2,3})+)\b/g;
const TXN_LINE =
  /\b(transaction\s*id|upi\s*ref|ref\s*no|order\s*id|utr|rrn|upi\s*id|upi\s+transaction)\b/i;
const SKIP_AMOUNT_LINE =
  /\b(gstin|bill\s*no|invoice\s*no|vehicle|rate\/l|rate\s*per|volume|pincode|phone|tel|mobile|cin)\b/i;
const PENALTY_AMOUNT = /\b(subtotal|cgst|sgst|igst|cess|discount|you\s*saved|round\s*off)\b/i;
const UPI_GPAY = /google\s*pay|\bgpay\b|\bg\s*pay\b/i;
const UPI_PHONEPE = /phone\s*pe|\bphonepe\b/i;
const UPI_PAYTM = /\bpaytm\b/i;
const UPI_CHROME =
  /\b(transaction\s+successful|paid\s+successfully|payment\s+successful|powered\s+by\s+upi|upi\s+transaction|paid\s+to|paid\s+from|debited\s+from)\b/i;
const PAID_TO_SAME = /(?:paid\s+to|payment\s+to)\s+(.+)$/i;
const TO_LABEL = /^(paid\s+to|payment\s+to|to)$/i;
const UPI_ID = /@|xxxx/i;
const PERCENT = /\d+(?:\.\d+)?\s*%/;
const LONG_DIGITS = /\d{10,}/;
const GSTIN = /\b\d{2}[A-Z]{5}\d{4}[A-Z]/i;
const TIME = /\b\d{1,2}:\d{2}\b/g;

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

function parseNamedDateMd(raw: string): string | null {
  const m = raw.match(DATE_NAMED_MD);
  if (!m) return null;
  const month = MONTHS[m[1].slice(0, 3).toLowerCase()];
  const day = Number.parseInt(m[2], 10);
  const year = normalizeYear(Number.parseInt(m[3], 10));
  if (!month || year == null) return null;
  return isoDate(year, month, day);
}

function parseIsoDate(raw: string): string | null {
  const m = raw.match(DATE_ISO);
  if (!m) return null;
  return isoDate(
    Number.parseInt(m[1], 10),
    Number.parseInt(m[2], 10),
    Number.parseInt(m[3], 10),
  );
}

function extractDate(text: string): { value: string | null; confidence: number } {
  for (const line of text.split(/\r?\n/)) {
    if (!/\bdate\b/i.test(line)) continue;
    const labeled =
      parseNamedDate(line) ??
      parseNamedDateMd(line) ??
      parseIsoDate(line) ??
      parseNumericDate(line);
    if (labeled) return { value: labeled, confidence: 0.9 };
  }
  const named = parseNamedDate(text);
  if (named) return { value: named, confidence: 0.86 };
  const namedMd = parseNamedDateMd(text);
  if (namedMd) return { value: namedMd, confidence: 0.84 };
  const iso = parseIsoDate(text);
  if (iso) return { value: iso, confidence: 0.88 };
  const numeric = parseNumericDate(text);
  if (numeric) return { value: numeric, confidence: 0.8 };
  return { value: null, confidence: 0 };
}

type AmountHit = {
  paise: number;
  hasCurrency: boolean;
};

function amountHits(line: string, isUpi: boolean): AmountHit[] {
  const hits: AmountHit[] = [];
  const push = (paise: number | null, hasCurrency: boolean, lexeme?: string) => {
    if (paise == null || paise < 100 || isYearLike(paise)) return;
    if (lexeme && LONG_DIGITS.test(lexeme.replace(/[^\d]/g, '')) && !lexeme.includes('.') && !lexeme.includes(',')) {
      return;
    }
    hits.push({ paise, hasCurrency });
  };

  CURRENCY_AMOUNT.lastIndex = 0;
  let match: RegExpExecArray | null;
  while ((match = CURRENCY_AMOUNT.exec(line)) !== null) {
    push(toPaise(match[1], match[2]), true, match[0]);
  }

  const withoutTime = line.replace(TIME, ' ');
  DECIMAL_AMOUNT.lastIndex = 0;
  while ((match = DECIMAL_AMOUNT.exec(withoutTime)) !== null) {
    if (PERCENT.test(match[0])) continue;
    push(toPaise(match[1], match[2]), RUPEE_HINT.test(line), match[0]);
  }

  if (isUpi) {
    GROUPED_AMOUNT.lastIndex = 0;
    while ((match = GROUPED_AMOUNT.exec(line)) !== null) {
      if (match[0].includes('.')) continue;
      push(toPaise(match[1], undefined), RUPEE_HINT.test(line), match[0]);
    }
  }

  if (STRONG_TOTAL.test(line) || (isUpi && TOTAL_HINT.test(line))) {
    const integer = /\b([0-9]{1,7})\b/g;
    while ((match = integer.exec(line)) !== null) {
      push(toPaise(match[1], undefined), RUPEE_HINT.test(line), match[0]);
    }
  }

  return hits;
}

function extractAmount(
  lines: string[],
  isUpi: boolean,
): { paise: number | null; confidence: number } {
  let bestPaise: number | null = null;
  let bestScore = -1e9;
  for (let i = 0; i < lines.length; i++) {
    const line = lines[i];
    if (SKIP_AMOUNT_LINE.test(line) || TXN_LINE.test(line) || GSTIN.test(line)) continue;
    for (const hit of amountHits(line, isUpi)) {
      let score = 0;
      if (hit.hasCurrency) score += 5;
      if (STRONG_TOTAL.test(line)) score += 16;
      else if (TOTAL_HINT.test(line)) score += 10;
      if (isUpi && line.trim().length <= 18 && hit.hasCurrency) score += 6;
      if (PENALTY_AMOUNT.test(line) || PERCENT.test(line)) score -= 14;
      if (i >= Math.floor(lines.length * 0.55)) score += 1;
      if (score > bestScore) {
        bestScore = score;
        bestPaise = hit.paise;
      }
    }
  }
  if (bestPaise == null || bestScore < 6) return { paise: null, confidence: 0 };
  const confidence = bestScore >= 16 ? 0.94 : bestScore >= 10 ? 0.82 : 0.7;
  return { paise: bestPaise, confidence: isUpi && bestScore >= 12 ? 0.95 : confidence };
}

function looksLikeMerchant(line: string): boolean {
  const trimmed = line.trim();
  if (trimmed.length < 3 || trimmed.length > 80) return false;
  if (SKIP_MERCHANT.test(trimmed)) return false;
  if (DATE_NUMERIC.test(trimmed) || DATE_NAMED.test(trimmed) || DATE_NAMED_MD.test(trimmed)) {
    return false;
  }
  if (UPI_ID.test(trimmed) || GSTIN.test(trimmed)) return false;
  if (!/[A-Za-z]{3,}/.test(trimmed)) return false;
  if (/^(to|from|paid|success|successful|completed|thank you)$/i.test(trimmed)) return false;
  return true;
}

function extractMerchant(lines: string[]): { value: string | null; confidence: number } {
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

function extractUpiMerchant(lines: string[]): { value: string | null; confidence: number } {
  for (const line of lines) {
    const paidTo = line.match(PAID_TO_SAME);
    if (paidTo?.[1] && looksLikeMerchant(paidTo[1])) {
      return { value: paidTo[1].trim().replace(/\s+/g, ' '), confidence: 0.93 };
    }
  }
  for (let i = 0; i < lines.length; i++) {
    if (TO_LABEL.test(lines[i])) {
      for (let j = i + 1; j < lines.length && j <= i + 3; j++) {
        if (looksLikeMerchant(lines[j])) {
          return { value: lines[j].replace(/\s+/g, ' '), confidence: 0.9 };
        }
      }
    }
  }
  for (const line of lines) {
    if (looksLikeMerchant(line)) {
      return { value: line.replace(/\s+/g, ' '), confidence: 0.7 };
    }
  }
  return { value: null, confidence: 0 };
}

function detectUpiApp(text: string): string | null {
  if (UPI_GPAY.test(text)) return 'gpay';
  if (UPI_PHONEPE.test(text)) return 'phonepe';
  if (UPI_PAYTM.test(text)) return 'paytm';
  return null;
}

export function paiseToInr(paise: number): string {
  const sign = paise < 0 ? '-' : '';
  const abs = Math.abs(paise);
  const rupees = Math.floor(abs / 100);
  const fraction = pad2(abs % 100);
  return `${sign}${rupees}.${fraction}`;
}

export function parseReceiptText(rawText: string): ParsedReceipt {
  const lines = rawText
    .split(/\r?\n/)
    .map((l) => l.trim())
    .filter(Boolean);
  const blob = lines.join('\n');
  const upiApp = detectUpiApp(blob);
  const isUpi = upiApp != null || UPI_CHROME.test(blob);
  const amount = extractAmount(lines, isUpi);
  const merchant = isUpi ? extractUpiMerchant(lines) : extractMerchant(lines);
  const date = extractDate(blob);
  return {
    merchant: merchant.value,
    amountPaise: amount.paise,
    amountInr: amount.paise == null ? null : paiseToInr(amount.paise),
    date: date.value,
    source: isUpi ? 'upi' : 'receipt',
    upiApp,
    confidence: {
      amount: amount.confidence,
      merchant: merchant.confidence,
      date: date.confidence,
    },
  };
}
