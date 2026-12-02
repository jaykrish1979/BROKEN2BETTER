/** Stable Phase 1 identities. OTP is skipped. */
export const PHASE1_USERS = {
  jayan: {
    id: '11111111-1111-4111-8111-111111111111',
    email: 'jayan@jasp.local',
    displayName: 'Jayan',
  },
  shinoj: {
    id: '22222222-2222-4222-8222-222222222222',
    email: 'shinoj@jasp.local',
    displayName: 'Shinoj',
  },
} as const;

export const PHASE1_USER_IDS = new Set<string>(
  Object.values(PHASE1_USERS).map((user) => user.id),
);

export const SYSTEM_CATEGORIES = {
  food: '33333333-3333-4333-8333-333333333331',
  fuel: '33333333-3333-4333-8333-333333333332',
  hotel: '33333333-3333-4333-8333-333333333333',
  travel: '33333333-3333-4333-8333-333333333334',
  groceries: '33333333-3333-4333-8333-333333333335',
  shopping: '33333333-3333-4333-8333-333333333336',
  utilities: '33333333-3333-4333-8333-333333333337',
  entertainment: '33333333-3333-4333-8333-333333333338',
  health: '33333333-3333-4333-8333-333333333339',
  other: '33333333-3333-4333-8333-333333333330',
} as const;

/** Default shared household / Roavan group (trip id). */
export const ROAVAN_GROUP = {
  id: '55555555-5555-4555-8555-555555555550',
  name: 'Roavan',
  place: 'Shared',
} as const;

export const SYSTEM_PAYMENT_METHODS = {
  upi: '44444444-4444-4444-8444-444444444441',
  cash: '44444444-4444-4444-8444-444444444442',
  creditCard: '44444444-4444-4444-8444-444444444443',
  debitCard: '44444444-4444-4444-8444-444444444444',
  netBanking: '44444444-4444-4444-8444-444444444445',
} as const;
