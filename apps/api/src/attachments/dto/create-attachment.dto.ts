import { IsInt, IsOptional, IsString, IsUUID, Max, MaxLength, Min } from 'class-validator';
import { Type } from 'class-transformer';

export class CreateAttachmentDto {
  @IsOptional()
  @IsUUID()
  expenseId?: string;

  /** Required when no multipart file is sent (metadata-only). */
  @IsOptional()
  @IsString()
  @MaxLength(255)
  originalFilename?: string;

  @IsOptional()
  @IsString()
  @MaxLength(100)
  mimeType?: string;

  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(0)
  @Max(10 * 1024 * 1024)
  byteSize?: number;

  @IsOptional()
  @IsString()
  @MaxLength(64)
  checksumSha256?: string;
}
