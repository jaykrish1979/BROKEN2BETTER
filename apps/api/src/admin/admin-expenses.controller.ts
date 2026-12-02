import {
  Body,
  Controller,
  Delete,
  Get,
  Param,
  ParseUUIDPipe,
  Patch,
  Post,
  Query,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { CurrentUserId } from '../auth/current-user.decorator';
import { SuperAdminGuard } from '../auth/super-admin.guard';
import { CreateExpenseDto, ExpenseQueryDto, UpdateExpenseDto } from '../expenses/dto';
import { ExpensesService } from '../expenses/expenses.service';

@ApiTags('admin-expenses')
@ApiBearerAuth()
@UseGuards(SuperAdminGuard)
@Controller('admin/expenses')
export class AdminExpensesController {
  constructor(private readonly expenses: ExpensesService) {}

  @Get()
  list(@CurrentUserId() adminId: string, @Query() query: ExpenseQueryDto) {
    return this.expenses.adminSearch(adminId, query);
  }

  @Post()
  create(@CurrentUserId() adminId: string, @Body() dto: CreateExpenseDto) {
    return this.expenses.adminCreate(adminId, dto);
  }

  @Get(':id')
  get(@CurrentUserId() adminId: string, @Param('id', ParseUUIDPipe) id: string) {
    return this.expenses.adminGet(adminId, id);
  }

  @Patch(':id')
  update(
    @CurrentUserId() adminId: string,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpdateExpenseDto,
  ) {
    return this.expenses.adminUpdate(adminId, id, dto);
  }

  @Delete(':id')
  remove(@CurrentUserId() adminId: string, @Param('id', ParseUUIDPipe) id: string) {
    return this.expenses.adminRemove(adminId, id);
  }
}
