import type { LoginResponse, MFASetup, User } from './types';

const API = '/api/v1';

let accessToken: string | null = null;
let currentUser: User | null = null;

export function getAccessToken(): string | null {
  return accessToken;
}

export function getUser(): User | null {
  return currentUser;
}

export function setSession(token: string, user: User): void {
  accessToken = token;
  currentUser = user;
}

export function clearSession(): void {
  accessToken = null;
  currentUser = null;
}

class ApiError extends Error {
  status: number;
  constructor(status: number, message: string) {
    super(message);
    this.status = status;
  }
}

async function parseError(res: Response): Promise<string> {
  try {
    const data = (await res.json()) as { message?: string };
    return data.message || res.statusText;
  } catch {
    return res.statusText;
  }
}

export async function api<T>(
  path: string,
  method = 'GET',
  body?: unknown,
  retried = false,
): Promise<T> {
  const headers: Record<string, string> = { 'Content-Type': 'application/json' };
  if (accessToken) headers.Authorization = `Bearer ${accessToken}`;

  const res = await fetch(`${API}${path}`, {
    method,
    headers,
    credentials: 'include',
    body: body === undefined ? undefined : JSON.stringify(body),
  });

  if (res.status === 401 && !retried && !path.startsWith('/auth/login') && path !== '/auth/refresh') {
    const ok = await tryRefresh();
    if (ok) return api<T>(path, method, body, true);
  }

  if (!res.ok) {
    throw new ApiError(res.status, await parseError(res));
  }
  if (res.status === 204) return undefined as T;
  return (await res.json()) as T;
}

export async function tryRefresh(): Promise<boolean> {
  try {
    const data = await fetch(`${API}/auth/refresh`, {
      method: 'POST',
      credentials: 'include',
      headers: { 'Content-Type': 'application/json' },
      body: '{}',
    });
    if (!data.ok) return false;
    const json = (await data.json()) as { access_token: string };
    accessToken = json.access_token;
    const me = await fetch(`${API}/auth/me`, {
      credentials: 'include',
      headers: { Authorization: `Bearer ${accessToken}` },
    });
    if (me.ok) currentUser = (await me.json()) as User;
    return currentUser !== null;
  } catch {
    return false;
  }
}

/**
 * Paso 1 del login. Si la cuenta tiene MFA (o su rol lo exige y falta darlo de alta),
 * no hay sesión todavía: se devuelve mfa_token para el paso 2.
 */
export async function login(email: string, password: string): Promise<LoginResponse> {
  const data = await api<LoginResponse>('/auth/login', 'POST', {
    email,
    password,
    audience: 'web',
  });
  if (!data.mfa_required && !data.mfa_setup_required) setSession(data.access_token, data.user);
  return data;
}

/** Paso 2: código TOTP de una cuenta con MFA activo. */
export async function loginMFA(mfaToken: string, code: string): Promise<LoginResponse> {
  const data = await api<LoginResponse>('/auth/login/mfa', 'POST', { mfa_token: mfaToken, code });
  setSession(data.access_token, data.user);
  return data;
}

/** Alta obligatoria de MFA durante el login: genera el secreto. */
export async function loginMFASetup(mfaToken: string): Promise<MFASetup> {
  return api<MFASetup>('/auth/login/mfa/setup', 'POST', { mfa_token: mfaToken });
}

/** Alta obligatoria de MFA: confirma el primer código y abre la sesión. */
export async function loginMFAActivate(mfaToken: string, code: string): Promise<LoginResponse> {
  const data = await api<LoginResponse>('/auth/login/mfa/activate', 'POST', { mfa_token: mfaToken, code });
  setSession(data.access_token, data.user);
  return data;
}

/**
 * Login del superadmin (panel /plataforma). Con MFA activo la API responde 401 con
 * mfa_required y hay que reenviar con el código. Usa fetch directo: un 401 aquí no
 * debe disparar el refresh de una sesión de negocio guardada en la cookie.
 */
export async function platformLogin(email: string, password: string, code = ''): Promise<LoginResponse> {
  const res = await fetch(`${API}/auth/platform/login`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    credentials: 'include',
    body: JSON.stringify({ email, password, code }),
  });
  const data = (await res.json().catch(() => ({}))) as LoginResponse & { message?: string };
  if (res.status === 401 && data.mfa_required) return data;
  if (!res.ok) throw new ApiError(res.status, data.message || res.statusText);
  if (data.access_token) setSession(data.access_token, data.user);
  return data;
}

export async function logout(): Promise<void> {
  try {
    await api('/auth/logout', 'POST');
  } finally {
    clearSession();
  }
}

export { ApiError };
