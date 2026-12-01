import { Body, Controller, Get, Patch, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { CurrentUser, CurrentUserId } from '../auth/current-user.decorator';
import { SuperAdminGuard } from '../auth/super-admin.guard';
import { AuthUser } from '../auth/auth.types';
import { SUPER_ADMIN_EMAIL, SUPER_ADMIN_ID } from '../auth/super-admin';
import { ROAVAN_GROUP } from '../users/phase1-users';
import { UsersService } from '../users/users.service';
import { AdminSettingsDto } from './admin.dto';

@ApiTags('admin-settings')
@ApiBearerAuth()
@UseGuards(SuperAdminGuard)
@Controller('admin/settings')
export class AdminSettingsController {
  constructor(private readonly users: UsersService) {}

  @Get()
  async get(@CurrentUser() user: AuthUser) {
    const me = await this.users.getMe(user.id);
    return {
      superAdmin: {
        id: SUPER_ADMIN_ID,
        email: SUPER_ADMIN_EMAIL,
        displayName: me.displayName,
      },
      profile: me.profile,
      api: {
        currency: 'INR',
        locale: 'en-IN',
        timezone: 'Asia/Calcutta',
      },
      group: ROAVAN_GROUP,
      isolation: {
        personalExpenses: 'owner-only',
        sharedGroup: 'Roavan',
        note: 'Jayan and Shinoj personal expenses stay private. Super-admin never returns personal lines. Roavan (shared) shows totals, shares, who paid, and who owes whom.',
      },
    };
  }

  @Patch()
  async patch(@CurrentUserId() adminId: string, @Body() dto: AdminSettingsDto) {
    await this.users.updateMe(adminId, dto);
    const me = await this.users.getMe(adminId);
    return {
      superAdmin: {
        id: SUPER_ADMIN_ID,
        email: SUPER_ADMIN_EMAIL,
        displayName: me.displayName,
      },
      profile: me.profile,
    };
  }
}
