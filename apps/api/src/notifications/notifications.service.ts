import { Injectable, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { IsNull, Repository } from 'typeorm';
import { Notification } from './notification.entity';

@Injectable()
export class NotificationsService {
  constructor(
    @InjectRepository(Notification) private readonly notifications: Repository<Notification>,
  ) {}

  create(params: {
    userId: string;
    kind: string;
    title: string;
    body: string;
    payload?: Record<string, unknown>;
  }) {
    return this.notifications.save(this.notifications.create({ ...params, payload: params.payload ?? null }));
  }

  list(userId: string, unreadOnly = false) {
    return this.notifications.find({
      where: unreadOnly ? { userId, readAt: IsNull() } : { userId },
      order: { createdAt: 'DESC' },
      take: 100,
    });
  }

  async markRead(userId: string, id: string) {
    const row = await this.notifications.findOne({ where: { id, userId } });
    if (!row) throw new NotFoundException('Notification not found');
    row.readAt = new Date();
    return this.notifications.save(row);
  }

  async markAllRead(userId: string) {
    await this.notifications
      .createQueryBuilder()
      .update()
      .set({ readAt: () => 'now()' })
      .where('user_id = :userId AND read_at IS NULL', { userId })
      .execute();
    return { ok: true };
  }
}
