import { calculateSplits } from './split.calculator';

const jayan = '11111111-1111-4111-8111-111111111111';
const shinoj = '22222222-2222-4222-8222-222222222222';

describe('expense isolation rules', () => {
  it('personal expenses collapse to a single owner share', () => {
    const lines = calculateSplits({
      amountInr: '120.00',
      method: 'equal',
      participants: [{ userId: jayan }],
    });
    expect(lines).toHaveLength(1);
    expect(lines[0].userId).toBe(jayan);
    expect(lines[0].shareAmountInr).toBe('120.00');
  });

  it('shared equal split is visible to both participants by construction', () => {
    const lines = calculateSplits({
      amountInr: '80.00',
      method: 'equal',
      participants: [{ userId: jayan }, { userId: shinoj }],
    });
    expect(lines.map((l) => l.userId).sort()).toEqual([jayan, shinoj].sort());
  });
});
