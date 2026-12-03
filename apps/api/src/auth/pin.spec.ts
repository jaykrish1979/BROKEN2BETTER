import * as bcrypt from 'bcrypt';
import { assertPin, assertPinAvailable, usersMatchingPin } from './pin';

describe('pin', () => {
  it('accepts 4–8 digits', () => {
    expect(assertPin('2468')).toBe('2468');
    expect(assertPin(' 13579 ')).toBe('13579');
  });

  it('rejects short or non-digit PINs', () => {
    expect(() => assertPin('12')).toThrow('PIN must be 4–8 digits');
    expect(() => assertPin('abcd')).toThrow('PIN must be 4–8 digits');
  });

  it('matches bcrypt pin hashes without leaking others', async () => {
    const pinHash = await bcrypt.hash('2468', 4);
    const users = [
      { id: 'a', pinHash },
      { id: 'b', pinHash: null },
      { id: 'c', pinHash: await bcrypt.hash('9999', 4) },
    ];
    const matches = await usersMatchingPin(users, '2468');
    expect(matches.map((u) => u.id)).toEqual(['a']);
  });

  it('rejects a PIN already assigned to another member', async () => {
    const users = [{ pinHash: await bcrypt.hash('2468', 4) }];
    await expect(assertPinAvailable(users, '2468')).rejects.toThrow('PIN already in use');
    await expect(assertPinAvailable(users, '1357')).resolves.toBeUndefined();
  });
});
