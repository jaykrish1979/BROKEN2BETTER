/** Stable Phase 1 identities. Skip OTP. JWT lands in the auth slice. */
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
