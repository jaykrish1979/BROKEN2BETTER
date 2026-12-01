import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import {
  IsBoolean,
  IsDateString,
  IsIn,
  IsNumber,
  IsOptional,
  IsPositive,
  IsString,
  IsUUID,
  MaxLength,
  ValidateNested,
} from 'class-validator';
import { NECESSITIES, RECURRING_INTERVALS, SPLIT_METHODS, VISIBILITIES } from '../common/enums';
import { ParticipantDto } from '../expenses/dto';

export class CreateRecurringDto {
  @ApiProperty({ example: 2500 })
  @Type(() => Number)
  @IsNumber()
  @IsPositive()
  amountInr!: number;

  @ApiProperty({ enum: RECURRING_INTERVALS })
  @IsIn([...RECURRING_INTERVALS])
  interval!: (typeof RECURRING_INTERVALS)[number];

  @ApiProperty({ example: '2026-12-01' })
  @IsDateString()
  nextRunOn!: string;

  @ApiPropertyOptional({ enum: VISIBILITIES, default: 'personal' })
  @IsOptional()
  @IsIn([...VISIBILITIES])
  visibility?: (typeof VISIBILITIES)[number];

  @ApiPropertyOptional({ enum: SPLIT_METHODS })
  @IsOptional()
  @IsIn([...SPLIT_METHODS])
  splitMethod?: (typeof SPLIT_METHODS)[number];

  @ApiPropertyOptional({ enum: NECESSITIES })
  @IsOptional()
  @IsIn([...NECESSITIES])
  necessity?: (typeof NECESSITIES)[number];

  @ApiPropertyOptional()
  @IsOptional()
  @IsUUID()
  paidByUserId?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsUUID()
  categoryId?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsUUID()
  paymentMethodId?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  @MaxLength(160)
  merchant?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  note?: string;

  @ApiPropertyOptional({ type: [ParticipantDto] })
  @IsOptional()
  @ValidateNested({ each: true })
  @Type(() => ParticipantDto)
  participants?: ParticipantDto[];
}

export class UpdateRecurringDto {
  @ApiPropertyOptional()
  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  @IsPositive()
  amountInr?: number;

  @ApiPropertyOptional({ enum: RECURRING_INTERVALS })
  @IsOptional()
  @IsIn([...RECURRING_INTERVALS])
  interval?: (typeof RECURRING_INTERVALS)[number];

  @ApiPropertyOptional()
  @IsOptional()
  @IsDateString()
  nextRunOn?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsBoolean()
  isActive?: boolean;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  merchant?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  note?: string;
}
