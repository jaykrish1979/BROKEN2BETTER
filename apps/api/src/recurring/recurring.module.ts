import { Module } from '@nestjs/common';
import { TypeOrmModule } from '@nestjs/typeorm';
import { ExpensesModule } from '../expenses/expenses.module';
import { RecurringExpense } from './recurring-expense.entity';
import { RecurringController } from './recurring.controller';
import { RecurringService } from './recurring.service';

@Module({
  imports: [TypeOrmModule.forFeature([RecurringExpense]), ExpensesModule],
  controllers: [RecurringController],
  providers: [RecurringService],
})
export class RecurringModule {}
