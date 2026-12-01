import { Injectable } from '@nestjs/common';
import { inrToPaise, paiseToInr } from '../common/money';
import { Expense } from '../expenses/expense.entity';
import { ExpensesService } from '../expenses/expenses.service';

export type InsightRange = 'today' | 'month' | 'year';

@Injectable()
export class InsightsService {
  constructor(private readonly expensesService: ExpensesService) {}

  async dashboard(userId: string, range: InsightRange = 'month') {
    const { from, to, label } = rangeBounds(range);
    const rows = await this.expensesService
      .visibleQuery(userId)
      .andWhere('e.occurred_on >= :from', { from })
      .andWhere('e.occurred_on <= :to', { to })
      .getMany();
    const personal = rows.filter((e) => e.visibility === 'personal');
    const shared = rows.filter((e) => e.visibility === 'shared');
    const paidByMe = rows.filter((e) => e.paidByUserId === userId);
    return {
      range: label,
      from,
      to,
      currency: 'INR',
      totalInr: sumInr(rows),
      personalInr: sumInr(personal),
      sharedInr: sumInr(shared),
      paidByMeInr: sumInr(paidByMe),
      count: rows.length,
    };
  }

  async byCategory(userId: string, range: InsightRange = 'month') {
    const { from, to } = rangeBounds(range);
    const rows = await this.expensesService
      .visibleQuery(userId)
      .andWhere('e.occurred_on >= :from', { from })
      .andWhere('e.occurred_on <= :to', { to })
      .getMany();
    return groupSum(rows, (e) => e.categoryId ?? 'uncategorized');
  }

  async byPaymentMethod(userId: string, range: InsightRange = 'month') {
    const { from, to } = rangeBounds(range);
    const rows = await this.expensesService
      .visibleQuery(userId)
      .andWhere('e.occurred_on >= :from', { from })
      .andWhere('e.occurred_on <= :to', { to })
      .getMany();
    return groupSum(rows, (e) => e.paymentMethodId ?? 'unspecified');
  }

  async byNecessity(userId: string, range: InsightRange = 'month') {
    const { from, to } = rangeBounds(range);
    const rows = await this.expensesService
      .visibleQuery(userId)
      .andWhere('e.occurred_on >= :from', { from })
      .andWhere('e.occurred_on <= :to', { to })
      .getMany();
    return groupSum(rows, (e) => e.necessity);
  }

  async merchants(userId: string, range: InsightRange = 'month') {
    const { from, to } = rangeBounds(range);
    const rows = await this.expensesService
      .visibleQuery(userId)
      .andWhere('e.occurred_on >= :from', { from })
      .andWhere('e.occurred_on <= :to', { to })
      .getMany();
    return groupSum(rows, (e) => e.merchant?.trim() || 'Unknown').slice(0, 10);
  }
}

function sumInr(rows: Expense[]): string {
  return paiseToInr(rows.reduce((s, e) => s + inrToPaise(e.amountInr), 0));
}

function groupSum(rows: Expense[], keyFn: (e: Expense) => string) {
  const map = new Map<string, number>();
  for (const row of rows) {
    const key = keyFn(row);
    map.set(key, (map.get(key) ?? 0) + inrToPaise(row.amountInr));
  }
  return [...map.entries()]
    .map(([key, paise]) => ({ key, amountInr: paiseToInr(paise) }))
    .sort((a, b) => inrToPaise(b.amountInr) - inrToPaise(a.amountInr));
}

export function rangeBounds(range: InsightRange, now = new Date()) {
  const iso = now.toISOString().slice(0, 10);
  if (range === 'today') {
    return { from: iso, to: iso, label: 'today' as const };
  }
  if (range === 'year') {
    const year = now.getUTCFullYear();
    return { from: `${year}-01-01`, to: iso, label: 'year' as const };
  }
  const year = now.getUTCFullYear();
  const month = String(now.getUTCMonth() + 1).padStart(2, '0');
  return { from: `${year}-${month}-01`, to: iso, label: 'month' as const };
}
