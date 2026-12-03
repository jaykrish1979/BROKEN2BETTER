import { createContext, useCallback, useContext, useMemo, useState, type ReactNode } from 'react';
import { api, sessionStore } from '../lib/api';
import type { AuthUser, TokenPair } from '../lib/types';

type AuthState = {
  user: AuthUser | null;
  ready: boolean;
  login: (pin: string, email?: string) => Promise<AuthUser>;
  logout: () => Promise<void>;
};

const AuthContext = createContext<AuthState | null>(null);

function sessionUser(): AuthUser | null {
  return sessionStore.read()?.user ?? null;
}

export function AuthProvider({ children }: { children: ReactNode }) {
  const [user, setUser] = useState<AuthUser | null>(() => sessionUser());
  const [ready] = useState(true);

  const login = useCallback(async (pin: string, email?: string) => {
    const pair = await api<TokenPair>('/auth/pin-login', {
      method: 'POST',
      body: JSON.stringify({ pin, ...(email ? { email } : {}) }),
    });
    sessionStore.write(pair);
    setUser(pair.user);
    return pair.user;
  }, []);

  const logout = useCallback(async () => {
    const session = sessionStore.read();
    try {
      if (session?.accessToken) {
        await api('/auth/logout', {
          method: 'POST',
          body: JSON.stringify({ refreshToken: session.refreshToken }),
        });
      }
    } catch {
      /* still clear local session */
    }
    sessionStore.write(null);
    setUser(null);
  }, []);

  const value = useMemo(() => ({ user, ready, login, logout }), [user, ready, login, logout]);
  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
}

export function useAuth() {
  const ctx = useContext(AuthContext);
  if (!ctx) throw new Error('useAuth must be used within AuthProvider');
  return ctx;
}
