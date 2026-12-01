import { PHASE1_USERS } from '../users/phase1-users';

export const PARTNER_ADMINS = [PHASE1_USERS.jayan, PHASE1_USERS.shinoj] as const;

export const SUPER_ADMIN_IDS = new Set<string>(PARTNER_ADMINS.map((p) => p.id));

function extraAdminEmails(): string[] {
  const raw = process.env.SUPER_ADMIN_EMAILS ?? process.env.SUPER_ADMIN_EMAIL ?? '';
  return raw
    .split(',')
    .map((value) => value.trim().toLowerCase())
    .filter(Boolean);
}

export function superAdminEmails(): Set<string> {
  return new Set([...PARTNER_ADMINS.map((p) => p.email.toLowerCase()), ...extraAdminEmails()]);
}

/** Jayan and Shinoj are equal partner super-admins. Personal expenses stay owner-only. */
export function isSuperAdminUser(user: { id?: string; email?: string } | null | undefined): boolean {
  if (!user) return false;
  if (user.id && SUPER_ADMIN_IDS.has(user.id)) return true;
  const email = (user.email ?? '').trim().toLowerCase();
  return email.length > 0 && superAdminEmails().has(email);
}
