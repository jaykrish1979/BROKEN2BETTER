import {
  CanActivate,
  ExecutionContext,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { JwtService } from '@nestjs/jwt';
import { IS_PUBLIC_KEY } from '../common/public.decorator';
import { PHASE1_USERS, PHASE1_USER_IDS } from '../users/phase1-users';
import { JwtAccessPayload } from './auth.types';
import { USER_ID_HEADER } from './current-user.decorator';
import { isSuperAdminUser } from './super-admin';

/**
 * Bearer JWT is the Phase 1 contract. X-User-Id remains as a legacy fallback so
 * the OCR Flutter slice keeps working until it stores tokens.
 */
@Injectable()
export class JwtAuthGuard implements CanActivate {
  constructor(
    private readonly jwt: JwtService,
    private readonly reflector: Reflector,
  ) {}

  canActivate(context: ExecutionContext): boolean {
    const isPublic = this.reflector.getAllAndOverride<boolean>(IS_PUBLIC_KEY, [
      context.getHandler(),
      context.getClass(),
    ]);
    if (isPublic) return true;

    const request = context.switchToHttp().getRequest<{
      headers: Record<string, string | string[] | undefined>;
      user?: unknown;
    }>();
    const header = request.headers.authorization;
    const token = Array.isArray(header) ? header[0] : header;
    if (token?.startsWith('Bearer ')) {
      try {
        const payload = this.jwt.verify<JwtAccessPayload>(token.slice(7).trim());
        const user = {
          id: payload.sub,
          email: payload.email,
          displayName: payload.displayName,
        };
        request.user = { ...user, isSuperAdmin: isSuperAdminUser(user) };
        return true;
      } catch {
        throw new UnauthorizedException('Invalid or expired access token');
      }
    }

    const raw = request.headers[USER_ID_HEADER];
    const userId = Array.isArray(raw) ? raw[0] : raw;
    if (userId && PHASE1_USER_IDS.has(userId)) {
      const seed =
        userId === PHASE1_USERS.jayan.id ? PHASE1_USERS.jayan : PHASE1_USERS.shinoj;
      request.user = {
        id: seed.id,
        email: seed.email,
        displayName: seed.displayName,
        isSuperAdmin: isSuperAdminUser(seed),
      };
      return true;
    }

    throw new UnauthorizedException(
      'Send Authorization: Bearer <accessToken>. Legacy OCR clients may send X-User-Id of Jayan or Shinoj.',
    );
  }
}
