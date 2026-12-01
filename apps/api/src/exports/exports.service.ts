import { Injectable } from '@nestjs/common';
import { ExpenseQueryDto } from '../expenses/dto';
import { ExpensesService } from '../expenses/expenses.service';
import { TripsService } from '../trips/trips.service';
import { buildSimplePdf } from './pdf';

@Injectable()
export class ExportsService {
  constructor(
    private readonly expenses: ExpensesService,
    private readonly trips: TripsService,
  ) {}

  async expensesPdf(userId: string, query: ExpenseQueryDto) {
    const page = await this.expenses.search(userId, { ...query, limit: 100, page: 1 });
    const lines = page.items.map(
      (e) =>
        `${e.occurredOn}  INR ${e.amountInr.padStart(10)}  ${(e.merchant ?? e.visibility).slice(0, 40)}`,
    );
    const pdf = buildSimplePdf('JASP expense export (INR)', [
      `User ${userId}`,
      `Count ${page.total}`,
      '',
      ...lines,
      '',
      'Phase 1 PDF is a simple text listing. Rich trip PDFs come later.',
    ]);
    return { filename: 'jasp-expenses.pdf', body: pdf };
  }

  async tripPdf(userId: string, tripId: string) {
    const trip = await this.trips.getVisible(userId, tripId);
    const page = await this.expenses.search(userId, { tripId, limit: 100 });
    const pdf = buildSimplePdf(`JASP trip: ${trip.name}`, [
      trip.place ?? '',
      `${trip.startsOn ?? ''} - ${trip.endsOn ?? ''}`,
      '',
      ...page.items.map(
        (e) => `${e.occurredOn}  INR ${e.amountInr.padStart(10)}  ${e.merchant ?? ''}`,
      ),
    ]);
    return { filename: `jasp-trip-${tripId}.pdf`, body: pdf };
  }
}
