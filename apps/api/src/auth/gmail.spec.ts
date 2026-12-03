import { isGmailAddress, normalizeEmail } from './gmail';

describe('gmail', () => {
  it('accepts gmail and googlemail', () => {
    expect(isGmailAddress('Jayan.R@gmail.com')).toBe(true);
    expect(isGmailAddress('shinoj+jasp@googlemail.com')).toBe(true);
  });

  it('rejects non-gmail', () => {
    expect(isGmailAddress('jayan@jasp.local')).toBe(false);
    expect(isGmailAddress('friend@yahoo.com')).toBe(false);
  });

  it('normalizes case and trim', () => {
    expect(normalizeEmail('  Jay@Gmail.com ')).toBe('jay@gmail.com');
  });
});
