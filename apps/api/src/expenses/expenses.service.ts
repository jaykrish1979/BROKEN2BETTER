import { BadRequestException, ForbiddenException, Injectable, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository, SelectQueryBuilder } from 'typeorm';
import { AuditService } from '../audit/audit.service';
import { Budget } from '../budgets/budget.entity';
import { normalizePage, paginated } from '../common/pagination';
import { inrToPaise, mileageAmountInr, paiseToInr, roundInr } from '../common/money';
import { Visibility } from '../common/enums';
import { NotificationsService } from '../notifications/notifications.service';
import { TripsService } from '../trips/trips.service';
import { CreateExpenseDto, ExpenseQueryDto, UpdateExpenseDto } from './dto';
import { ExpenseParticipant } from './expense-participant.entity';
import { Expense } from './expense.entity';
import { ADMIN_EXPENSE_VISIBILITY_SQL, canAdminSeeExpense, roavanBreakdown } from './privacy';
import { calculateSplits, SplitParticipantInput } from './split.calculator';

@Injectable()
export class ExpensesService {
  constructor(
    @InjectRepository(Expense) private readonly expenses: Repository<Expense>,
    @InjectRepository(ExpenseParticipant)
    private readonly participants: Repository<ExpenseParticipant>,
    @InjectRepository(Budget) private readonly budgets: Repository<Budget>,
    private readonly trips: TripsService,
    private readonly notifications: NotificationsService,
    private readonly audit: AuditService,
  ) {}

  async create(userId: string, dto: CreateExpenseDto) {
    this.assertPersonalRules(userId, dto);
    if (dto.tripId) await this.trips.assertMember(userId, dto.tripId);
    const amountInr = resolveAmountInr(dto);
    const paidBy = dto.paidByUserId ?? userId;
    const splitMethod = dto.splitMethod ?? 'equal';
    const inputs = this.participantInputs(userId, dto.visibility, dto.participants);
    const lines = calculateSplits({
      amountInr,
      method: splitMethod,
      participants: inputs,
    });
    if (!lines.some((l) => l.userId === paidBy)) {
      throw new BadRequestException('paidByUserId must be a participant');
    }

    const expense = await this.expenses.save(
      this.expenses.create({
        ownerId: userId,
        paidByUserId: paidBy,
        tripId: dto.tripId ?? null,
        categoryId: dto.categoryId ?? null,
        paymentMethodId: dto.paymentMethodId ?? null,
        visibility: dto.visibility,
        splitMethod,
        necessity: dto.necessity ?? 'necessary',
        amountInr: roundInr(amountInr),
        currency: 'INR',
        title: dto.title ?? dto.merchant ?? null,
        merchant: dto.merchant ?? null,
        note: dto.note ?? null,
        distanceKm: dto.distanceKm != null ? roundInr(dto.distanceKm) : null,
        rateInrPerKm: dto.rateInrPerKm != null ? roundInr(dto.rateInrPerKm) : null,
        occurredOn: dto.occurredOn.slice(0, 10),
      }),
    );
    await this.replaceParticipants(expense.id, lines);
    await this.audit.record({
      actorId: userId,
      action: 'expense.create',
      entityType: 'expense',
      entityId: expense.id,
      metadata: { amountInr: expense.amountInr, visibility: expense.visibility },
    });
    await this.maybeBudgetAlerts(userId, expense);
    return this.getVisible(userId, expense.id);
  }

  async update(userId: string, id: string, dto: UpdateExpenseDto) {
    const current = await this.requireOwner(userId, id);
    return this.applyMutation(userId, current, dto);
  }

  async remove(userId: string, id: string) {
    await this.requireOwner(userId, id);
    await this.expenses.softDelete(id);
    await this.audit.record({
      actorId: userId,
      action: 'expense.delete',
      entityType: 'expense',
      entityId: id,
    });
    return { ok: true };
  }

  async getVisible(userId: string, id: string) {
    const expense = await this.visibleQuery(userId).andWhere('e.id = :id', { id }).getOne();
    if (!expense) throw new NotFoundException('Expense not found');
    return this.hydrate(expense);
  }

  async search(userId: string, query: ExpenseQueryDto) {
    return this.pageQuery(this.visibleQuery(userId), query);
  }

  async adminSearch(adminId: string, query: ExpenseQueryDto) {
    return this.pageQuery(this.adminVisibleQuery(adminId), query);
  }

  async adminGet(adminId: string, id: string) {
    return this.hydrate(await this.requireAdminVisible(adminId, id));
  }

