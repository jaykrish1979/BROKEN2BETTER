export type AuthUser = {
  id: string;
  email: string;
  displayName: string;
};

export type JwtAccessPayload = {
  sub: string;
  email: string;
  displayName: string;
};
