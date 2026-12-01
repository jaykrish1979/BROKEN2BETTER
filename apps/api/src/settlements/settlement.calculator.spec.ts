import { netBalances, simplifyDebts } from './settlement.calculator';

const jayan = '11111111-1111-4111-8111-111111111111';
const shinoj = '22222222-2222-4222-8222-222222222222';

describe('settlement calculator', () => {
  it('Jayan paid 1000 equally → Shinoj owes 500', () => {
    const nets = netBalances(
      [jayan, shinoj],
      [
        {
          paidByUserId: jayan,
          participants: [
            { userId: jayan, shareAmountInr: '500.00' },
            { userId: shinoj, shareAmountInr: '500.00' },
          ],
        },
      ],
      [],
    );
    const map = Object.fromEntries(nets.map((n) => [n.userId, n.netInr]));
    expect(map[jayan]).toBe('500.00');
    expect(map[shinoj]).toBe('-500.00');
    expect(simplifyDebts(nets)).toEqual([
      { fromUserId: shinoj, toUserId: jayan, amountInr: '500.00' },
    ]);
  });

  it('recorded settlement zeros the suggested transfer', () => {
    const expenses = [
      {
        paidByUserId: jayan,
        participants: [
          { userId: jayan, shareAmountInr: '500.00' },
          { userId: shinoj, shareAmountInr: '500.00' },
        ],
      },
    ];
    const nets = netBalances(
      [jayan, shinoj],
      expenses,
      [{ fromUserId: shinoj, toUserId: jayan, amountInr: '500.00' }],
    );
    expect(simplifyDebts(nets)).toEqual([]);
  });
});
