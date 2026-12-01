import { PHASE1_USERS } from '../users/phase1-users';

export const SUPER_ADMIN_EMAIL = (
  process.env.SUPER_ADMIN_EMAIL ?? PHASE1_USERS.jayan.email
).toLowerCase();

export const SUPER_ADMIN_ID = PHASE1_USERS.jayan.id;

/** Jayan is the Phase 1 super-admin. Personal expenses stay owner-only even for this role. */
export function isSuperAdminUser(user: { id?: string; email?: string } | null | undefined): boolean {
  if (!user) return false;
  if (user.id === SUPER_ADMIN_ID) return true;
  return (user.email ?? '').trim().toLowerCase() === SUPER_ADMIN_EMAIL;
}
