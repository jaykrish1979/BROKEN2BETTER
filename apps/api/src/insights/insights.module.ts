import { Module } from '@nestjs/common';
import { ExpensesModule } from '../expenses/expenses.module';
import { InsightsController } from './insights.controller';
import { InsightsService } from './insights.service';

@Module({
  imports: [ExpensesModule],
  controllers: [InsightsController],
  providers: [InsightsService],
})
export class InsightsModule {}
