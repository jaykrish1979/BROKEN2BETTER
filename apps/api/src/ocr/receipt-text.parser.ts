/**
 * Server-side INR receipt heuristics.
 * Keep in lockstep with apps/mobile/lib/features/receipts/data/receipt_parser.dart
 * (on-device ML Kit is the primary engine; this re-parses rawText for cloud/manual paths).
 */

export type ReceiptParseConfidence = {
  amount: number;
  merchant: number;
  date: number;
  category: number;
  payment: number;
};

export type ReceiptLineItem = {
  description: string;
  amountPaise: number;
  amountInr: string;
  quantity: number | null;
};

export type ParsedReceipt = {
  merchant: string | null;
  amountPaise: number | null;
  amountInr: string | null;
  date: string | null;
  confidence: ReceiptParseConfidence;
  source: 'receipt' | 'upi';
  upiApp: 'gpay' | 'phonepe' | 'paytm' | null;
  paymentMethodName: string | null;
  suggestedCategoryName: string | null;
  lineItems: ReceiptLineItem[];
};

const TOTAL_HINT =
  /\b(grand\s*total|net\s*amount|amount\s*payable|amount\s*due|total\s*amount|total|paid\s+successfully|you\s+paid|paid)\b/i;
const RUPEE_HINT = /₹|\brs\.?\b|\binr\b/i;
const SKIP_MERCHANT =
  /\b(tax\s*invoice|invoice|bill\s*no|gstin|gst|cin|phone|tel|mobile|cash|card|total|thank|date|time|address|pincode|subtotal|cgst|sgst|igst|customer\s*copy|original|duplicate|rate\/l|volume|vehicle|product|you\s*saved|google\s*pay|\bgpay\b|phone\s*pe|paytm|bhim|upi|transaction|successful|completed|powered\s*by|order\s*id|ref\s*no|utr|rrn|debited|credited|from|paid\s+to|paid\s+from|paid\s+successfully|payment\s+successful|hdfc|icici|\bsbi\b|axis|kotak|yes\s*bank)\b/i;
