import { Controller, Get, Query } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { CurrentUserId } from '../auth/current-user.decorator';
import { InsightRange, InsightsService } from './insights.service';

@ApiTags('insights')
@ApiBearerAuth()
@Controller('insights')
export class InsightsController {
  constructor(private readonly insights: InsightsService) {}

  @Get('dashboard')
  dashboard(@CurrentUserId() userId: string, @Query('range') range?: InsightRange) {
    return this.insights.dashboard(userId, range ?? 'month');
  }

  @Get('by-category')
  byCategory(@CurrentUserId() userId: string, @Query('range') range?: InsightRange) {
    return this.insights.byCategory(userId, range ?? 'month');
  }

  @Get('by-payment-method')
  byPaymentMethod(@CurrentUserId() userId: string, @Query('range') range?: InsightRange) {
    return this.insights.byPaymentMethod(userId, range ?? 'month');
  }

  @Get('by-necessity')
  byNecessity(@CurrentUserId() userId: string, @Query('range') range?: InsightRange) {
    return this.insights.byNecessity(userId, range ?? 'month');
  }

  @Get('by-month')
  byMonth(@CurrentUserId() userId: string, @Query('months') months?: string) {
    const n = Math.min(24, Math.max(1, Number(months ?? 6) || 6));
    return this.insights.byMonth(userId, n);
  }

  @Get('merchants')
  merchants(@CurrentUserId() userId: string, @Query('range') range?: InsightRange) {
    return this.insights.merchants(userId, range ?? 'month');
  }
}
