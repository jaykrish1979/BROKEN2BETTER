import { Body, Controller, Delete, Get, Param, ParseUUIDPipe, Patch, Post, Query, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { CurrentUserId } from '../auth/current-user.decorator';
import { SuperAdminGuard } from '../auth/super-admin.guard';
import { CreateSettlementDto, UpdateSettlementDto } from '../settlements/dto';
import { SettlementsService } from '../settlements/settlements.service';

@ApiTags('admin-settlements')
@ApiBearerAuth()
@UseGuards(SuperAdminGuard)
@Controller('admin/settlements')
export class AdminSettlementsController {
  constructor(private readonly settlements: SettlementsService) {}

  @Get()
  list(@Query('tripId') tripId?: string) {
    return this.settlements.adminList(tripId);
  }

  @Get('summary')
  summary(@CurrentUserId() adminId: string, @Query('tripId') tripId?: string) {
    return this.settlements.adminSummary(adminId, tripId);
  }

  @Post()
  create(@CurrentUserId() adminId: string, @Body() dto: CreateSettlementDto) {
    return this.settlements.adminCreate(adminId, dto);
  }

  @Get(':id')
  get(@Param('id', ParseUUIDPipe) id: string) {
    return this.settlements.adminGet(id);
  }

  @Patch(':id')
  update(
    @CurrentUserId() adminId: string,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpdateSettlementDto,
  ) {
    return this.settlements.adminUpdate(adminId, id, dto);
  }

  @Delete(':id')
  remove(@CurrentUserId() adminId: string, @Param('id', ParseUUIDPipe) id: string) {
    return this.settlements.adminRemove(adminId, id);
  }
}
