import { NotImplementedException, UnauthorizedException } from '@nestjs/common';
import { AuthService, hashToken } from './auth.service';
import { GMAIL_REQUIRED_CODE, GmailRequiredException } from './pin';

describe('AuthService helpers', () => {
  it('hashes refresh tokens stably', () => {
    expect(hashToken('abc')).toHaveLength(64);
    expect(hashToken('abc')).toBe(hashToken('abc'));
  });

  it('keeps Google Sign-In as an explicit stub', () => {
    const service = Object.create(AuthService.prototype) as AuthService;
    expect(() => service.googleSignIn()).toThrow(NotImplementedException);
  });
});

describe('login guard rails', () => {
  it('UnauthorizedException is the login failure type', () => {
    expect(new UnauthorizedException().getStatus()).toBe(401);
  });
});

describe('GmailRequiredException', () => {
  it('signals the client to collect Gmail', () => {
    const err = new GmailRequiredException();
    expect(err.getStatus()).toBe(401);
    expect(JSON.stringify(err.getResponse())).toContain(GMAIL_REQUIRED_CODE);
  });
});
