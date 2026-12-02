import { inrToPaise, paiseToInr } from '../common/money';
import { Visibility } from '../common/enums';
import { Expense } from '../expenses/expense.entity';

export type MonthSnapshot = {
  visibility: Visibility;
  year: number;
  month: number;
  from: string;
  to: string;
  currency: 'INR';
  totalInr: string;
  count: number;
  byCategory: { key: string; amountInr: string }[];
  byPaymentMethod: { key: string; amountInr: string }[];
  lines: {
    id: string;
    title: string | null;
    merchant: string | null;
    amountInr: string;
    occurredOn: string;
    categoryId: string | null;
    paymentMethodId: string | null;
  }[];
};

export function monthBounds(year: number, month: number) {
  const from = `${year}-${String(month).padStart(2, '0')}-01`;
  const last = new Date(Date.UTC(year, month, 0));
  const to = last.toISOString().slice(0, 10);
  return { from, to };
}

export function buildMonthSnapshot(args: {
  visibility: Visibility;
  year: number;
  month: number;
  expenses: Expense[];
}): MonthSnapshot {
  const { from, to } = monthBounds(args.year, args.month);
  const rows = args.expenses.filter((e) => e.visibility === args.visibility);
  const byCategory = groupSum(rows, (e) => e.categoryId ?? 'uncategorized');
  const byPaymentMethod = groupSum(rows, (e) => e.paymentMethodId ?? 'unspecified');
  return {
    visibility: args.visibility,
    year: args.year,
    month: args.month,
    from,
    to,
    currency: 'INR',
    totalInr: paiseToInr(rows.reduce((s, e) => s + inrToPaise(e.amountInr), 0)),
    count: rows.length,
    byCategory,
    byPaymentMethod,
    lines: rows.map((e) => ({
      id: e.id,
      title: e.title ?? null,
      merchant: e.merchant,
      amountInr: roundish(e.amountInr),
      occurredOn: e.occurredOn,
      categoryId: e.categoryId,
      paymentMethodId: e.paymentMethodId,
    })),
  };
}

function roundish(amount: string | number): string {
  return paiseToInr(inrToPaise(amount));
}

function groupSum(rows: Expense[], keyFn: (e: Expense) => string) {
  const map = new Map<string, number>();
  for (const row of rows) {
    const key = keyFn(row);
    map.set(key, (map.get(key) ?? 0) + inrToPaise(row.amountInr));
  }
  return [...map.entries()]
    .map(([key, paise]) => ({ key, amountInr: paiseToInr(paise) }))
    .sort((a, b) => inrToPaise(b.amountInr) - inrToPaise(a.amountInr));
}
