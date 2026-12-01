import { Controller, Get, Param, ParseUUIDPipe, Patch, Post, Query } from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { CurrentUserId } from '../auth/current-user.decorator';
import { NotificationsService } from './notifications.service';

@ApiTags('notifications')
@ApiBearerAuth()
@Controller('notifications')
export class NotificationsController {
  constructor(private readonly notifications: NotificationsService) {}

  @Get()
  list(@CurrentUserId() userId: string, @Query('unread') unread?: string) {
    return this.notifications.list(userId, unread === 'true' || unread === '1');
  }

  @Patch(':id/read')
  markRead(@CurrentUserId() userId: string, @Param('id', ParseUUIDPipe) id: string) {
    return this.notifications.markRead(userId, id);
  }

  @Post('read-all')
  markAll(@CurrentUserId() userId: string) {
    return this.notifications.markAllRead(userId);
  }
}
