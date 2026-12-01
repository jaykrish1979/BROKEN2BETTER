import {
  Body,
  Controller,
  Delete,
  Get,
  Param,
  ParseUUIDPipe,
  Patch,
  Post,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { CurrentUserId } from '../auth/current-user.decorator';
import { SuperAdminGuard } from '../auth/super-admin.guard';
import { BudgetsService } from '../budgets/budgets.service';
import { CreateBudgetDto, UpdateBudgetDto } from '../budgets/dto';

@ApiTags('admin-budgets')
@ApiBearerAuth()
@UseGuards(SuperAdminGuard)
@Controller('admin/budgets')
export class AdminBudgetsController {
  constructor(private readonly budgets: BudgetsService) {}

  @Get()
  list() {
    return this.budgets.adminList();
  }

  @Post()
  create(@CurrentUserId() adminId: string, @Body() dto: CreateBudgetDto) {
    return this.budgets.adminCreate(adminId, dto);
  }

  @Get(':id/status')
  status(@CurrentUserId() adminId: string, @Param('id', ParseUUIDPipe) id: string) {
    return this.budgets.adminStatus(adminId, id);
  }

  @Patch(':id')
  update(@Param('id', ParseUUIDPipe) id: string, @Body() dto: UpdateBudgetDto) {
    return this.budgets.adminUpdate(id, dto);
  }

  @Delete(':id')
  remove(@Param('id', ParseUUIDPipe) id: string) {
    return this.budgets.adminRemove(id);
  }
}
