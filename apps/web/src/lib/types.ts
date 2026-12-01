export type AuthUser = {
  id: string;
  email: string;
  displayName: string;
  isSuperAdmin: boolean;
};

export type TokenPair = {
  accessToken: string;
  refreshToken: string;
  expiresIn: number;
  tokenType: 'Bearer';
  user: AuthUser;
};

export type Profile = {
  locale: string;
  currency: string;
  theme: 'light' | 'dark' | 'system';
  timezone: string;
  avatarUrl?: string | null;
};

export type AdminUser = AuthUser & {
  isActive: boolean;
  createdAt?: string;
  profile?: Profile | null;
};

export type Participant = {
  userId: string;
  shareAmountInr: string;
  percentage?: string | null;
  shares?: string | null;
};

export type Expense = {
  id: string;
  ownerId: string;
  paidByUserId: string;
  tripId?: string | null;
  categoryId?: string | null;
  paymentMethodId?: string | null;
  visibility: 'personal' | 'shared';
  splitMethod: string;
  necessity: string;
  amountInr: string;
  currency: string;
  merchant?: string | null;
  note?: string | null;
  occurredOn: string;
  participants?: Participant[];
  group?: string;
  totalInr?: string;
  shares?: { userId: string; shareAmountInr: string }[];
  owes?: { fromUserId: string; toUserId: string; amountInr: string }[];
};

export type Paginated<T> = { items: T[]; total: number; page: number; limit: number };

export type Category = {
  id: string;
  name: string;
  icon?: string | null;
  isSystem: boolean;
  ownerId?: string | null;
};

export type PaymentMethod = {
  id: string;
  name: string;
  kind: string;
  isSystem: boolean;
  ownerId?: string | null;
};

export type Trip = {
  id: string;
  name: string;
  place?: string | null;
  startsOn?: string | null;
  endsOn?: string | null;
  notes?: string | null;
  ownerId: string;
  members?: { userId: string; role: string }[];
};

export type Budget = {
  id: string;
  ownerId: string;
  categoryId?: string | null;
  year: number;
  month: number;
  amountInr: string;
  warnAtPercent: number;
};

export type Settlement = {
  id: string;
  fromUserId: string;
  toUserId: string;
  amountInr: string;
  tripId?: string | null;
  note?: string | null;
  settledOn: string;
};

export type SettlementSummary = {
  balances: { userId: string; netInr: string }[];
  suggested: { fromUserId: string; toUserId: string; amountInr: string }[];
  recorded: { fromUserId: string; toUserId: string; amountInr: string }[];
};
