import { Body, Controller, Delete, Get, Param, ParseUUIDPipe, Patch, Post } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { CurrentUserId } from '../auth/current-user.decorator';
import { CreateRecurringDto, UpdateRecurringDto } from './dto';
import { RecurringService } from './recurring.service';

@ApiTags('recurring')
@ApiBearerAuth()
@Controller('recurring')
export class RecurringController {
  constructor(private readonly recurring: RecurringService) {}

  @Get()
  list(@CurrentUserId() userId: string) {
    return this.recurring.list(userId);
  }

  @Post()
  create(@CurrentUserId() userId: string, @Body() dto: CreateRecurringDto) {
    return this.recurring.create(userId, dto);
  }

  @Post('run-due')
  runDue(@CurrentUserId() userId: string) {
    return this.recurring.runDue(userId);
  }

  @Post(':id/generate')
  generate(@CurrentUserId() userId: string, @Param('id', ParseUUIDPipe) id: string) {
    return this.recurring.generate(userId, id);
  }

  @Patch(':id')
  update(
    @CurrentUserId() userId: string,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpdateRecurringDto,
  ) {
    return this.recurring.update(userId, id, dto);
  }

  @Delete(':id')
  remove(@CurrentUserId() userId: string, @Param('id', ParseUUIDPipe) id: string) {
    return this.recurring.remove(userId, id);
  }
}
