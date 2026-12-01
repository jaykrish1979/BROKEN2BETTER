export const ROAVAN = 'Roavan';
export const JAYAN_ID = '11111111-1111-4111-8111-111111111111';
export const SHINOJ_ID = '22222222-2222-4222-8222-222222222222';
export const PARTNER_ADMINS = [
  { id: JAYAN_ID, email: 'jayan@jasp.local', displayName: 'Jayan' },
  { id: SHINOJ_ID, email: 'shinoj@jasp.local', displayName: 'Shinoj' },
] as const;
export const ROAVAN_GROUP_ID = '55555555-5555-4555-8555-555555555550';
export const TOKEN_KEY = 'jasp.admin.session';
export const THEME_KEY = 'jasp.admin.theme';

export const PAYMENT_KINDS = [
  'upi',
  'cash',
  'credit_card',
  'debit_card',
  'net_banking',
  'other',
] as const;

export const NECESSITIES = ['necessary', 'optional', 'luxury'] as const;
export const SPLIT_METHODS = ['equal', 'percentage', 'custom', 'shares'] as const;
export const THEMES = ['light', 'dark', 'system'] as const;
