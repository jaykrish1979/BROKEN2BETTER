import { Body, Controller, Get, Headers, Post } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { Public } from '../common/public.decorator';
import { AuthService } from './auth.service';
import { CurrentUser } from './current-user.decorator';
import { GoogleSignInDto, LoginDto, LogoutDto, PinLoginDto, RefreshDto, RegisterDto } from './dto/auth.dto';
import { AuthUser } from './auth.types';

@ApiTags('auth')
@Controller('auth')
export class AuthController {
  constructor(private readonly auth: AuthService) {}

  @Public()
  @Post('register')
  @ApiOperation({
    summary: 'Gmail + password + chosen PIN. Jayan and Shinoj stay equal partner super-admins.',
  })
  register(@Body() dto: RegisterDto) {
    return this.auth.register(dto);
  }

  @Public()
  @Post('login')
  @ApiOperation({ summary: 'Email + password login (PWA / recovery); returns access + refresh JWT' })
  login(@Body() dto: LoginDto) {
    return this.auth.login(dto);
  }

  @Public()
  @Post('pin-login')
  @ApiOperation({
    summary: 'Sign in with the member PIN. Send Gmail when the PIN is shared by more than one member.',
  })
  pinLogin(@Body() dto: PinLoginDto) {
    return this.auth.loginWithPin(dto);
  }

  @Public()
  @Post('refresh')
  @ApiOperation({ summary: 'Rotate refresh token and issue a new access token' })
  refresh(@Body() dto: RefreshDto) {
    return this.auth.refresh(dto.refreshToken);
  }

  @Public()
  @Post('google')
  @ApiOperation({ summary: 'Google Sign-In stub (501)' })
  google(@Body() _dto: GoogleSignInDto) {
    return this.auth.googleSignIn();
  }

  @ApiBearerAuth()
  @Post('logout')
  logout(@CurrentUser() user: AuthUser, @Body() dto: LogoutDto) {
    return this.auth.logout(user.id, dto.refreshToken);
  }

  @ApiBearerAuth()
  @Get('me')
  me(@CurrentUser() user: AuthUser, @Headers('authorization') _auth?: string) {
    return user;
  }
}
