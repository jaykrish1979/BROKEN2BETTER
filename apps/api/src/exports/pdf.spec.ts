import { buildSimplePdf } from './pdf';

describe('buildSimplePdf', () => {
  it('emits a PDF header and EOF', () => {
    const buf = buildSimplePdf('JASP', ['INR 100.00 dinner']);
    const text = buf.toString('latin1');
    expect(text.startsWith('%PDF-1.4')).toBe(true);
    expect(text).toContain('%%EOF');
    expect(text).toContain('JASP');
  });
});
