import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import {
  IsDateString,
  IsIn,
  IsNumber,
  IsOptional,
  IsPositive,
  IsString,
  IsUUID,
  MaxLength,
  Min,
  ValidateNested,
} from 'class-validator';
import { NECESSITIES, SPLIT_METHODS, VISIBILITIES } from '../common/enums';

export class ParticipantDto {
  @ApiProperty()
  @IsUUID()
  userId!: string;

  @ApiPropertyOptional({ description: 'Required for percentage splits' })
  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  @Min(0)
  percentage?: number;

  @ApiPropertyOptional({ description: 'Required for custom splits (INR)' })
  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  @Min(0)
  amountInr?: number;

  @ApiPropertyOptional({ description: 'Required for shares splits' })
  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  @Min(0)
  shares?: number;
}

export class CreateExpenseDto {
  @ApiProperty({ example: 766.5 })
  @Type(() => Number)
  @IsNumber()
  @IsPositive()
  amountInr!: number;

  @ApiProperty({ enum: VISIBILITIES })
  @IsIn([...VISIBILITIES])
  visibility!: (typeof VISIBILITIES)[number];

  @ApiPropertyOptional({ enum: SPLIT_METHODS, default: 'equal' })
  @IsOptional()
  @IsIn([...SPLIT_METHODS])
  splitMethod?: (typeof SPLIT_METHODS)[number];

  @ApiPropertyOptional({ enum: NECESSITIES, default: 'necessary' })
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
  @IsUUID()
  tripId?: string;

  @ApiPropertyOptional({ example: 'Saffron Kitchen' })
  @IsOptional()
  @IsString()
  @MaxLength(160)
  merchant?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  @MaxLength(500)
  note?: string;

  @ApiProperty({ example: '2026-12-01' })
  @IsDateString()
  occurredOn!: string;

  @ApiPropertyOptional({ type: [ParticipantDto] })
  @IsOptional()
  @ValidateNested({ each: true })
  @Type(() => ParticipantDto)
  participants?: ParticipantDto[];
}

export class UpdateExpenseDto {
  @ApiPropertyOptional()
  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  @IsPositive()
  amountInr?: number;

  @ApiPropertyOptional({ enum: VISIBILITIES })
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
  categoryId?: string | null;

  @ApiPropertyOptional()
  @IsOptional()
  @IsUUID()
  paymentMethodId?: string | null;

  @ApiPropertyOptional()
  @IsOptional()
  @IsUUID()
  tripId?: string | null;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  merchant?: string | null;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  note?: string | null;

  @ApiPropertyOptional()
  @IsOptional()
  @IsDateString()
  occurredOn?: string;

  @ApiPropertyOptional({ type: [ParticipantDto] })
  @IsOptional()
  @ValidateNested({ each: true })
  @Type(() => ParticipantDto)
  participants?: ParticipantDto[];
}

export class ExpenseQueryDto {
  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  q?: string;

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
  @IsUUID()
  tripId?: string;

  @ApiPropertyOptional({ enum: VISIBILITIES })
  @IsOptional()
  @IsIn([...VISIBILITIES])
  visibility?: (typeof VISIBILITIES)[number];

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
  @IsDateString()
  from?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsDateString()
  to?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  minAmount?: number;

  @ApiPropertyOptional()
  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  maxAmount?: number;

  @ApiPropertyOptional()
  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  page?: number;

  @ApiPropertyOptional()
  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  limit?: number;
}