  async adminCreate(adminId: string, dto: CreateExpenseDto) {
    if (dto.visibility === 'personal') {
      throw new ForbiddenException(
        'Super-admin only manages Roavan (shared) expenses. Personal lines stay private to their owner.',
      );
    }
    return this.create(adminId, { ...dto, visibility: 'shared' });
  }

  async adminUpdate(adminId: string, id: string, dto: UpdateExpenseDto) {
    const current = await this.requireAdminVisible(adminId, id);
    if (dto.visibility === 'personal') {
      throw new ForbiddenException(
        'Cannot convert a Roavan expense into a personal line. Personal expenses stay owner-only.',
      );
    }
    return this.applyMutation(adminId, current, { ...dto, visibility: 'shared' }, { skipTripMember: true });
  }

  async adminRemove(adminId: string, id: string) {
    await this.requireAdminVisible(adminId, id);
    await this.expenses.softDelete(id);
    await this.audit.record({
      actorId: adminId,
      action: 'expense.delete',
      entityType: 'expense',
      entityId: id,
    });
    return { ok: true };
  }

  adminVisibleQuery(_adminId?: string): SelectQueryBuilder<Expense> {
    return this.expenses
      .createQueryBuilder('e')
      .where('e.deleted_at IS NULL')
      .andWhere(ADMIN_EXPENSE_VISIBILITY_SQL);
  }

  visibleQuery(userId: string): SelectQueryBuilder<Expense> {
    return this.expenses
      .createQueryBuilder('e')
      .where('e.deleted_at IS NULL')
      .andWhere(
        `(
          (e.visibility = 'personal' AND e.owner_id = :userId)
          OR (
            e.visibility = 'shared'
            AND EXISTS (
              SELECT 1 FROM expense_participants ep
              WHERE ep.expense_id = e.id AND ep.user_id = :userId
            )
          )
        )`,
        { userId },
      );
  }

  applyFilters(qb: SelectQueryBuilder<Expense>, query: ExpenseQueryDto) {
    if (query.q) {
      qb.andWhere('(e.merchant ILIKE :q OR e.note ILIKE :q)', { q: `%${query.q}%` });
    }
    if (query.categoryId) qb.andWhere('e.category_id = :categoryId', { categoryId: query.categoryId });
    if (query.paymentMethodId) {
      qb.andWhere('e.payment_method_id = :paymentMethodId', {
        paymentMethodId: query.paymentMethodId,
      });
    }
    if (query.tripId) qb.andWhere('e.trip_id = :tripId', { tripId: query.tripId });
    if (query.visibility) qb.andWhere('e.visibility = :visibility', { visibility: query.visibility });
    if (query.necessity) qb.andWhere('e.necessity = :necessity', { necessity: query.necessity });
    if (query.paidByUserId) {
      qb.andWhere('e.paid_by_user_id = :paidByUserId', { paidByUserId: query.paidByUserId });
    }
    if (query.from) qb.andWhere('e.occurred_on >= :from', { from: query.from.slice(0, 10) });
    if (query.to) qb.andWhere('e.occurred_on <= :to', { to: query.to.slice(0, 10) });
    if (query.minAmount != null) {
      qb.andWhere('e.amount_inr >= :minAmount', { minAmount: query.minAmount });
    }
    if (query.maxAmount != null) {
      qb.andWhere('e.amount_inr <= :maxAmount', { maxAmount: query.maxAmount });
    }
    return qb;
  }

  private assertPersonalRules(userId: string, dto: CreateExpenseDto | UpdateExpenseDto) {
    if (dto.visibility === 'personal') {
      if (dto.paidByUserId && dto.paidByUserId !== userId) {
        throw new BadRequestException('Personal expenses must be paid by the owner');
      }
      if (dto.participants && dto.participants.some((p) => p.userId !== userId)) {
        throw new BadRequestException('Personal expenses cannot include other participants');
      }
    }
    if (dto.visibility === 'shared') {
      const ids = dto.participants?.map((p) => p.userId) ?? [];
      if (ids.length < 2) {
        throw new BadRequestException('Shared expenses need at least two participants');
      }
    }
  }

  private participantInputs(
    userId: string,
    visibility: string,
    participants?: SplitParticipantInput[],
  ): SplitParticipantInput[] {
    if (visibility === 'personal') {
      return [{ userId, percentage: 100, shares: 1 }];
    }
    if (!participants?.length) {
      throw new BadRequestException('Shared expenses require participants');
    }
    return participants;
  }

  private async replaceParticipants(
    expenseId: string,
    lines: { userId: string; shareAmountInr: string; percentage: string | null; shares: string | null }[],
  ) {
    await this.participants.delete({ expenseId });
    await this.participants.save(
      lines.map((line) =>
        this.participants.create({
          expenseId,
          userId: line.userId,
          shareAmountInr: line.shareAmountInr,
          percentage: line.percentage,
          shares: line.shares,
        }),
      ),
    );
  }

