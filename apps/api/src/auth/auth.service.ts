import {
  BadRequestException,
  ConflictException,
  Injectable,
  NotImplementedException,
  UnauthorizedException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { JwtService } from '@nestjs/jwt';
import { InjectRepository } from '@nestjs/typeorm';
import * as bcrypt from 'bcrypt';
import { createHash, randomBytes, randomUUID } from 'node:crypto';
import { Repository } from 'typeorm';
import { Profile } from '../users/profile.entity';
import { User } from '../users/user.entity';
import { LoginDto, PinLoginDto, RegisterDto } from './dto/auth.dto';
import { RefreshToken } from './refresh-token.entity';
import { AuthUser } from './auth.types';
import { isSuperAdminUser } from './super-admin';
import { isGmailAddress, normalizeEmail } from './gmail';
import { assertPin, GmailRequiredException, usersMatchingPin } from './pin';

const BCRYPT_ROUNDS = 10;

export type TokenPair = {
  accessToken: string;
  refreshToken: string;
  expiresIn: number;
  tokenType: 'Bearer';
  user: AuthUser;
};

@Injectable()
export class AuthService {
  constructor(
    @InjectRepository(User) private readonly users: Repository<User>,
    @InjectRepository(Profile) private readonly profiles: Repository<Profile>,
    @InjectRepository(RefreshToken) private readonly refreshTokens: Repository<RefreshToken>,
    private readonly jwt: JwtService,
    private readonly config: ConfigService,
  ) {}

  async register(dto: RegisterDto): Promise<TokenPair> {
    const email = normalizeEmail(dto.email);
    if (!isGmailAddress(email)) {
      throw new BadRequestException('Register with a Gmail address');
    }
    const pin = assertPin(dto.pin);
    const existing = await this.users.findOne({ where: { email } });
    if (existing) throw new ConflictException('Email already registered');
    const passwordHash = await bcrypt.hash(dto.password, BCRYPT_ROUNDS);
    const pinHash = await bcrypt.hash(pin, BCRYPT_ROUNDS);
    const user = await this.users.save(
      this.users.create({
        id: randomUUID(),
        email,
        displayName: dto.displayName.trim(),
        passwordHash,
        pinHash,
        isActive: true,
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
    return this.issueTokens(user);
  }

  async login(dto: LoginDto): Promise<TokenPair> {
    const email = normalizeEmail(dto.email);
    const user = await this.users
      .createQueryBuilder('u')
      .addSelect('u.passwordHash')
      .where('u.email = :email', { email })
      .getOne();
    if (!user?.passwordHash || !user.isActive) {
      throw new UnauthorizedException('Invalid email or password');
    }
    const ok = await bcrypt.compare(dto.password, user.passwordHash);
    if (!ok) throw new UnauthorizedException('Invalid email or password');
    return this.issueTokens(user);
  }

  async loginWithPin(dto: PinLoginDto): Promise<TokenPair> {
    const pin = assertPin(dto.pin);
    const email = dto.email ? normalizeEmail(dto.email) : '';
    if (email) {
      const user = await this.users
        .createQueryBuilder('u')
        .addSelect('u.pinHash')
        .where('u.email = :email', { email })
        .getOne();
      if (!user?.pinHash || !user.isActive) {
        throw new UnauthorizedException('Invalid PIN');
      }
      const ok = await bcrypt.compare(pin, user.pinHash);
      if (!ok) throw new UnauthorizedException('Invalid PIN');
      return this.issueTokens(user);
    }

    const candidates = await this.users
      .createQueryBuilder('u')
      .addSelect('u.pinHash')
      .where('u.isActive = :active', { active: true })
      .getMany();
    const matches = await usersMatchingPin(candidates, pin);
    if (matches.length === 0) throw new UnauthorizedException('Invalid PIN');
    if (matches.length > 1) throw new GmailRequiredException();
    return this.issueTokens(matches[0]);
  }

  async refresh(rawToken: string): Promise<TokenPair> {
    const tokenHash = hashToken(rawToken);
    const row = await this.refreshTokens.findOne({ where: { tokenHash } });
    if (!row || row.revokedAt || row.expiresAt.getTime() < Date.now()) {
      throw new UnauthorizedException('Invalid refresh token');
    }
    const user = await this.users.findOne({ where: { id: row.userId } });
    if (!user?.isActive) throw new UnauthorizedException('User is not active');
    row.revokedAt = new Date();
    await this.refreshTokens.save(row);
    return this.issueTokens(user);
  }

  async logout(userId: string, rawToken?: string): Promise<{ ok: true }> {
    if (rawToken) {
      await this.refreshTokens.update(
        { userId, tokenHash: hashToken(rawToken) },
        { revokedAt: new Date() },
      );
    } else {
      await this.refreshTokens
        .createQueryBuilder()
        .update()
        .set({ revokedAt: () => 'now()' })
        .where('user_id = :userId AND revoked_at IS NULL', { userId })
        .execute();
    }
    return { ok: true };
  }

  googleSignIn(): never {
    throw new NotImplementedException(
      'Google Sign-In is stubbed in Phase 1. Wire idToken verification later; OTP is skipped.',
    );
  }

  private async issueTokens(user: User): Promise<TokenPair> {
    const accessTtl = this.config.get<string>('JWT_ACCESS_TTL') ?? '15m';
    const refreshDays = Number(this.config.get('JWT_REFRESH_DAYS') ?? 7);
    const expiresIn = ttlToSeconds(accessTtl);
    const authUser = this.toAuthUser(user);
    const accessToken = await this.jwt.signAsync(
      {
        sub: authUser.id,
        email: authUser.email,
        displayName: authUser.displayName,
        isSuperAdmin: authUser.isSuperAdmin,
      },
      { expiresIn },
    );
    const refreshToken = randomBytes(48).toString('base64url');
    await this.refreshTokens.save(
      this.refreshTokens.create({
        userId: user.id,
        tokenHash: hashToken(refreshToken),
        expiresAt: new Date(Date.now() + refreshDays * 24 * 60 * 60 * 1000),
      }),
    );
    return {
      accessToken,
      refreshToken,
      expiresIn,
      tokenType: 'Bearer',
      user: authUser,
    };
  }

  toAuthUser(user: Pick<User, 'id' | 'email' | 'displayName'>): AuthUser {
    return {
      id: user.id,
      email: user.email,
      displayName: user.displayName,
      isSuperAdmin: isSuperAdminUser(user),
    };
  }
}

export function hashToken(raw: string): string {
  return createHash('sha256').update(raw).digest('hex');
}

function ttlToSeconds(ttl: string): number {
  const match = ttl.trim().match(/^(\d+)([smhd])$/i);
  if (!match) return 900;
  const n = Number(match[1]);
  const unit = match[2].toLowerCase();
  if (unit === 's') return n;
  if (unit === 'm') return n * 60;
  if (unit === 'h') return n * 3600;
  return n * 86400;
}
