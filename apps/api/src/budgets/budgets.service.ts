import { ConflictException, Injectable, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { Visibility } from '../common/enums';
import { inrToPaise, paiseToInr, roundInr } from '../common/money';
import { ExpensesService } from '../expenses/expenses.service';
import { Budget } from './budget.entity';
import { CreateBudgetDto, UpdateBudgetDto } from './dto';

@Injectable()
export class BudgetsService {
  constructor(
    @InjectRepository(Budget) private readonly budgets: Repository<Budget>,
    private readonly expenses: ExpensesService,
  ) {}

  list(userId: string) {
    return this.budgets
      .createQueryBuilder('b')
      .where('(b.visibility = :personal AND b.owner_id = :userId) OR b.visibility = :shared', {
        personal: 'personal',
        shared: 'shared',
        userId,
      })
      .orderBy('b.year', 'DESC')
      .addOrderBy('b.month', 'DESC')
      .getMany();
  }

  adminList() {
    return this.budgets.find({ order: { year: 'DESC', month: 'DESC' } });
  }

  async create(userId: string, dto: CreateBudgetDto) {
    const visibility: Visibility = dto.visibility ?? 'personal';
    const clashQb = this.budgets
      .createQueryBuilder('b')
      .where('b.year = :year', { year: dto.year })
      .andWhere('b.month = :month', { month: dto.month })
      .andWhere('b.visibility = :visibility', { visibility })
      .andWhere(
        dto.categoryId ? 'b.category_id = :categoryId' : 'b.category_id IS NULL',
        dto.categoryId ? { categoryId: dto.categoryId } : {},
      );
    if (visibility === 'personal') {
      clashQb.andWhere('b.owner_id = :userId', { userId });
    }
    const clash = await clashQb.getOne();
    if (clash) throw new ConflictException('Budget already exists for that month');
    return this.budgets.save(
      this.budgets.create({
        ownerId: userId,
        categoryId: dto.categoryId ?? null,
        year: dto.year,
        month: dto.month,
        amountInr: roundInr(dto.amountInr),
        warnAtPercent: dto.warnAtPercent ?? 80,
        visibility,
      }),
    );
  }

  async update(userId: string, id: string, dto: UpdateBudgetDto) {
    const row = await this.owned(userId, id);
    if (dto.amountInr != null) row.amountInr = roundInr(dto.amountInr);
    if (dto.warnAtPercent != null) row.warnAtPercent = dto.warnAtPercent;
    return this.budgets.save(row);
  }

  async remove(userId: string, id: string) {
    await this.owned(userId, id);
    await this.budgets.delete(id);
    return { ok: true };
  }

  async status(userId: string, id: string) {
    const budget = await this.owned(userId, id);
    const spentPaise = await this.expenses.spentInMonth(
      userId,
      budget.year,
      budget.month,
      budget.categoryId,
      budget.visibility,
    );
    const cap = inrToPaise(budget.amountInr);
    const percent = cap === 0 ? 0 : (spentPaise / cap) * 100;
    return {
      budget,
      spentInr: paiseToInr(spentPaise),
      remainingInr: paiseToInr(cap - spentPaise),
      percentUsed: Number(percent.toFixed(2)),
      flagged80: percent >= budget.warnAtPercent,
      flagged100: percent >= 100,
    };
  }

  async adminCreate(adminId: string, dto: CreateBudgetDto) {
    return this.create(dto.ownerId ?? adminId, dto);
  }

  async adminUpdate(id: string, dto: UpdateBudgetDto) {
    const row = await this.budgets.findOne({ where: { id } });
    if (!row) throw new NotFoundException('Budget not found');
    if (dto.amountInr != null) row.amountInr = roundInr(dto.amountInr);
    if (dto.warnAtPercent != null) row.warnAtPercent = dto.warnAtPercent;
    return this.budgets.save(row);
  }

  async adminRemove(id: string) {
    const row = await this.budgets.findOne({ where: { id } });
    if (!row) throw new NotFoundException('Budget not found');
    await this.budgets.delete(id);
    return { ok: true };
  }

  async adminStatus(_viewerId: string, id: string) {
    const budget = await this.budgets.findOne({ where: { id } });
    if (!budget) throw new NotFoundException('Budget not found');
    const spentPaise = await this.expenses.spentSharedInMonth(
      budget.year,
      budget.month,
      budget.categoryId,
    );
    const cap = inrToPaise(budget.amountInr);
    const percent = cap === 0 ? 0 : (spentPaise / cap) * 100;
    return {
      budget,
      spentInr: paiseToInr(spentPaise),
      remainingInr: paiseToInr(cap - spentPaise),
      percentUsed: Number(percent.toFixed(2)),
      flagged80: percent >= budget.warnAtPercent,
      flagged100: percent >= 100,
      group: 'Roavan',
      isolation: 'Status uses Roavan (shared) spend only. Personal lines are never included.',
    };
  }

  private async owned(userId: string, id: string) {
    const row = await this.budgets
      .createQueryBuilder('b')
      .where('b.id = :id', { id })
      .andWhere('(b.visibility = :shared OR b.owner_id = :userId)', {
        shared: 'shared',
        userId,
      })
      .getOne();
    if (!row) throw new NotFoundException('Budget not found');
    return row;
  }
}
