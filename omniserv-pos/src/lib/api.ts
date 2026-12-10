import type { LoginResponse, MFASetup, User } from './types';
import { isTauriEnvironment } from './native';
import { guardarParaSW } from './idb';

/**
 * Origen de la API. En la web queda vacío (misma ruta `/api/v1` que sirve Caddy o el
 * proxy de Vite). La app de escritorio (Tauri) no tiene servidor propio: se compila con
 * `VITE_API_URL=https://app.tudominio.com` (D.4).
 */
const API_ORIGIN = String(import.meta.env.VITE_API_URL || '').replace(/\/+$/, '');
export const API_BASE = `${API_ORIGIN}/api/v1`;
const API = API_BASE;

/**
 * Modo terminal: sesión con audiencia `pos` y refresh en el body, porque la cookie
 * `SameSite=Lax` del dominio de la API no llega desde otro origen (D.4). Lo usan la app de
 * escritorio y la PWA publicada en otro dominio, como GitHub Pages (PWA.8), que se compila
 * con `VITE_SESION_TERMINAL=1`. Servida desde el mismo dominio de la API, la web sigue
 * usando la cookie HttpOnly.
 */
const ESCRITORIO = isTauriEnvironment();
const TERMINAL = ESCRITORIO || import.meta.env.VITE_SESION_TERMINAL === '1';
const CREDENTIALS: RequestCredentials = TERMINAL ? 'omit' : 'include';
const REFRESH_KEY = 'omniserv_refresh_token';
const DEVICE_KEY = 'omniserv_device_id';

let accessToken: string | null = null;
let currentUser: User | null = null;

// Background Sync (PWA.2): el service worker envía la cola de ventas aunque la página esté
// cerrada; para eso lee de IndexedDB la URL absoluta de la API y el token de acceso vigente
// (vida corta; se borra al cerrar sesión). En la app de escritorio la cola la envía Rust.
if (!isTauriEnvironment() && typeof window !== 'undefined') {
  void guardarParaSW('api_base', new URL(API_BASE, location.href).href.replace(/\/+$/, ''));
}

function usarToken(token: string | null): void {
  accessToken = token;
  if (!isTauriEnvironment()) void guardarParaSW('access_token', token || '');
}

export function getAccessToken(): string | null {
  return accessToken;
}

export function getUser(): User | null {
  return currentUser;
}

export function setSession(token: string, user: User): void {
  usarToken(token);
  currentUser = user;
}

export function clearSession(): void {
  usarToken(null);
  currentUser = null;
  storeRefresh('');
}

function readStorage(key: string): string {
  try {
    return localStorage.getItem(key) || '';
  } catch {
    return '';
  }
}

function writeStorage(key: string, value: string): void {
  try {
    if (value) localStorage.setItem(key, value);
    else localStorage.removeItem(key);
  } catch {
    /* almacenamiento no disponible: la sesión dura lo que la ventana */
  }
}

/** En la app de escritorio el refresh se guarda localmente; en la web vive en la cookie. */
function storeRefresh(token: string | undefined): void {
  if (TERMINAL) writeStorage(REFRESH_KEY, token || '');
}

/** Dispositivo vinculado a esta terminal con el código de Ajustes (F2.11). */
export function getDeviceId(): string {
  return readStorage(DEVICE_KEY);
}

export function setDeviceId(id: string): void {
  writeStorage(DEVICE_KEY, id);
  if (!isTauriEnvironment()) void guardarParaSW('device_id', id);
}

function startSession(data: LoginResponse): void {
  setSession(data.access_token, data.user);
  storeRefresh(data.refresh_token);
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
    credentials: CREDENTIALS,
    body: body === undefined ? undefined : JSON.stringify(body),
  });

  if (res.status === 401 && !retried && !path.startsWith('/auth/login') && !path.startsWith('/auth/terminal') && path !== '/auth/refresh') {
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
  return (await renovarSesion()) === 'ok';
}

/**
 * Renueva la sesión y dice por qué no se pudo (D.20): 'sin-red' (no hubo respuesta: el POS
 * puede abrir con los datos guardados) o 'rechazado' (no hay sesión o el servidor la negó).
 */
