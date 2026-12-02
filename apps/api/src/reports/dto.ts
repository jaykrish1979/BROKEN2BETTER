import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import { IsIn, IsInt, IsOptional, Max, Min } from 'class-validator';
import { VISIBILITIES } from '../common/enums';

export class ReportQueryDto {
  @ApiProperty({ example: 2026 })
  @Type(() => Number)
  @IsInt()
  year!: number;

  @ApiProperty({ example: 12 })
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(12)
  month!: number;
}

export class CloseReportDto extends ReportQueryDto {
  @ApiPropertyOptional({ enum: VISIBILITIES, default: 'personal' })
  @IsOptional()
  @IsIn([...VISIBILITIES])
  visibility?: (typeof VISIBILITIES)[number];
}