  private async pageQuery(qb: SelectQueryBuilder<Expense>, query: ExpenseQueryDto) {
    const { page, limit, skip } = normalizePage(query);
    const filtered = this.applyFilters(qb, query);
    const [items, total] = await filtered
      .orderBy('e.occurred_on', 'DESC')
      .addOrderBy('e.created_at', 'DESC')
      .skip(skip)
      .take(limit)
      .getManyAndCount();
    const withParts = await Promise.all(items.map((e) => this.hydrate(e)));
    return paginated(withParts, total, page, limit);
  }

  private async hydrate(expense: Expense) {
    const parts = await this.participants.find({ where: { expenseId: expense.id } });
    const base = { ...expense, participants: parts };
    if (expense.visibility !== 'shared') return base;
    return { ...base, ...roavanBreakdown(expense, parts) };
  }

  private async applyMutation(
    actorId: string,
    current: Expense,
    dto: UpdateExpenseDto,
    opts?: { skipTripMember?: boolean },
  ) {
    if (dto.tripId && !opts?.skipTripMember) await this.trips.assertMember(actorId, dto.tripId);
    const visibility = dto.visibility ?? current.visibility;
    const distanceKm =
      dto.distanceKm !== undefined
        ? dto.distanceKm
        : current.distanceKm != null
          ? Number(current.distanceKm)
          : undefined;
    const rateInrPerKm =
      dto.rateInrPerKm !== undefined
        ? dto.rateInrPerKm
        : current.rateInrPerKm != null
          ? Number(current.rateInrPerKm)
          : undefined;
    const amount = resolveAmountInr({
      amountInr: dto.amountInr ?? Number(current.amountInr),
      distanceKm: distanceKm ?? undefined,
      rateInrPerKm: rateInrPerKm ?? undefined,
    });
    const splitMethod = dto.splitMethod ?? current.splitMethod;
    const paidBy = dto.paidByUserId ?? current.paidByUserId;
    const inputs = this.participantInputs(
      current.ownerId,
      visibility,
      dto.participants ??
        (await this.participants.find({ where: { expenseId: current.id } })).map((p) => ({
          userId: p.userId,
          percentage: p.percentage != null ? Number(p.percentage) : undefined,
          amountInr: Number(p.shareAmountInr),
          shares: p.shares != null ? Number(p.shares) : undefined,
        })),
    );
    const lines = calculateSplits({ amountInr: amount, method: splitMethod, participants: inputs });
    if (!lines.some((l) => l.userId === paidBy)) {
      throw new BadRequestException('paidByUserId must be a participant');
    }

    current.paidByUserId = paidBy;
    current.tripId = dto.tripId !== undefined ? dto.tripId : current.tripId;
    current.categoryId = dto.categoryId !== undefined ? dto.categoryId : current.categoryId;
    current.paymentMethodId =
      dto.paymentMethodId !== undefined ? dto.paymentMethodId : current.paymentMethodId;
    current.visibility = visibility;
    current.splitMethod = splitMethod;
    current.necessity = dto.necessity ?? current.necessity;
    current.amountInr = roundInr(amount);
    current.title = dto.title !== undefined ? dto.title : current.title;
    current.merchant = dto.merchant !== undefined ? dto.merchant : current.merchant;
    current.note = dto.note !== undefined ? dto.note : current.note;
    current.distanceKm =
      dto.distanceKm !== undefined
        ? dto.distanceKm == null
          ? null
          : roundInr(dto.distanceKm)
        : current.distanceKm;
    current.rateInrPerKm =
      dto.rateInrPerKm !== undefined
        ? dto.rateInrPerKm == null
          ? null
          : roundInr(dto.rateInrPerKm)
        : current.rateInrPerKm;
    current.occurredOn = dto.occurredOn ? dto.occurredOn.slice(0, 10) : current.occurredOn;
    await this.expenses.save(current);
    await this.replaceParticipants(current.id, lines);
    await this.audit.record({
      actorId,
      action: 'expense.update',
      entityType: 'expense',
      entityId: current.id,
    });
    return this.hydrate(current);
  }

  private async requireAdminVisible(_adminId: string, id: string) {
    const expense = await this.expenses.findOne({ where: { id } });
    if (!expense || expense.deletedAt) throw new NotFoundException('Expense not found');
    if (!canAdminSeeExpense(expense)) {
      throw new NotFoundException('Expense not found');
    }
    return expense;
  }

