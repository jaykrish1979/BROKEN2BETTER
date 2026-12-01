import { describe, expect, it } from 'vitest';
import { isPartnerSuperAdmin, rejectPersonalLines, roavanBreakdown } from './privacy';

const jayan = '11111111-1111-4111-8111-111111111111';
const shinoj = '22222222-2222-4222-8222-222222222222';

describe('admin PWA personal-line filter', () => {
  it('drops Jayan and Shinoj personal expenses from admin lists', () => {
    const rows = rejectPersonalLines([
      { id: '1', visibility: 'personal', ownerId: jayan, merchant: 'Local tiffin' },
      { id: '2', visibility: 'personal', ownerId: shinoj, merchant: 'HP Petrol Pump' },
      { id: '3', visibility: 'shared', ownerId: jayan, merchant: 'Saffron Kitchen' },
    ]);
    expect(rows).toHaveLength(1);
    expect(rows[0].merchant).toBe('Saffron Kitchen');
  });

  it('recognizes both partners as super-admins even without the API flag', () => {
    expect(isPartnerSuperAdmin({ email: 'jayan@jasp.local' })).toBe(true);
    expect(isPartnerSuperAdmin({ email: 'shinoj@jasp.local' })).toBe(true);
    expect(isPartnerSuperAdmin({ id: shinoj })).toBe(true);
    expect(isPartnerSuperAdmin({ email: 'friend@jasp.local' })).toBe(false);
  });

  it('shows Roavan total, shares, payer, and who owes whom', () => {
    const view = roavanBreakdown(
      { amountInr: '766.50', paidByUserId: jayan },
      [
        { userId: jayan, shareAmountInr: '383.25' },
        { userId: shinoj, shareAmountInr: '383.25' },
      ],
    );
    expect(view.group).toBe('Roavan');
    expect(view.totalInr).toBe('766.50');
    expect(view.owes).toEqual([{ fromUserId: shinoj, toUserId: jayan, amountInr: '383.25' }]);
  });
});
