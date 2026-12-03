import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { IsEmail, IsOptional, IsString, Matches, MaxLength, MinLength } from 'class-validator';

export class RegisterDto {
  @ApiProperty({ example: 'jayan.raghavan@gmail.com' })
  @IsEmail()
  email!: string;

  @ApiProperty({ example: 'Jayan' })
  @IsString()
  @MinLength(1)
  @MaxLength(80)
  displayName!: string;

  @ApiProperty({ minLength: 8, example: 'JaspPhase1!' })
  @IsString()
  @MinLength(8)
  @MaxLength(128)
  password!: string;

  @ApiProperty({ example: '2468', description: 'Member-chosen 4–8 digit PIN used to sign in' })
  @IsString()
  @Matches(/^\d{4,8}$/, { message: 'PIN must be 4–8 digits' })
  pin!: string;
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

export class PinLoginDto {
  @ApiProperty({ example: '2468' })
  @IsString()
  @Matches(/^\d{4,8}$/, { message: 'PIN must be 4–8 digits' })
  pin!: string;

  @ApiPropertyOptional({
    example: 'jayan.raghavan@gmail.com',
    description: 'Required when more than one member shares the same PIN',
  })
  @IsOptional()
  @IsEmail()
  email?: string;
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
