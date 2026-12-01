import { inrToPaise, paiseToInr, roundInr } from './money';

describe('INR money', () => {
  it('round-trips paise', () => {
    expect(inrToPaise('766.50')).toBe(76650);
    expect(paiseToInr(76650)).toBe('766.50');
    expect(roundInr(10.1)).toBe('10.10');
  });

  it('rejects junk', () => {
    expect(() => inrToPaise('abc')).toThrow(/Invalid INR/);
  });
});
