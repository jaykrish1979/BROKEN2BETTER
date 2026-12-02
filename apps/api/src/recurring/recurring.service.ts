import { Injectable, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { RecurringInterval } from '../common/enums';
import { roundInr } from '../common/money';
import { CreateExpenseDto } from '../expenses/dto';
import { ExpensesService } from '../expenses/expenses.service';
import { CreateRecurringDto, UpdateRecurringDto } from './dto';
import { RecurringExpense } from './recurring-expense.entity';

@Injectable()
export class RecurringService {
  constructor(
    @InjectRepository(RecurringExpense) private readonly recurring: Repository<RecurringExpense>,
    private readonly expenses: ExpensesService,
  ) {}

  list(userId: string) {
    return this.recurring
      .createQueryBuilder('r')
      .where('r.owner_id = :userId OR r.visibility = :shared', { userId, shared: 'shared' })
      .orderBy('r.next_run_on', 'ASC')
      .getMany();
  }

  async create(userId: string, dto: CreateRecurringDto) {
    return this.recurring.save(
      this.recurring.create({
        ownerId: userId,
        paidByUserId: dto.paidByUserId ?? userId,
        categoryId: dto.categoryId ?? null,
        paymentMethodId: dto.paymentMethodId ?? null,
        visibility: dto.visibility ?? 'personal',
        splitMethod: dto.splitMethod ?? 'equal',
        necessity: dto.necessity ?? 'necessary',
        amountInr: roundInr(dto.amountInr),
        merchant: dto.merchant ?? null,
        note: dto.note ?? null,
        interval: dto.interval,
        nextRunOn: dto.nextRunOn.slice(0, 10),
        isActive: true,
        participants: dto.participants ?? null,
      }),
    );
  }

  async update(userId: string, id: string, dto: UpdateRecurringDto) {
    const row = await this.owned(userId, id);
    if (dto.amountInr != null) row.amountInr = roundInr(dto.amountInr);
    if (dto.interval) row.interval = dto.interval;
    if (dto.nextRunOn) row.nextRunOn = dto.nextRunOn.slice(0, 10);
    if (dto.isActive != null) row.isActive = dto.isActive;
    if (dto.merchant !== undefined) row.merchant = dto.merchant ?? null;
    if (dto.note !== undefined) row.note = dto.note ?? null;
    return this.recurring.save(row);
  }

  async remove(userId: string, id: string) {
    await this.owned(userId, id);
    await this.recurring.delete(id);
    return { ok: true };
  }

  async generate(userId: string, id: string) {
    const row = await this.owned(userId, id);
    const expense = await this.materialize(userId, row);
    const today = new Date().toISOString().slice(0, 10);
    row.lastGeneratedOn = today;
    row.nextRunOn = advance(row.nextRunOn, row.interval);
    await this.recurring.save(row);
    return { recurring: row, expense };
  }

  async runDue(userId: string) {
    const today = new Date().toISOString().slice(0, 10);
    const due = await this.recurring.find({ where: { ownerId: userId, isActive: true } });
    const created = [];
    for (const row of due.filter((r) => r.nextRunOn <= today)) {
      created.push(await this.generate(userId, row.id));
    }
    return { generated: created.length, items: created };
  }

  private async materialize(userId: string, row: RecurringExpense) {
    const dto: CreateExpenseDto = {
      amountInr: Number(row.amountInr),
      visibility: row.visibility,
      splitMethod: row.splitMethod,
      necessity: row.necessity,
      paidByUserId: row.paidByUserId,
      categoryId: row.categoryId ?? undefined,
      paymentMethodId: row.paymentMethodId ?? undefined,
      merchant: row.merchant ?? undefined,
      note: row.note ?? undefined,
      occurredOn: new Date().toISOString().slice(0, 10),
      participants: row.participants ?? undefined,
    };
    return this.expenses.create(userId, dto);
  }

  private async owned(userId: string, id: string) {
    const row = await this.recurring
      .createQueryBuilder('r')
      .where('r.id = :id', { id })
      .andWhere('r.owner_id = :userId OR r.visibility = :shared', { userId, shared: 'shared' })
      .getOne();
    if (!row) throw new NotFoundException('Recurring expense not found');
    return row;
  }
}

export function advance(isoDate: string, interval: RecurringInterval): string {
  const d = new Date(`${isoDate}T00:00:00.000Z`);
  if (interval === 'daily') d.setUTCDate(d.getUTCDate() + 1);
  else if (interval === 'weekly') d.setUTCDate(d.getUTCDate() + 7);
  else if (interval === 'monthly') d.setUTCMonth(d.getUTCMonth() + 1);
  else d.setUTCFullYear(d.getUTCFullYear() + 1);
  return d.toISOString().slice(0, 10);
}
