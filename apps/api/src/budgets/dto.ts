import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import { IsIn, IsInt, IsNumber, IsOptional, IsUUID, Max, Min } from 'class-validator';
import { VISIBILITIES } from '../common/enums';

export class CreateBudgetDto {
  @ApiPropertyOptional({ description: 'Admin-only: create a budget for this user' })
  @IsOptional()
  @IsUUID()
  ownerId?: string;

  @ApiPropertyOptional({ description: 'Omit for overall monthly budget' })
  @IsOptional()
  @IsUUID()
  categoryId?: string;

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

  @ApiProperty({ example: 25000 })
  @Type(() => Number)
  @IsNumber()
  @Min(0)
  amountInr!: number;

  @ApiPropertyOptional({ example: 80, default: 80 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(100)
  warnAtPercent?: number;

  @ApiPropertyOptional({ enum: VISIBILITIES, default: 'personal' })
  @IsOptional()
  @IsIn([...VISIBILITIES])
  visibility?: (typeof VISIBILITIES)[number];
}

export class UpdateBudgetDto {
  @ApiPropertyOptional()
  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  @Min(0)
  amountInr?: number;

  @ApiPropertyOptional()
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(100)
  warnAtPercent?: number;
}
