export type AuthUser = {
  id: string;
  email: string;
  displayName: string;
  isSuperAdmin: boolean;
};

export type JwtAccessPayload = {
  sub: string;
  email: string;
  displayName: string;
  isSuperAdmin?: boolean;
};
