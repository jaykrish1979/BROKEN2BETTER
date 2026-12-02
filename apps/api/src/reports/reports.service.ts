import { ConflictException, Injectable } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { IsNull, Repository } from 'typeorm';
import { Visibility } from '../common/enums';
import { ExpensesService } from '../expenses/expenses.service';
import { buildMonthSnapshot, monthBounds } from './report-snapshot';
import { MonthlyReport } from './monthly-report.entity';

@Injectable()
export class ReportsService {
  constructor(
    @InjectRepository(MonthlyReport) private readonly reports: Repository<MonthlyReport>,
    private readonly expenses: ExpensesService,
  ) {}

  async month(userId: string, year: number, month: number) {
    return {
      year,
      month,
      personal: await this.section(userId, year, month, 'personal'),
      roavan: await this.section(userId, year, month, 'shared'),
    };
  }

  async close(userId: string, year: number, month: number, visibility: Visibility) {
    const existing = await this.findRow(userId, year, month, visibility);
    if (existing?.status === 'closed') {
      throw new ConflictException('That month is already closed');
    }
    const live = await this.liveSnapshot(userId, year, month, visibility);
    const row = existing ?? this.reports.create({
      visibility,
      ownerId: visibility === 'personal' ? userId : null,
      year,
      month,
      status: 'open',
      snapshot: {},
    });
    row.status = 'closed';
    row.snapshot = live;
    row.closedAt = new Date();
    row.closedBy = userId;
    return this.reports.save(row);
  }

  private async section(userId: string, year: number, month: number, visibility: Visibility) {
    const row = await this.findRow(userId, year, month, visibility);
    if (row?.status === 'closed') {
      return {
        status: 'closed' as const,
        closedAt: row.closedAt,
        closedBy: row.closedBy,
        snapshot: row.snapshot,
      };
    }
    return {
      status: 'open' as const,
      closedAt: null,
      closedBy: null,
      snapshot: await this.liveSnapshot(userId, year, month, visibility),
    };
  }

  private async liveSnapshot(userId: string, year: number, month: number, visibility: Visibility) {
    const { from, to } = monthBounds(year, month);
    const expenses = await this.expenses.listForRange(userId, from, to, visibility);
    return buildMonthSnapshot({ visibility, year, month, expenses });
  }

  private findRow(userId: string, year: number, month: number, visibility: Visibility) {
    if (visibility === 'personal') {
      return this.reports.findOne({ where: { ownerId: userId, year, month, visibility: 'personal' } });
    }
    return this.reports.findOne({
      where: { year, month, visibility: 'shared', ownerId: IsNull() },
    });
  }
}
