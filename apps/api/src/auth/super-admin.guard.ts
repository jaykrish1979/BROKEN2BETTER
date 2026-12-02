import { CanActivate, ExecutionContext, ForbiddenException, Injectable } from '@nestjs/common';
import { AuthUser } from './auth.types';
import { isSuperAdminUser } from './super-admin';

@Injectable()
export class SuperAdminGuard implements CanActivate {
  canActivate(context: ExecutionContext): boolean {
    const request = context.switchToHttp().getRequest<{ user?: AuthUser }>();
    if (!isSuperAdminUser(request.user) && !request.user?.isSuperAdmin) {
      throw new ForbiddenException(
        'Super-admin only. Sign in as Jayan or Shinoj (jayan@jasp.local / shinoj@jasp.local).',
      );
    }
    return true;
  }
}
