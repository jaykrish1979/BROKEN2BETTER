export const VISIBILITIES = ['personal', 'shared'] as const;
export type Visibility = (typeof VISIBILITIES)[number];

export const SPLIT_METHODS = ['equal', 'percentage', 'custom', 'shares'] as const;
export type SplitMethod = (typeof SPLIT_METHODS)[number];

export const NECESSITIES = ['necessary', 'optional', 'luxury'] as const;
export type Necessity = (typeof NECESSITIES)[number];

export const PAYMENT_KINDS = [
  'upi',
  'cash',
  'credit_card',
  'debit_card',
  'net_banking',
  'other',
] as const;
export type PaymentKind = (typeof PAYMENT_KINDS)[number];

export const RECURRING_INTERVALS = ['daily', 'weekly', 'monthly', 'yearly'] as const;
export type RecurringInterval = (typeof RECURRING_INTERVALS)[number];

export const THEMES = ['light', 'dark', 'system'] as const;
export type Theme = (typeof THEMES)[number];

export const TRIP_ROLES = ['owner', 'member'] as const;
export type TripRole = (typeof TRIP_ROLES)[number];
