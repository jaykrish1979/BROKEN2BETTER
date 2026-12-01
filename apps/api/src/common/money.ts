/** INR stored as NUMERIC(14,2). Arithmetic uses integer paise. */

export function inrToPaise(amount: string | number): number {
  const asString =
    typeof amount === 'number' ? amount.toFixed(2) : String(amount).trim();
  const match = asString.match(/^(-?)(\d+)(?:\.(\d{1,2}))?$/);
  if (!match) {
    throw new Error(`Invalid INR amount: ${amount}`);
  }
  const sign = match[1] === '-' ? -1 : 1;
  const rupees = Number(match[2]);
  const paise = Number((match[3] ?? '0').padEnd(2, '0'));
  return sign * (rupees * 100 + paise);
}

export function paiseToInr(paise: number): string {
  const sign = paise < 0 ? '-' : '';
  const abs = Math.abs(Math.round(paise));
  const rupees = Math.floor(abs / 100);
  const rem = abs % 100;
  return `${sign}${rupees}.${String(rem).padStart(2, '0')}`;
}

export function roundInr(amount: string | number): string {
  return paiseToInr(inrToPaise(amount));
}
