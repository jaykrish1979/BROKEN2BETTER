import { Injectable, NotFoundException } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { Theme } from '../common/enums';
import { Profile } from './profile.entity';
import { User } from './user.entity';

export type UpdateProfileDto = {
  locale?: string;
  currency?: string;
  theme?: Theme;
  timezone?: string;
  avatarUrl?: string | null;
  displayName?: string;
};

@Injectable()
export class UsersService {
  constructor(
    @InjectRepository(User) private readonly users: Repository<User>,
    @InjectRepository(Profile) private readonly profiles: Repository<Profile>,
  ) {}

  async getMe(userId: string) {
    const user = await this.users.findOne({ where: { id: userId } });
    if (!user) throw new NotFoundException('User not found');
    let profile = await this.profiles.findOne({ where: { userId } });
    if (!profile) {
      profile = await this.profiles.save(
        this.profiles.create({
          userId,
          locale: 'en-IN',
          currency: 'INR',
          theme: 'system',
          timezone: 'Asia/Calcutta',
        }),
      );
    }
    return { ...this.publicUser(user), profile };
  }

  async updateMe(userId: string, dto: UpdateProfileDto) {
    const user = await this.users.findOne({ where: { id: userId } });
    if (!user) throw new NotFoundException('User not found');
    if (dto.displayName) {
      user.displayName = dto.displayName;
      await this.users.save(user);
    }
    const current = (await this.getMe(userId)).profile;
    if (dto.locale != null) current.locale = dto.locale;
    if (dto.currency != null) current.currency = dto.currency;
    if (dto.theme != null) current.theme = dto.theme;
    if (dto.timezone != null) current.timezone = dto.timezone;
    if (dto.avatarUrl !== undefined) current.avatarUrl = dto.avatarUrl;
    await this.profiles.save(current);
    return this.getMe(userId);
  }

  async listDirectory() {
    const users = await this.users.find({ order: { displayName: 'ASC' } });
    return users.map((u) => this.publicUser(u));
  }

  publicUser(user: User) {
    return {
      id: user.id,
      email: user.email,
      displayName: user.displayName,
      isActive: user.isActive,
    };
  }
}
