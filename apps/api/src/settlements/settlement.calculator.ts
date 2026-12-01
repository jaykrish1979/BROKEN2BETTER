import { inrToPaise, paiseToInr } from '../common/money';

export type LedgerExpense = {
  paidByUserId: string;
  participants: { userId: string; shareAmountInr: string }[];
};

export type LedgerSettlement = {
  fromUserId: string;
  toUserId: string;
  amountInr: string;
};

export type NetBalance = {
  userId: string;
  netInr: string;
};

export type SuggestedTransfer = {
  fromUserId: string;
  toUserId: string;
  amountInr: string;
};

/**
 * Net[user] = amount paid to merchants − own shares + money received − money paid back.
 * Positive net means others owe this user.
 */
export function netBalances(
  userIds: string[],
  expenses: LedgerExpense[],
  settlements: LedgerSettlement[],
): NetBalance[] {
  const net = new Map<string, number>(userIds.map((id) => [id, 0]));
  const ensure = (id: string) => {
    if (!net.has(id)) net.set(id, 0);
  };

  for (const expense of expenses) {
    ensure(expense.paidByUserId);
    const paid = expense.participants.reduce((s, p) => s + inrToPaise(p.shareAmountInr), 0);
    net.set(expense.paidByUserId, (net.get(expense.paidByUserId) ?? 0) + paid);
    for (const p of expense.participants) {
      ensure(p.userId);
      net.set(p.userId, (net.get(p.userId) ?? 0) - inrToPaise(p.shareAmountInr));
    }
  }

  for (const s of settlements) {
    ensure(s.fromUserId);
    ensure(s.toUserId);
    const paise = inrToPaise(s.amountInr);
    net.set(s.fromUserId, (net.get(s.fromUserId) ?? 0) + paise);
    net.set(s.toUserId, (net.get(s.toUserId) ?? 0) - paise);
  }

  return [...net.entries()].map(([userId, paise]) => ({
    userId,
    netInr: paiseToInr(paise),
  }));
}

/** Greedy simplify: debtors pay creditors until nets are zero. */
export function simplifyDebts(balances: NetBalance[]): SuggestedTransfer[] {
  const debtors: { userId: string; paise: number }[] = [];
  const creditors: { userId: string; paise: number }[] = [];
  for (const b of balances) {
    const paise = inrToPaise(b.netInr);
    if (paise < 0) debtors.push({ userId: b.userId, paise: -paise });
    else if (paise > 0) creditors.push({ userId: b.userId, paise });
  }

  const transfers: SuggestedTransfer[] = [];
  let i = 0;
  let j = 0;
  while (i < debtors.length && j < creditors.length) {
    const pay = Math.min(debtors[i].paise, creditors[j].paise);
    if (pay > 0) {
      transfers.push({
        fromUserId: debtors[i].userId,
        toUserId: creditors[j].userId,
        amountInr: paiseToInr(pay),
      });
    }
    debtors[i].paise -= pay;
    creditors[j].paise -= pay;
    if (debtors[i].paise === 0) i += 1;
    if (creditors[j].paise === 0) j += 1;
  }
  return transfers;
}
