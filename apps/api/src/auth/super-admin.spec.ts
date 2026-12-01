import { ForbiddenException } from '@nestjs/common';
import { PHASE1_USERS } from '../users/phase1-users';
import { SuperAdminGuard } from './super-admin.guard';
import { isSuperAdminUser } from './super-admin';

describe('isSuperAdminUser', () => {
  it('treats Jayan as super-admin by id and email', () => {
    expect(isSuperAdminUser(PHASE1_USERS.jayan)).toBe(true);
    expect(isSuperAdminUser({ email: 'JAYAN@jasp.local' })).toBe(true);
    expect(isSuperAdminUser({ id: PHASE1_USERS.jayan.id })).toBe(true);
  });

  it('does not treat Shinoj as super-admin', () => {
    expect(isSuperAdminUser(PHASE1_USERS.shinoj)).toBe(false);
    expect(isSuperAdminUser({ email: PHASE1_USERS.shinoj.email })).toBe(false);
  });
});

describe('SuperAdminGuard', () => {
  const guard = new SuperAdminGuard();

  function ctx(user: { id: string; email: string; isSuperAdmin?: boolean } | undefined) {
    return {
      switchToHttp: () => ({ getRequest: () => ({ user }) }),
    } as never;
  }

  it('allows Jayan', () => {
    expect(guard.canActivate(ctx({ ...PHASE1_USERS.jayan, isSuperAdmin: true }))).toBe(true);
  });

  it('rejects Shinoj', () => {
    expect(() =>
      guard.canActivate(ctx({ ...PHASE1_USERS.shinoj, isSuperAdmin: false })),
    ).toThrow(ForbiddenException);
  });
});
