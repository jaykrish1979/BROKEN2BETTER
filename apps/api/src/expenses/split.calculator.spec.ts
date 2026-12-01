import { calculateSplits } from './split.calculator';

const jayan = '11111111-1111-4111-8111-111111111111';
const shinoj = '22222222-2222-4222-8222-222222222222';

describe('calculateSplits', () => {
  it('splits equally and keeps leftover paise on the first participant', () => {
    const lines = calculateSplits({
      amountInr: '100.00',
      method: 'equal',
      participants: [{ userId: jayan }, { userId: shinoj }],
    });
    expect(lines.map((l) => l.shareAmountInr)).toEqual(['50.00', '50.00']);
  });

  it('gives leftover paise to the first person on odd totals', () => {
    const lines = calculateSplits({
      amountInr: '100.01',
      method: 'equal',
      participants: [{ userId: jayan }, { userId: shinoj }],
    });
    expect(lines.map((l) => l.shareAmountInr)).toEqual(['50.01', '50.00']);
  });

  it('splits by percentage and assigns remainder to the last person', () => {
    const lines = calculateSplits({
      amountInr: '1000.00',
      method: 'percentage',
      participants: [
        { userId: jayan, percentage: 70 },
        { userId: shinoj, percentage: 30 },
      ],
    });
    expect(lines.map((l) => l.shareAmountInr)).toEqual(['700.00', '300.00']);
  });

  it('rejects percentages that do not sum to 100', () => {
    expect(() =>
      calculateSplits({
        amountInr: '100',
        method: 'percentage',
        participants: [
          { userId: jayan, percentage: 40 },
          { userId: shinoj, percentage: 40 },
        ],
      }),
    ).toThrow(/sum to 100/);
  });

  it('accepts custom amounts that match the total', () => {
    const lines = calculateSplits({
      amountInr: '766.50',
      method: 'custom',
      participants: [
        { userId: jayan, amountInr: '400.00' },
        { userId: shinoj, amountInr: '366.50' },
      ],
    });
    expect(lines.map((l) => l.shareAmountInr)).toEqual(['400.00', '366.50']);
  });

  it('splits by shares (2:1)', () => {
    const lines = calculateSplits({
      amountInr: '300.00',
      method: 'shares',
      participants: [
        { userId: jayan, shares: 2 },
        { userId: shinoj, shares: 1 },
      ],
    });
    expect(lines.map((l) => l.shareAmountInr)).toEqual(['200.00', '100.00']);
  });
});
