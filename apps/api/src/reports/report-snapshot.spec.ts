import { Expense } from '../expenses/expense.entity';
import { buildMonthSnapshot, monthBounds } from './report-snapshot';

function expense(partial: Partial<Expense>): Expense {
  return {
    id: partial.id ?? 'e1',
    ownerId: '11111111-1111-4111-8111-111111111111',
    paidByUserId: '11111111-1111-4111-8111-111111111111',
    tripId: null,
    categoryId: partial.categoryId ?? 'cat-dining',
    paymentMethodId: partial.paymentMethodId ?? 'pay-upi',
    visibility: partial.visibility ?? 'personal',
    splitMethod: 'equal',
    necessity: 'necessary',
    amountInr: partial.amountInr ?? '100.00',
    currency: 'INR',
    title: partial.title ?? 'Lunch',
    merchant: partial.merchant ?? 'Cafe',
    note: null,
    distanceKm: null,
    rateInrPerKm: null,
    occurredOn: partial.occurredOn ?? '2026-12-02',
    createdAt: new Date(),
    updatedAt: new Date(),
    deletedAt: null,
  };
}

describe('monthly report snapshot', () => {
  it('bounds a month in UTC', () => {
    expect(monthBounds(2026, 2)).toEqual({ from: '2026-02-01', to: '2026-02-28' });
  });

  it('sums only the requested visibility', () => {
    const snap = buildMonthSnapshot({
      visibility: 'shared',
      year: 2026,
      month: 12,
      expenses: [
        expense({ id: 'p', visibility: 'personal', amountInr: '50.00' }),
        expense({
          id: 's',
          visibility: 'shared',
          amountInr: '80.00',
          categoryId: 'cat-fuel',
          paymentMethodId: 'pay-cash',
        }),
      ],
    });
    expect(snap.totalInr).toBe('80.00');
    expect(snap.count).toBe(1);
    expect(snap.byCategory[0]).toEqual({ key: 'cat-fuel', amountInr: '80.00' });
    expect(snap.byPaymentMethod[0]).toEqual({ key: 'pay-cash', amountInr: '80.00' });
  });
});
