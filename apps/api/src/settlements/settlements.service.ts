import { BadRequestException, ForbiddenException, Injectable } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { AuditService } from '../audit/audit.service';
import { roundInr } from '../common/money';
import { ExpenseParticipant } from '../expenses/expense-participant.entity';
import { ExpensesService } from '../expenses/expenses.service';
import { NotificationsService } from '../notifications/notifications.service';
import { CreateSettlementDto } from './dto';
import { netBalances, simplifyDebts } from './settlement.calculator';
import { Settlement } from './settlement.entity';

@Injectable()
export class SettlementsService {
  constructor(
    @InjectRepository(Settlement) private readonly settlements: Repository<Settlement>,
    @InjectRepository(ExpenseParticipant)
    private readonly participants: Repository<ExpenseParticipant>,
    private readonly expenses: ExpensesService,
    private readonly notifications: NotificationsService,
    private readonly audit: AuditService,
  ) {}

  async summary(userId: string, tripId?: string) {
    const { expenses, recorded, userIds } = await this.ledger(userId, tripId);
    const balances = netBalances(userIds, expenses, recorded);
    const suggested = simplifyDebts(balances);
    return { balances, suggested, recorded };
  }

  async suggested(userId: string, tripId?: string) {
    const summary = await this.summary(userId, tripId);
    return summary.suggested;
  }

  async list(userId: string, tripId?: string) {
    const qb = this.settlements
      .createQueryBuilder('s')
      .where('(s.from_user_id = :userId OR s.to_user_id = :userId)', { userId })
      .orderBy('s.settled_on', 'DESC');
    if (tripId) qb.andWhere('s.trip_id = :tripId', { tripId });
    return qb.getMany();
  }

  async create(userId: string, dto: CreateSettlementDto) {
    if (dto.fromUserId === dto.toUserId) {
      throw new BadRequestException('from and to must differ');
    }
    if (dto.fromUserId !== userId && dto.toUserId !== userId) {
      throw new ForbiddenException('You must be a party to the settlement');
    }
    const row = await this.settlements.save(
      this.settlements.create({
        fromUserId: dto.fromUserId,
        toUserId: dto.toUserId,
        amountInr: roundInr(dto.amountInr),
        tripId: dto.tripId ?? null,
        note: dto.note ?? null,
        settledOn: (dto.settledOn ?? new Date().toISOString()).slice(0, 10),
        createdBy: userId,
      }),
    );
    const other = dto.fromUserId === userId ? dto.toUserId : dto.fromUserId;
    await this.notifications.create({
      userId: other,
      kind: 'settlement',
      title: 'Settlement recorded',
      body: `₹${row.amountInr} settlement was recorded.`,
      payload: { settlementId: row.id },
    });
    await this.audit.record({
      actorId: userId,
      action: 'settlement.create',
      entityType: 'settlement',
      entityId: row.id,
      metadata: { amountInr: row.amountInr },
    });
    return row;
  }

  private async ledger(userId: string, tripId?: string) {
    const qb = this.expenses.visibleQuery(userId).andWhere("e.visibility = 'shared'");
    if (tripId) qb.andWhere('e.trip_id = :tripId', { tripId });
    const expenseRows = await qb.getMany();
    const userIds = new Set<string>([userId]);
    const expenses = [];
    for (const e of expenseRows) {
      const parts = await this.participants.find({ where: { expenseId: e.id } });
      parts.forEach((p) => userIds.add(p.userId));
      userIds.add(e.paidByUserId);
      expenses.push({
        paidByUserId: e.paidByUserId,
        participants: parts.map((p) => ({ userId: p.userId, shareAmountInr: p.shareAmountInr })),
      });
    }
    const recordedQb = this.settlements
      .createQueryBuilder('s')
      .where('(s.from_user_id = :userId OR s.to_user_id = :userId)', { userId });
    if (tripId) recordedQb.andWhere('s.trip_id = :tripId', { tripId });
    const recordedRows = await recordedQb.getMany();
    recordedRows.forEach((s) => {
      userIds.add(s.fromUserId);
      userIds.add(s.toUserId);
    });
    return {
      expenses,
      recorded: recordedRows.map((s) => ({
        fromUserId: s.fromUserId,
        toUserId: s.toUserId,
        amountInr: s.amountInr,
      })),
      userIds: [...userIds],
    };
  }
}
