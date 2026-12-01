import {
  createParamDecorator,
  ExecutionContext,
  UnauthorizedException,
} from '@nestjs/common';
import { PHASE1_USER_IDS } from '../users/phase1-users';

export const USER_ID_HEADER = 'x-user-id';

type RequestWithHeaders = { headers: Record<string, string | string[] | undefined> };

/**
 * Temporary identity until JWT. Clients send X-User-Id of Jayan or Shinoj.
 */
export const CurrentUserId = createParamDecorator(
  (_data: unknown, ctx: ExecutionContext): string => {
    const request = ctx.switchToHttp().getRequest<RequestWithHeaders>();
    const raw = request.headers[USER_ID_HEADER];
    const userId = Array.isArray(raw) ? raw[0] : raw;
    if (!userId || !PHASE1_USER_IDS.has(userId)) {
      throw new UnauthorizedException(
        'Send X-User-Id as a Phase 1 user UUID (Jayan or Shinoj). JWT is not in this slice.',
      );
    }
    return userId;
  },
);
