import { ExecutionContext, UnauthorizedException } from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { JwtService } from '@nestjs/jwt';
import { PHASE1_USERS } from '../users/phase1-users';
import { JwtAuthGuard } from './jwt-auth.guard';

function ctx(headers: Record<string, string>, handlerPublic = false): ExecutionContext {
  const request = { headers, user: undefined as unknown };
  return {
    getHandler: () => ({}),
    getClass: () => ({}),
    switchToHttp: () => ({ getRequest: () => request }),
  } as unknown as ExecutionContext;
}

describe('JwtAuthGuard', () => {
  const jwt = {
    verify: jest.fn(),
  };
  const reflector = {
    getAllAndOverride: jest.fn().mockReturnValue(false),
  };
  const guard = new JwtAuthGuard(jwt as unknown as JwtService, reflector as unknown as Reflector);

  it('accepts a Bearer access token', () => {
    jwt.verify.mockReturnValue({
      sub: PHASE1_USERS.jayan.id,
      email: PHASE1_USERS.jayan.email,
      displayName: PHASE1_USERS.jayan.displayName,
    });
    const context = ctx({ authorization: 'Bearer test-token' });
    expect(guard.canActivate(context)).toBe(true);
    const user = (
      context.switchToHttp().getRequest() as { user: { id: string; isSuperAdmin: boolean } }
    ).user;
    expect(user.id).toBe(PHASE1_USERS.jayan.id);
    expect(user.isSuperAdmin).toBe(true);
  });

  it('accepts legacy X-User-Id for the OCR slice', () => {
    const context = ctx({ 'x-user-id': PHASE1_USERS.shinoj.id });
    expect(guard.canActivate(context)).toBe(true);
    const user = (
      context.switchToHttp().getRequest() as { user: { email: string; isSuperAdmin: boolean } }
    ).user;
    expect(user.email).toBe(PHASE1_USERS.shinoj.email);
    expect(user.isSuperAdmin).toBe(false);
  });

  it('rejects missing credentials', () => {
    expect(() => guard.canActivate(ctx({}))).toThrow(UnauthorizedException);
  });
});
