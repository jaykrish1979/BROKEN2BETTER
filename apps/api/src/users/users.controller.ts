import { Body, Controller, Get, Patch } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { CurrentUserId } from '../auth/current-user.decorator';
import { PatchProfileDto } from './dto';
import { UsersService } from './users.service';

@ApiTags('users')
@ApiBearerAuth()
@Controller('users')
export class UsersController {
  constructor(private readonly users: UsersService) {}

  @Get('me')
  me(@CurrentUserId() userId: string) {
    return this.users.getMe(userId);
  }

  @Patch('me')
  patchMe(@CurrentUserId() userId: string, @Body() dto: PatchProfileDto) {
    return this.users.updateMe(userId, dto);
  }

  @Get()
  directory() {
    return this.users.listDirectory();
  }
}