const DATE_NUMERIC = /\b(\d{1,2})[/\-.](\d{1,2})[/\-.](\d{2,4})\b/;
const DATE_NAMED =
  /\b(\d{1,2})\s+(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[a-z]*\.?\s+(\d{2,4})\b/i;
const DATE_NAMED_MD =
  /\b(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[a-z]*\.?\s+(\d{1,2}),?\s+(\d{2,4})\b/i;
const DATE_ISO = /\b(20\d{2})-(\d{2})-(\d{2})\b/;
const AMOUNT =
  /(?:₹|Rs\.?|INR)?\s*([0-9]{1,3}(?:,[0-9]{2,3})+|[0-9]+)(?:\.(\d{1,2}))?/gi;
const LINE_ITEM =
  /^(.+?)\s+(?:₹|Rs\.?\s*|INR\s*)?([0-9]{1,3}(?:,[0-9]{2,3})+|[0-9]+)\.(\d{2})$/i;
const QTY = /(?:\s+x\s*(\d+)|\s+(\d+)\s*x)\s*$/i;
const TXN_LINE = /\b(transaction\s*id|upi\s*ref|ref\s*no|order\s*id|utr|rrn|upi\s*id)\b/i;
const SKIP_LINE_ITEM =
  /\b(grand\s*total|net\s*amount|amount\s*payable|amount\s*due|total\s*amount|subtotal|cgst|sgst|igst|cess|discount|you\s*saved|tax|gst|round\s*off|rate\/l|volume|invoice|bill\s*no|gstin)\b/i;
const UPI_GPAY = /google\s*pay|\bgpay\b|\bg\s*pay\b/i;
const UPI_PHONEPE = /phone\s*pe|\bphonepe\b/i;
const UPI_PAYTM = /\bpaytm\b/i;
const UPI_CHROME =
  /\b(transaction\s+successful|paid\s+successfully|payment\s+successful|powered\s+by\s+upi|upi\s+transaction|paid\s+to|paid\s+from|debited\s+from)\b/i;
const PAID_TO_SAME = /paid\s+to\s+(.+)$/i;
const TO_LABEL = /^(paid\s+to|payment\s+to|to)$/i;
const UPI_ID = /@|xxxx/i;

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

const CATEGORY_RULES: Array<[string, string[]]> = [
  ['Fuel', [String.raw`\b(petrol|diesel|fuel|indian\s*oil|iocl|hpcl|bpcl|filling\s*station|gas\s*station)\b`]],
  ['Dining', [String.raw`\b(restaurant|kitchen|cafe|coffee|pizza|burger|dhaba|biryani|swiggy|zomato|dining|food\s*court|lassi|naan|dosa)\b`]],
  ['Groceries', [String.raw`\b(mart|supermarket|grocery|grocer|bigbasket|dmart|atta|vegetables?|milk|fresh)\b`]],
  ['Transport', [String.raw`\b(uber|ola|rapido|metro|irctc|railway|bus|cab|auto\s*rickshaw)\b`]],
  ['Hotel', [String.raw`\b(hotel|resort|inn|lodge|oyo|airbnb)\b`]],
  ['Health', [String.raw`\b(pharmacy|medical|hospital|clinic|apollo|1mg|pharmeasy)\b`]],
  ['Entertainment', [String.raw`\b(movie|pvr|inox|netflix|bookmyshow|concert)\b`]],
  ['Bills & utilities', [String.raw`\b(electricity|broadband|airtel|jio|bsnl|recharge|utility|utilities)\b`]],
  ['Travel', [String.raw`\b(flight|indigo|air\s*india|makemytrip|goibibo|airline)\b`]],
  ['Education', [String.raw`\b(school|college|udemy|byju|tuition|course)\b`]],
  ['Shopping', [String.raw`\b(amazon|flipkart|myntra|ajio|mall|store|boutique|shopping)\b`]],
];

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
  return isoDate(Number.parseInt(m[1], 10), Number.parseInt(m[2], 10), Number.parseInt(m[3], 10));
}

function extractDate(text: string): { value: string | null; confidence: number } {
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

function extractAmount(
  text: string,
  isUpi: boolean,
): { paise: number | null; confidence: number } {
  const lines = text.split(/\r?\n/);
  let best: { paise: number; score: number } | null = null;

  for (const line of lines) {
    AMOUNT.lastIndex = 0;
    let match: RegExpExecArray | null;
    while ((match = AMOUNT.exec(line)) !== null) {
      const paise = toPaise(match[1], match[2]);
      if (paise == null || paise < 100) continue;
      if (isYearLike(paise)) continue;
      if (TXN_LINE.test(line)) continue;
      let score = paise / 100_000;
      if (TOTAL_HINT.test(line)) score += 12;
      if (RUPEE_HINT.test(line)) score += 3;
      if (isUpi && line.trim().length <= 18) score += 6;
      if (/\b(subtotal|cgst|sgst|igst|cess|discount|you\s*saved|rate\/l)\b/i.test(line)) {
        score -= 8;
      }
      if (!best || score > best.score) {
        best = { paise, score };
      }
    }
  }

  if (!best) return { paise: null, confidence: 0 };
  const confidence = best.score >= 12 ? 0.92 : best.score >= 3 ? 0.75 : 0.55;
  return { paise: best.paise, confidence: isUpi && best.score >= 12 ? 0.95 : confidence };
}

function looksLikeMerchant(line: string): boolean {
  const trimmed = line.trim();
  if (trimmed.length < 3) return false;
  if (SKIP_MERCHANT.test(trimmed)) return false;
  if (DATE_NUMERIC.test(trimmed) || DATE_NAMED.test(trimmed) || DATE_NAMED_MD.test(trimmed)) {
    return false;
  }
  if (UPI_ID.test(trimmed)) return false;
  if (!/[A-Za-z]{3,}/.test(trimmed)) return false;
  if (/^(to|from|paid|success|successful)$/i.test(trimmed)) return false;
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

function extractUpiMerchant(text: string): { value: string | null; confidence: number } {
  const lines = text
    .split(/\r?\n/)
    .map((l) => l.trim())
    .filter(Boolean);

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

function detectUpiApp(text: string): 'gpay' | 'phonepe' | 'paytm' | null {
  if (UPI_GPAY.test(text)) return 'gpay';
  if (UPI_PHONEPE.test(text)) return 'phonepe';
  if (UPI_PAYTM.test(text)) return 'paytm';
  return null;
}

function extractPaymentMethod(
  text: string,
  upiApp: 'gpay' | 'phonepe' | 'paytm' | null,
  isUpi: boolean,
): { value: string | null; confidence: number } {
  if (upiApp === 'gpay') return { value: 'Google Pay', confidence: 0.95 };
  if (upiApp === 'phonepe') return { value: 'PhonePe', confidence: 0.95 };
  if (upiApp === 'paytm') return { value: 'Paytm', confidence: 0.95 };
  if (isUpi || /\bupi\b/i.test(text)) return { value: 'UPI', confidence: 0.85 };
  if (/\bdebit\s*card\b/i.test(text)) return { value: 'Debit card', confidence: 0.8 };
  if (/\b(credit\s*card|visa|mastercard|rupay)\b/i.test(text)) {
    return { value: 'Credit card', confidence: 0.78 };
  }
  if (/\bcash\b/i.test(text)) return { value: 'Cash', confidence: 0.8 };
  if (/\b(net\s*banking|netbanking)\b/i.test(text)) return { value: 'Net banking', confidence: 0.8 };
  return { value: null, confidence: 0 };
}

function looksLikeItemDescription(description: string): boolean {
  return /\b(chicken|naan|lassi|milk|atta|tomato|bread|rice|dal|tea|coffee)\b/i.test(description);
}

function extractLineItems(
  text: string,
  totalPaise: number | null,
): ReceiptLineItem[] {
  const items: ReceiptLineItem[] = [];
  for (const raw of text.split(/\r?\n/)) {
    const line = raw.trim();
    if (!line) continue;
    if (SKIP_LINE_ITEM.test(line)) continue;
    const match = line.match(LINE_ITEM);
    if (!match) continue;
    let description = match[1].trim().replace(/\s+/g, ' ');
    if (description.length < 2) continue;
    if (!/[A-Za-z]{2,}/.test(description)) continue;
    if (SKIP_MERCHANT.test(description) && !looksLikeItemDescription(description)) continue;
    const paise = toPaise(match[2], match[3]);
    if (paise == null || paise < 100) continue;
    if (totalPaise != null && paise > totalPaise) continue;
    let quantity: number | null = null;
    const qty = description.match(QTY);
    if (qty) {
      quantity = Number.parseInt(qty[1] ?? qty[2] ?? '', 10) || null;
      description = description.slice(0, qty.index).trim();
    }
    items.push({
      description,
      amountPaise: paise,
      amountInr: paiseToInr(paise),
      quantity,
    });
  }
  if (items.length === 1 && totalPaise != null && items[0].amountPaise === totalPaise) {
    return [];
  }
  return items;
}

function suggestCategory(
  merchant: string | null,
  lineItems: ReceiptLineItem[],
  rawText: string,
): { value: string | null; confidence: number } {
  const blob = [merchant ?? '', ...lineItems.map((i) => i.description), rawText].join('\n');
  for (const [name, patterns] of CATEGORY_RULES) {
    for (const pattern of patterns) {
      if (new RegExp(pattern, 'i').test(blob)) {
        return { value: name, confidence: 0.8 };
      }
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
  const upiApp = detectUpiApp(rawText);
  const isUpi = upiApp != null || UPI_CHROME.test(rawText);
  const amount = extractAmount(rawText, isUpi);
  const merchant = isUpi ? extractUpiMerchant(rawText) : extractMerchant(rawText);
  const date = extractDate(rawText);
  const payment = extractPaymentMethod(rawText, upiApp, isUpi);
  const lineItems = isUpi ? [] : extractLineItems(rawText, amount.paise);
  const category = suggestCategory(merchant.value, lineItems, rawText);
  return {
    merchant: merchant.value,
    amountPaise: amount.paise,
    amountInr: amount.paise == null ? null : paiseToInr(amount.paise),
    date: date.value,
    source: isUpi ? 'upi' : 'receipt',
    upiApp,
    paymentMethodName: payment.value,
    suggestedCategoryName: category.value,
    lineItems,
    confidence: {
      amount: amount.confidence,
      merchant: merchant.confidence,
      date: date.confidence,
      payment: payment.confidence,
      category: category.confidence,
    },
  };
}
