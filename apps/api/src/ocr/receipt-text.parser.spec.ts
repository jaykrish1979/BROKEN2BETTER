import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { parseReceiptText } from './receipt-text.parser';

const FIXTURE_DIR = join(__dirname, '..', '..', '..', '..', 'testdata', 'receipts');

type Expected = {
  merchantContains: string;
  amountPaise: number;
  date: string;
};

const expected = JSON.parse(
  readFileSync(join(FIXTURE_DIR, 'expected.json'), 'utf8'),
) as Record<string, Expected>;

describe('parseReceiptText (INR fixtures)', () => {
  for (const [file, want] of Object.entries(expected)) {
    it(`parses ${file}`, () => {
      const raw = readFileSync(join(FIXTURE_DIR, file), 'utf8');
      const got = parseReceiptText(raw);
      expect(got.merchant ?? '').toEqual(expect.stringContaining(want.merchantContains));
      expect(got.amountPaise).toBe(want.amountPaise);
      expect(got.date).toBe(want.date);
      expect(got.confidence.amount).toBeGreaterThan(0.5);
    });
  }

  it('ignores GSTIN-like tokens and prefers Grand Total', () => {
    const got = parseReceiptText(
      'GSTIN 29AAAAA0000A1Z5\nItem 100.00\nGrand Total ₹250.00\n',
    );
    expect(got.amountInr).toBe('250.00');
  });

  it('returns nulls for empty text', () => {
    const got = parseReceiptText('   \n');
    expect(got.merchant).toBeNull();
    expect(got.amountPaise).toBeNull();
    expect(got.date).toBeNull();
  });

  it('parses a Google Pay screenshot', () => {
    const got = parseReceiptText(
      readFileSync(join(FIXTURE_DIR, 'gpay-upi.txt'), 'utf8'),
    );
    expect(got.source).toBe('upi');
    expect(got.upiApp).toBe('gpay');
    expect(got.merchant).toContain('Cafe Coffee Day');
    expect(got.amountPaise).toBe(125000);
    expect(got.paymentMethodName).toBe('Google Pay');
    expect(got.suggestedCategoryName).toBe('Dining');
    expect(got.lineItems).toEqual([]);
  });

  it('extracts restaurant line items', () => {
    const got = parseReceiptText(
      readFileSync(join(FIXTURE_DIR, 'restaurant-inr.txt'), 'utf8'),
    );
    expect(got.lineItems.map((i) => i.description)).toEqual(
      expect.arrayContaining(['Butter Chicken', 'Garlic Naan', 'Mango Lassi']),
    );
    expect(got.suggestedCategoryName).toBe('Dining');
  });
});
