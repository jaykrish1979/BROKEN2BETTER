import {
  createParamDecorator,
  ExecutionContext,
  UnauthorizedException,
} from '@nestjs/common';
import { AuthUser } from './auth.types';

type RequestWithUser = {
  user?: AuthUser;
  headers: Record<string, string | string[] | undefined>;
};

export const USER_ID_HEADER = 'x-user-id';

export const CurrentUser = createParamDecorator(
  (_data: unknown, ctx: ExecutionContext): AuthUser => {
    const request = ctx.switchToHttp().getRequest<RequestWithUser>();
    if (!request.user?.id) {
      throw new UnauthorizedException('Authentication required');
    }
    return request.user;
  },
);

export const CurrentUserId = createParamDecorator(
  (_data: unknown, ctx: ExecutionContext): string => {
    const request = ctx.switchToHttp().getRequest<RequestWithUser>();
    if (!request.user?.id) {
      throw new UnauthorizedException('Authentication required');
    }
    return request.user.id;
  },
);
