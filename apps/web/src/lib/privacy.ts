import { JAYAN_ID, ROAVAN, SUPER_ADMIN_EMAIL } from './constants';

export function isJayanSuperAdmin(user: { id?: string; email?: string; isSuperAdmin?: boolean } | null | undefined): boolean {
  if (!user) return false;
  if (user.isSuperAdmin) return true;
  if (user.id === JAYAN_ID) return true;
  return (user.email ?? '').toLowerCase() === SUPER_ADMIN_EMAIL;
}

export type ShareLine = { userId: string; shareAmountInr: string };

export function isPersonalExpense(expense: { visibility?: string } | null | undefined): boolean {
  return expense?.visibility === 'personal';
}

/** Defense in depth for the admin UI: drop any personal line the API should never have sent. */
export function rejectPersonalLines<T extends { visibility?: string }>(rows: T[] | undefined | null): T[] {
  return (rows ?? []).filter((row) => !isPersonalExpense(row));
}

export function roavanBreakdown(
  expense: { amountInr: string | number; paidByUserId: string },
  participants: ShareLine[],
) {
  const owes = participants
    .filter((p) => p.userId !== expense.paidByUserId)
    .map((p) => ({
      fromUserId: p.userId,
      toUserId: expense.paidByUserId,
      amountInr: String(p.shareAmountInr),
    }));
  return {
    group: ROAVAN,
    totalInr: String(expense.amountInr),
    paidByUserId: expense.paidByUserId,
    shares: participants.map((p) => ({
      userId: p.userId,
      shareAmountInr: String(p.shareAmountInr),
    })),
    owes,
  };
}
