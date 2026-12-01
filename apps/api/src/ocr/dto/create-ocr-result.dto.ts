import {
  IsIn,
  IsNumber,
  IsObject,
  IsOptional,
  IsString,
  Matches,
  Max,
  MaxLength,
  Min,
} from 'class-validator';
import { Type } from 'class-transformer';

export class CreateOcrResultDto {
  @IsIn(['mlkit', 'cloud_vision', 'textract', 'manual'])
  engine!: 'mlkit' | 'cloud_vision' | 'textract' | 'manual';

  @IsOptional()
  @IsString()
  @MaxLength(50_000)
  rawText?: string;

  /** Rupees with paise, e.g. 766.50 */
  @IsOptional()
  @IsString()
  @Matches(/^\d+(\.\d{1,2})?$/)
  parsedAmountInr?: string;

  @IsOptional()
  @IsString()
  @MaxLength(200)
  parsedMerchant?: string;

  @IsOptional()
  @IsString()
  @Matches(/^\d{4}-\d{2}-\d{2}$/)
  parsedDate?: string;

  @IsOptional()
  @IsObject()
  confidence?: {
    amount?: number;
    merchant?: number;
    date?: number;
  };

  /** If true and rawText is set, fill missing parsed_* from server heuristics. */
  @IsOptional()
  @Type(() => Boolean)
  reparse?: boolean;
}

export class CloudOcrStubDto {
  @IsOptional()
  @IsString()
  @MaxLength(255)
  note?: string;

  @IsOptional()
  @IsNumber()
  @Min(0)
  @Max(1)
  unused?: number;
}