  private async requireOwner(userId: string, id: string) {
    const expense = await this.expenses.findOne({ where: { id } });
    if (!expense) throw new NotFoundException('Expense not found');
    if (expense.ownerId !== userId) {
      throw new ForbiddenException('Only the expense owner can change this record');
    }
    return expense;
  }

  private async maybeBudgetAlerts(userId: string, expense: Expense) {
    const occurred = new Date(expense.occurredOn);
    const year = occurred.getUTCFullYear();
    const month = occurred.getUTCMonth() + 1;
    const personal = await this.budgets.find({
      where: { ownerId: userId, year, month, visibility: 'personal' },
    });
    const shared = await this.budgets.find({ where: { year, month, visibility: 'shared' } });
    const matches = [...personal, ...shared].filter((b) => b.visibility === expense.visibility);
    if (matches.length === 0) return;
    for (const budget of matches) {
      if (budget.categoryId && budget.categoryId !== expense.categoryId) continue;
      const spentPaise = await this.spentInMonth(
        userId,
        year,
        month,
        budget.categoryId,
        budget.visibility,
      );
      const cap = inrToPaise(budget.amountInr);
      if (cap <= 0) continue;
      const pct = (spentPaise / cap) * 100;
      if (pct >= 100) {
        await this.notifications.create({
          userId,
          kind: 'budget_100',
          title: 'Budget reached',
          body: `You have used ${pct.toFixed(0)}% of this month's ${budget.categoryId ? 'category' : 'overall'} budget (₹${paiseToInr(spentPaise)} / ₹${budget.amountInr}).`,
          payload: { budgetId: budget.id, percent: pct },
        });
      } else if (pct >= budget.warnAtPercent) {
        await this.notifications.create({
          userId,
          kind: 'budget_80',
          title: 'Budget warning',
          body: `You have used ${pct.toFixed(0)}% of this month's budget (₹${paiseToInr(spentPaise)} / ₹${budget.amountInr}).`,
          payload: { budgetId: budget.id, percent: pct },
        });
      }
    }
  }

  async spentInMonth(
    userId: string,
    year: number,
    month: number,
    categoryId: string | null,
    visibility?: Visibility,
  ) {
    const from = `${year}-${String(month).padStart(2, '0')}-01`;
    const toDate = new Date(Date.UTC(year, month, 0));
    const to = toDate.toISOString().slice(0, 10);
    const qb = this.visibleQuery(userId)
      .andWhere('e.occurred_on >= :from', { from })
      .andWhere('e.occurred_on <= :to', { to });
    if (visibility === 'personal') {
      qb.andWhere("e.visibility = 'personal'").andWhere('e.owner_id = :ownerId', { ownerId: userId });
    } else if (visibility === 'shared') {
      qb.andWhere("e.visibility = 'shared'");
    } else {
      qb.andWhere('e.owner_id = :ownerId', { ownerId: userId });
    }
    const all = await qb.getMany();
    const filtered = categoryId ? all.filter((e) => e.categoryId === categoryId) : all;
    return filtered.reduce((s, e) => s + inrToPaise(e.amountInr), 0);
  }

  /** Roavan-only spend. Never includes personal lines. */
  async spentSharedInMonth(year: number, month: number, categoryId: string | null) {
    const from = `${year}-${String(month).padStart(2, '0')}-01`;
    const toDate = new Date(Date.UTC(year, month, 0));
    const to = toDate.toISOString().slice(0, 10);
    const all = await this.adminVisibleQuery()
      .andWhere('e.occurred_on >= :from', { from })
      .andWhere('e.occurred_on <= :to', { to })
      .getMany();
    const filtered = categoryId ? all.filter((e) => e.categoryId === categoryId) : all;
    return filtered.reduce((s, e) => s + inrToPaise(e.amountInr), 0);
  }

  async listForRange(userId: string, from: string, to: string, visibility?: Visibility) {
    const qb = this.visibleQuery(userId)
      .andWhere('e.occurred_on >= :from', { from })
      .andWhere('e.occurred_on <= :to', { to });
    if (visibility) qb.andWhere('e.visibility = :visibility', { visibility });
    return qb.orderBy('e.occurred_on', 'DESC').getMany();
  }
}

function resolveAmountInr(dto: {
  amountInr?: number;
  distanceKm?: number | null;
  rateInrPerKm?: number | null;
}): number {
  if (dto.distanceKm != null && dto.rateInrPerKm != null) {
    return Number(mileageAmountInr(dto.distanceKm, dto.rateInrPerKm));
  }
  if (dto.amountInr == null) {
    throw new BadRequestException('amountInr or mileage km × rate is required');
  }
  return dto.amountInr;
}
