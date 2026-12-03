import * as bcrypt from 'bcrypt';
import { BadRequestException, ConflictException } from '@nestjs/common';

export const PIN_PATTERN = /^\d{4,8}$/;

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

export async function assertPinAvailable<T extends { pinHash?: string | null }>(
  users: T[],
  pin: string,
): Promise<void> {
  const matches = await usersMatchingPin(users, pin);
  if (matches.length > 0) {
    throw new ConflictException('PIN already in use. Choose a different PIN.');
  }
}
