import {
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import * as bcrypt from 'bcrypt';
import { randomUUID } from 'node:crypto';
import { Repository } from 'typeorm';
import { isSuperAdminUser } from '../auth/super-admin';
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

  async adminList() {
    const users = await this.users.find({ order: { displayName: 'ASC' } });
    const profiles = await this.profiles.find();
    const byUser = new Map(profiles.map((p) => [p.userId, p]));
    return users.map((u) => ({
      ...this.publicUser(u),
      isSuperAdmin: isSuperAdminUser(u),
      createdAt: u.createdAt,
      updatedAt: u.updatedAt,
      profile: byUser.get(u.id) ?? null,
    }));
  }

  async adminGet(id: string) {
    const user = await this.users.findOne({ where: { id } });
    if (!user) throw new NotFoundException('User not found');
    const profile = (await this.getMe(id)).profile;
    return {
      ...this.publicUser(user),
      isSuperAdmin: isSuperAdminUser(user),
      createdAt: user.createdAt,
      updatedAt: user.updatedAt,
      profile,
    };
  }

  async adminCreate(dto: {
    email: string;
    displayName: string;
    password: string;
    isActive?: boolean;
  }) {
    const email = dto.email.trim().toLowerCase();
    const existing = await this.users.findOne({ where: { email } });
    if (existing) throw new ConflictException('Email already registered');
    const user = await this.users.save(
      this.users.create({
        id: randomUUID(),
        email,
        displayName: dto.displayName.trim(),
        passwordHash: await bcrypt.hash(dto.password, 10),
        isActive: dto.isActive ?? true,
      }),
    );
    await this.profiles.save(
      this.profiles.create({
        userId: user.id,
        locale: 'en-IN',
        currency: 'INR',
        theme: 'system',
        timezone: 'Asia/Calcutta',
      }),
    );
    return this.adminGet(user.id);
  }

  async adminUpdate(
    id: string,
    dto: {
      displayName?: string;
      email?: string;
      isActive?: boolean;
      password?: string;
      locale?: string;
      currency?: string;
      theme?: Theme;
      timezone?: string;
    },
  ) {
    const user = await this.users.findOne({ where: { id } });
    if (!user) throw new NotFoundException('User not found');
    if (isSuperAdminUser(user) && dto.isActive === false) {
      throw new ForbiddenException('Cannot deactivate a partner super-admin');
    }
    const patch: Partial<User> = {};
    if (dto.displayName) patch.displayName = dto.displayName.trim();
    if (dto.email) {
      const email = dto.email.trim().toLowerCase();
      const clash = await this.users.findOne({ where: { email } });
      if (clash && clash.id !== id) throw new ConflictException('Email already registered');
      patch.email = email;
    }
    if (dto.isActive != null) patch.isActive = dto.isActive;
    if (dto.password) patch.passwordHash = await bcrypt.hash(dto.password, 10);
    if (Object.keys(patch).length) await this.users.update(id, patch);
    await this.updateMe(id, {
      locale: dto.locale,
      currency: dto.currency,
      theme: dto.theme,
      timezone: dto.timezone,
      displayName: dto.displayName,
    });
    return this.adminGet(id);
  }

  async adminRemove(id: string) {
    const user = await this.users.findOne({ where: { id } });
    if (!user) throw new NotFoundException('User not found');
    if (isSuperAdminUser(user)) {
      throw new ForbiddenException('Cannot delete a partner super-admin');
    }
    await this.users.update(id, { isActive: false });
    return { ok: true, id, isActive: false };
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
