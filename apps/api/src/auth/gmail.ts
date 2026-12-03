const GMAIL = /^[a-z0-9._%+-]+@(gmail|googlemail)\.com$/i;

export function normalizeEmail(email: string): string {
  return email.trim().toLowerCase();
}

export function isGmailAddress(email: string): boolean {
  return GMAIL.test(normalizeEmail(email));
}
