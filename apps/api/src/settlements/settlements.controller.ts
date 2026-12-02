import { Body, Controller, Get, Post, Query } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { CurrentUserId } from '../auth/current-user.decorator';
import { CreateSettlementDto } from './dto';
import { SettlementsService } from './settlements.service';

@ApiTags('settlements')
@ApiBearerAuth()
@Controller('settlements')
export class SettlementsController {
  constructor(private readonly settlements: SettlementsService) {}

  @Get()
  list(@CurrentUserId() userId: string, @Query('tripId') tripId?: string) {
    return this.settlements.list(userId, tripId);
  }

  @Get('summary')
  summary(@CurrentUserId() userId: string, @Query('tripId') tripId?: string) {
    return this.settlements.summary(userId, tripId);
  }

  @Get('suggested')
  suggested(@CurrentUserId() userId: string, @Query('tripId') tripId?: string) {
    return this.settlements.suggested(userId, tripId);
  }

  @Post('settle-up')
  settleUp(@CurrentUserId() userId: string) {
    return this.settlements.settleUp(userId);
  }

  @Post()
  create(@CurrentUserId() userId: string, @Body() dto: CreateSettlementDto) {
    return this.settlements.create(userId, dto);
  }
}
