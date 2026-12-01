import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { IsEmail, IsOptional, IsString, MaxLength, MinLength } from 'class-validator';

export class RegisterDto {
  @ApiProperty({ example: 'friend@jasp.local' })
  @IsEmail()
  email!: string;

  @ApiProperty({ example: 'Friend' })
  @IsString()
  @MinLength(1)
  @MaxLength(80)
  displayName!: string;

  @ApiProperty({ minLength: 8, example: 'JaspPhase1!' })
  @IsString()
  @MinLength(8)
  @MaxLength(128)
  password!: string;
}

export class LoginDto {
  @ApiProperty({ example: 'jayan@jasp.local' })
  @IsEmail()
  email!: string;

  @ApiProperty({ example: 'JaspPhase1!' })
  @IsString()
  @MinLength(8)
  password!: string;
}

export class RefreshDto {
  @ApiProperty()
  @IsString()
  refreshToken!: string;
}

export class GoogleSignInDto {
  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  idToken?: string;
}

export class LogoutDto {
  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  refreshToken?: string;
}
