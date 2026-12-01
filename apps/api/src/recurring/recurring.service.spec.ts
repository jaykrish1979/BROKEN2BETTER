import { advance } from './recurring.service';

describe('recurring advance', () => {
  it('steps monthly across year end', () => {
    expect(advance('2026-12-01', 'monthly')).toBe('2027-01-01');
  });

  it('steps weekly', () => {
    expect(advance('2026-12-01', 'weekly')).toBe('2026-12-08');
  });
});
