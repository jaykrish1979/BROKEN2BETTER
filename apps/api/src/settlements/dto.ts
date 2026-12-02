import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import { IsDateString, IsNumber, IsOptional, IsPositive, IsString, IsUUID, MaxLength } from 'class-validator';

export class CreateSettlementDto {
  @ApiProperty()
  @IsUUID()
  fromUserId!: string;

  @ApiProperty()
  @IsUUID()
  toUserId!: string;

  @ApiProperty({ example: 500 })
  @Type(() => Number)
  @IsNumber()
  @IsPositive()
  amountInr!: number;

  @ApiPropertyOptional()
  @IsOptional()
  @IsUUID()
  tripId?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  @MaxLength(240)
  note?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsDateString()
  settledOn?: string;
}

export class UpdateSettlementDto {
  @ApiPropertyOptional()
  @IsOptional()
  @IsUUID()
  fromUserId?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsUUID()
  toUserId?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  @IsPositive()
  amountInr?: number;

  @ApiPropertyOptional()
  @IsOptional()
  @IsUUID()
  tripId?: string | null;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  @MaxLength(240)
  note?: string | null;

  @ApiPropertyOptional()
  @IsOptional()
  @IsDateString()
  settledOn?: string;
}
