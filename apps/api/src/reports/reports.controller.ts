import { Body, Controller, Get, Post, Query } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { CurrentUserId } from '../auth/current-user.decorator';
import { CloseReportDto, ReportQueryDto } from './dto';
import { ReportsService } from './reports.service';

@ApiTags('reports')
@ApiBearerAuth()
@Controller('reports')
export class ReportsController {
  constructor(private readonly reports: ReportsService) {}

  @Get('monthly')
  monthly(@CurrentUserId() userId: string, @Query() query: ReportQueryDto) {
    return this.reports.month(userId, query.year, query.month);
  }

  @Post('monthly/close')
  close(@CurrentUserId() userId: string, @Body() dto: CloseReportDto) {
    return this.reports.close(userId, dto.year, dto.month, dto.visibility ?? 'personal');
  }
}