export async function renovarSesion(): Promise<'ok' | 'sin-red' | 'rechazado'> {
  const stored = TERMINAL ? readStorage(REFRESH_KEY) : '';
  if (TERMINAL && !stored) return 'rechazado';
  let data: Response;
  try {
    data = await fetch(`${API}/auth/refresh`, {
      method: 'POST',
      credentials: CREDENTIALS,
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(TERMINAL ? { refresh_token: stored } : {}),
    });
  } catch {
    return 'sin-red';
  }
  try {
    if (!data.ok) {
      // Refresh rechazado (revocado, expirado o reusado): no reintentar con el mismo.
      if (data.status === 401) storeRefresh('');
      // Caddy sin la API detrás (502/503/504) también cuenta como "sin red".
      return data.status >= 502 && data.status <= 504 ? 'sin-red' : 'rechazado';
    }
    const json = (await data.json()) as { access_token: string; refresh_token?: string };
    usarToken(json.access_token);
    storeRefresh(json.refresh_token);
    const me = await fetch(`${API}/auth/me`, {
      credentials: CREDENTIALS,
      headers: { Authorization: `Bearer ${accessToken}` },
    });
    if (me.ok) currentUser = (await me.json()) as User;
    return currentUser !== null ? 'ok' : 'rechazado';
  } catch {
    return 'sin-red';
  }
}

/** ¿Hay una sesión que se pueda renovar? En el .exe, el refresh guardado; en la web, la cookie (no se ve). */
export function haySesionGuardada(): boolean {
  return TERMINAL ? Boolean(readStorage(REFRESH_KEY)) : true;
}

/**
 * Paso 1 del login. Si la cuenta tiene MFA (o su rol lo exige y falta darlo de alta),
 * no hay sesión todavía: se devuelve mfa_token para el paso 2.
 * Si esta terminal está vinculada, se manda su `device_id` para que el token lleve el
 * claim `did` que exige `/sync/batch` (F2.11). Si el dispositivo fue revocado, se olvida
 * y se entra sin él: la terminal se puede volver a vincular desde Ajustes.
 */
export async function login(email: string, password: string): Promise<LoginResponse> {
  const audience = TERMINAL ? 'pos' : 'web';
  const deviceId = getDeviceId();
  let data: LoginResponse;
  try {
    data = await api<LoginResponse>('/auth/login', 'POST', {
      email,
      password,
      audience,
      ...(deviceId ? { device_id: deviceId } : {}),
    });
  } catch (err) {
    if (!(deviceId && err instanceof ApiError && err.status === 403)) throw err;
    setDeviceId('');
    data = await api<LoginResponse>('/auth/login', 'POST', { email, password, audience });
  }
  if (!data.mfa_required && !data.mfa_setup_required) startSession(data);
  return data;
}

/** Vincula esta terminal con el código de pairing generado en Ajustes (F2.11). */
export async function enrollThisDevice(pairingCode: string, deviceName: string): Promise<string> {
  const res = await api<{ device_id: string }>('/auth/devices/enroll', 'POST', {
    pairing_code: pairingCode.trim().toUpperCase(),
    device_name: deviceName,
    device_type: 'pos',
    os_info: ESCRITORIO ? 'app de escritorio' : navigator.userAgent.slice(0, 120),
    app_version: ESCRITORIO ? 'desktop' : 'web',
  });
  setDeviceId(res.device_id);
  return res.device_id;
}

/** ¿El token actual está ligado a un dispositivo? (claim `did`). */
export function sessionHasDevice(): boolean {
  if (!accessToken) return false;
  try {
    const part = accessToken.split('.')[1].replace(/-/g, '+').replace(/_/g, '/');
    const claims = JSON.parse(atob(part)) as { did?: string };
    return Boolean(claims.did);
  } catch {
    return false;
  }
}

/** Paso 2: código TOTP de una cuenta con MFA activo. */
// ─── D.37: terminal activada con el código de activación (como la app de Android) ───
// El código OMNI-XXXX-XXXX-XXXX vincula esta computadora o navegador al negocio; después
// cada persona entra con su PIN. La terminal guarda su id y un secreto (solo aquí).
const TERMINAL_KEY = 'omniserv_terminal';

export interface TerminalPersona { id: string; name: string; role: string; has_pin: boolean }
export interface TerminalInfo {
  tenant_id: string;
  tenant_name: string;
  device_id: string;
  secret?: string;
  people: TerminalPersona[];
  owner_can_set_pin: boolean;
}
interface TerminalGuardada { tenant_id: string; device_id: string; secret: string; tenant_name: string }

export function terminalGuardada(): TerminalGuardada | null {
  try {
    const t = JSON.parse(readStorage(TERMINAL_KEY) || 'null');
    return t && t.tenant_id && t.device_id && t.secret ? t : null;
  } catch {
    return null;
  }
}

export function olvidarTerminal(): void {
  const t = terminalGuardada();
  writeStorage(TERMINAL_KEY, '');
  if (t && getDeviceId() === t.device_id) setDeviceId('');
}

