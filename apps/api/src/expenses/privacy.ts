/**
 * Personal expenses are visible only to their owner.
 * Jayan never sees Shinoj's personal lines; Shinoj never sees Jayan's.
 * Super-admin APIs (Jayan and Shinoj) never return personal lines — only Roavan (shared) expenses.
 */
export const ROAVAN_GROUP_NAME = 'Roavan';

export type ExpensePrivacyView = {
  visibility: string;
  ownerId: string;
  participantIds?: string[];
};

export type ExpenseViewer = {
  id: string;
  isSuperAdmin?: boolean;
};

export type ShareLine = { userId: string; shareAmountInr: string };

export function isPersonalExpense(expense: { visibility: string }): boolean {
  return expense.visibility === 'personal';
}

export function isForeignPersonalExpense(
  viewerId: string,
  expense: ExpensePrivacyView,
): boolean {
  return expense.visibility === 'personal' && expense.ownerId !== viewerId;
}

/** Regular app: personal = owner only; shared/Roavan = participants. Super-admin does not unlock personal. */
export function canSeeExpense(viewer: ExpenseViewer, expense: ExpensePrivacyView): boolean {
  if (expense.visibility === 'personal') {
    return expense.ownerId === viewer.id;
  }
  if (viewer.isSuperAdmin) return true;
  return (expense.participantIds ?? []).includes(viewer.id);
}

/** Admin console: shared/Roavan only. Never personal, including the admin's own. */
export function canAdminSeeExpense(expense: { visibility: string }): boolean {
  return expense.visibility === 'shared';
}

export const ADMIN_EXPENSE_VISIBILITY_SQL = `e.visibility = 'shared'`;

/** Per-line Roavan view: total, each share, who paid, who owes whom. */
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
    group: ROAVAN_GROUP_NAME,
    totalInr: String(expense.amountInr),
    paidByUserId: expense.paidByUserId,
    shares: participants.map((p) => ({
      userId: p.userId,
      shareAmountInr: String(p.shareAmountInr),
    })),
    owes,
  };
}

export function stripPersonalExpenses<T extends { visibility: string }>(rows: T[]): T[] {
  return rows.filter((row) => !isPersonalExpense(row));
}
