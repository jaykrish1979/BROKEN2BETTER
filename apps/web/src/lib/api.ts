import { TOKEN_KEY } from './constants';
import { rejectPersonalLines } from './privacy';
import type { Paginated, TokenPair } from './types';

export class ApiError extends Error {
  status: number;
  body: unknown;
  constructor(status: number, message: string, body: unknown) {
    super(message);
    this.status = status;
    this.body = body;
  }
}

export function apiBase(): string {
  const raw = import.meta.env.VITE_API_BASE?.trim();
  return (raw && raw.length > 0 ? raw : '/v1').replace(/\/$/, '');
}

type Session = TokenPair;

function readSession(): Session | null {
  try {
    const raw = localStorage.getItem(TOKEN_KEY);
    return raw ? (JSON.parse(raw) as Session) : null;
  } catch {
    return null;
  }
}

function writeSession(session: Session | null) {
  if (!session) localStorage.removeItem(TOKEN_KEY);
  else localStorage.setItem(TOKEN_KEY, JSON.stringify(session));
}

export const sessionStore = { read: readSession, write: writeSession };

async function parseBody(res: Response): Promise<unknown> {
  const text = await res.text();
  if (!text) return null;
  try {
    return JSON.parse(text);
  } catch {
    return text;
  }
}

let refreshInFlight: Promise<Session | null> | null = null;

async function refreshSession(): Promise<Session | null> {
  const current = readSession();
  if (!current?.refreshToken) return null;
  if (!refreshInFlight) {
    refreshInFlight = (async () => {
      const res = await fetch(`${apiBase()}/auth/refresh`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ refreshToken: current.refreshToken }),
      });
      if (!res.ok) {
        writeSession(null);
        return null;
      }
      const next = (await res.json()) as Session;
      writeSession(next);
      return next;
    })().finally(() => {
      refreshInFlight = null;
    });
  }
  return refreshInFlight;
}

export async function api<T>(path: string, init: RequestInit = {}, retry = true): Promise<T> {
  const session = readSession();
  const headers = new Headers(init.headers);
  if (!(init.body instanceof FormData) && !headers.has('Content-Type') && init.body) {
    headers.set('Content-Type', 'application/json');
  }
  if (session?.accessToken) headers.set('Authorization', `Bearer ${session.accessToken}`);
  const res = await fetch(`${apiBase()}${path}`, { ...init, headers });
  if (res.status === 401 && retry && session?.refreshToken) {
    const next = await refreshSession();
    if (next) return api<T>(path, init, false);
  }
  const body = await parseBody(res);
  if (!res.ok) {
    const message =
      typeof body === 'object' && body && 'message' in body
        ? String((body as { message: unknown }).message)
        : res.statusText;
    throw new ApiError(res.status, message, body);
  }
  return body as T;
}

export function adminGet<T>(path: string) {
  return api<T>(`/admin${path}`);
}

export function adminSend<T>(path: string, method: string, body?: unknown) {
  return api<T>(`/admin${path}`, {
    method,
    body: body === undefined ? undefined : JSON.stringify(body),
  });
}

export async function adminExpenses(query = '') {
  const data = await adminGet<Paginated<{ visibility?: string }>>(`/expenses${query}`);
  return { ...data, items: rejectPersonalLines(data.items) };
}
