import * as bcrypt from 'bcrypt';
import { BadRequestException, UnauthorizedException } from '@nestjs/common';

export const PIN_PATTERN = /^\d{4,8}$/;

export const GMAIL_REQUIRED_CODE = 'GMAIL_REQUIRED';

export function normalizePin(pin: string): string {
  return pin.trim();
}

export function assertPin(pin: string): string {
  const value = normalizePin(pin);
  if (!PIN_PATTERN.test(value)) {
    throw new BadRequestException('PIN must be 4–8 digits');
  }
  return value;
}

export async function usersMatchingPin<T extends { pinHash?: string | null }>(
  users: T[],
  pin: string,
): Promise<T[]> {
  const matches: T[] = [];
  for (const user of users) {
    if (user.pinHash && (await bcrypt.compare(pin, user.pinHash))) {
      matches.push(user);
    }
  }
  return matches;
}

export class GmailRequiredException extends UnauthorizedException {
  constructor() {
    super({
      statusCode: 401,
      error: 'Unauthorized',
      message: 'Enter Gmail to continue',
      code: GMAIL_REQUIRED_CODE,
    });
  }
}
