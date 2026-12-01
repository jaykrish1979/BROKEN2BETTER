import { Module } from '@nestjs/common';
import { ExpensesModule } from '../expenses/expenses.module';
import { TripsModule } from '../trips/trips.module';
import { ExportsController } from './exports.controller';
import { ExportsService } from './exports.service';

@Module({
  imports: [ExpensesModule, TripsModule],
  controllers: [ExportsController],
  providers: [ExportsService],
})
export class ExportsModule {}