export async function activarTerminal(code: string, name: string): Promise<TerminalInfo> {
  const data = await api<TerminalInfo>('/auth/terminal/activar', 'POST', {
    code: code.trim(),
    name: name.trim(),
    os: ESCRITORIO ? 'app de escritorio' : navigator.userAgent.slice(0, 120),
  });
  writeStorage(TERMINAL_KEY, JSON.stringify({
    tenant_id: data.tenant_id, device_id: data.device_id, secret: data.secret, tenant_name: data.tenant_name,
  }));
  // Queda como la terminal vinculada: las ventas sin internet se envían con ella (F2.11).
  setDeviceId(data.device_id);
  return data;
}

function terminalAuth() {
  const t = terminalGuardada();
  if (!t) throw new Error('Esta computadora no está activada con un código.');
  return { tenant_id: t.tenant_id, device_id: t.device_id, secret: t.secret };
}

/** Quién puede entrar en esta terminal. Si la terminal fue dada de baja, se olvida. */
export async function personasTerminal(): Promise<TerminalInfo> {
  try {
    return await api<TerminalInfo>('/auth/terminal/personas', 'POST', terminalAuth());
  } catch (err) {
    if (err instanceof ApiError && err.status === 401) olvidarTerminal();
    throw err;
  }
}

export async function entrarConPIN(userId: string, pin: string): Promise<LoginResponse> {
  const audience = TERMINAL ? 'pos' : 'web';
  let data: LoginResponse;
  try {
    data = await api<LoginResponse>('/auth/terminal/entrar', 'POST', { ...terminalAuth(), user_id: userId, pin: pin.trim(), audience });
  } catch (err) {
    if (err instanceof ApiError && err.status === 401 && /terminal/.test(err.message)) olvidarTerminal();
    throw err;
  }
  if (!data.mfa_required && !data.mfa_setup_required) startSession(data);
  return data;
}

// D.35: entrar con un código de 6 dígitos al correo (sin depender de la contraseña temporal).
// En desarrollo sin SMTP el servidor devuelve el código en `dev_code` para poder probar.
export async function pedirCodigo(email: string): Promise<{ status: string; dev_code?: string }> {
  return api<{ status: string; dev_code?: string }>('/auth/login/codigo/pedir', 'POST', { email: email.trim() });
}
export async function loginConCodigo(email: string, code: string): Promise<LoginResponse> {
  const audience = TERMINAL ? 'pos' : 'web';
  const deviceId = getDeviceId();
  const body = { email: email.trim(), code: code.trim(), audience };
  let data: LoginResponse;
  try {
    data = await api<LoginResponse>('/auth/login/codigo', 'POST', deviceId ? { ...body, device_id: deviceId } : body);
  } catch (err) {
    // Igual que login(): una terminal dada de baja entra sin ella. El código ya se usó, así que
    // aquí no se puede reintentar: se borra la terminal y se pide entrar con un código nuevo.
    if (deviceId && err instanceof ApiError && err.status === 403) {
      setDeviceId('');
      throw new Error('Esta terminal ya no está vinculada. Pide un código nuevo para entrar.');
    }
    throw err;
  }
  if (!data.mfa_required && !data.mfa_setup_required) startSession(data);
  return data;
}
// Pone una contraseña nueva con el código ("¿Olvidaste tu contraseña?" y "Cambiar mi contraseña").
// Cierra las sesiones abiertas de esa cuenta.
export async function contrasenaConCodigo(email: string, code: string, nueva: string): Promise<void> {
  await api('/auth/password/codigo', 'POST', { email: email.trim(), code: code.trim(), new_password: nueva });
}
export async function loginMFA(mfaToken: string, code: string): Promise<LoginResponse> {
  const data = await api<LoginResponse>('/auth/login/mfa', 'POST', { mfa_token: mfaToken, code });
  startSession(data);
  return data;
}

/** Alta obligatoria de MFA durante el login: genera el secreto. */
export async function loginMFASetup(mfaToken: string): Promise<MFASetup> {
  return api<MFASetup>('/auth/login/mfa/setup', 'POST', { mfa_token: mfaToken });
}

/** Alta obligatoria de MFA: confirma el primer código y abre la sesión. */
export async function loginMFAActivate(mfaToken: string, code: string): Promise<LoginResponse> {
  const data = await api<LoginResponse>('/auth/login/mfa/activate', 'POST', { mfa_token: mfaToken, code });
  startSession(data);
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
    // En la app de escritorio el refresh va en el body para que la API lo revoque.
    await api('/auth/logout', 'POST', TERMINAL ? { refresh_token: readStorage(REFRESH_KEY) } : undefined);
  } finally {
    clearSession();
  }
}

export { ApiError };
