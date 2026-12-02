import { inrToPaise, mileageAmountInr, paiseToInr, roundInr } from './money';

describe('INR money', () => {
  it('round-trips paise', () => {
    expect(inrToPaise('766.50')).toBe(76650);
    expect(paiseToInr(76650)).toBe('766.50');
    expect(roundInr(10.1)).toBe('10.10');
  });

  it('rejects junk', () => {
    expect(() => inrToPaise('abc')).toThrow(/Invalid INR/);
  });

  it('computes mileage as km × rate', () => {
    expect(mileageAmountInr(10, 12)).toBe('120.00');
    expect(mileageAmountInr(3.33, 12.5)).toBe('41.63');
  });
});
