import { Injectable } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { ExpensesService } from '../expenses/expenses.service';
import { TripMember } from '../trips/trip-member.entity';
import { Trip } from '../trips/trip.entity';

@Injectable()
export class SearchService {
  constructor(
    private readonly expenses: ExpensesService,
    @InjectRepository(Trip) private readonly trips: Repository<Trip>,
    @InjectRepository(TripMember) private readonly members: Repository<TripMember>,
  ) {}

  async search(userId: string, q: string) {
    const term = q.trim();
    if (!term) return { expenses: [], trips: [], merchants: [] };
    const expensePage = await this.expenses.search(userId, { q: term, limit: 20 });
    const memberships = await this.members.find({ where: { userId } });
    const tripIds = memberships.map((m) => m.tripId);
    const trips =
      tripIds.length === 0
        ? []
        : await this.trips
            .createQueryBuilder('t')
            .where('t.id IN (:...tripIds)', { tripIds })
            .andWhere('t.deleted_at IS NULL')
            .andWhere('(t.name ILIKE :q OR t.place ILIKE :q OR t.notes ILIKE :q)', {
              q: `%${term}%`,
            })
            .take(20)
            .getMany();
    const merchants = [
      ...new Set(
        expensePage.items
          .map((e) => e.merchant)
          .filter((m): m is string => Boolean(m && m.toLowerCase().includes(term.toLowerCase()))),
      ),
    ];
    return { expenses: expensePage.items, trips, merchants };
  }
}
