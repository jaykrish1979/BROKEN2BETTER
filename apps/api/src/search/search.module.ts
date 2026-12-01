import { Module } from '@nestjs/common';
import { TypeOrmModule } from '@nestjs/typeorm';
import { ExpensesModule } from '../expenses/expenses.module';
import { TripMember } from '../trips/trip-member.entity';
import { Trip } from '../trips/trip.entity';
import { SearchController } from './search.controller';
import { SearchService } from './search.service';

@Module({
  imports: [TypeOrmModule.forFeature([Trip, TripMember]), ExpensesModule],
  controllers: [SearchController],
  providers: [SearchService],
})
export class SearchModule {}
