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

  it('treats Shinoj as an equal partner super-admin', () => {
    expect(isSuperAdminUser(PHASE1_USERS.shinoj)).toBe(true);
    expect(isSuperAdminUser({ email: 'SHINOJ@jasp.local' })).toBe(true);
    expect(isSuperAdminUser({ id: PHASE1_USERS.shinoj.id })).toBe(true);
  });

  it('does not treat an unknown user as super-admin', () => {
    expect(isSuperAdminUser({ email: 'friend@jasp.local' })).toBe(false);
    expect(isSuperAdminUser({ id: '99999999-9999-4999-8999-999999999999' })).toBe(false);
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

  it('allows Shinoj', () => {
    expect(guard.canActivate(ctx({ ...PHASE1_USERS.shinoj, isSuperAdmin: true }))).toBe(true);
  });

  it('rejects a non-partner', () => {
    expect(() =>
      guard.canActivate(
        ctx({
          id: '99999999-9999-4999-8999-999999999999',
          email: 'friend@jasp.local',
          isSuperAdmin: false,
        }),
      ),
    ).toThrow(ForbiddenException);
  });
});
