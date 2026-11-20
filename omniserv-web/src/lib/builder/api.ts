import type { Page } from './model';

// Cliente de la API de sitios (módulo `sites`). El token de sesión vive solo en memoria del editor:
// no se guarda en el navegador, así que al recargar hay que volver a iniciar sesión para publicar.
const API = '/api/v1';

export class ApiError extends Error {
  constructor(public status: number, message: string) { super(message); }
}

async function req<T>(method: string, path: string, opts: { token?: string; body?: unknown; form?: FormData } = {}): Promise<T> {
  const headers: Record<string, string> = {};
  if (opts.token) headers.Authorization = `Bearer ${opts.token}`;
  if (opts.body !== undefined) headers['Content-Type'] = 'application/json';
  let res: Response;
  try {
    res = await fetch(API + path, { method, headers, body: opts.form ?? (opts.body !== undefined ? JSON.stringify(opts.body) : undefined) });
  } catch {
    throw new ApiError(0, 'Sin conexión con el servidor. Revisa tu internet e intenta de nuevo.');
  }
  if (res.status === 204) return undefined as T;
  const data = await res.json().catch(() => ({}));
  if (!res.ok) throw new ApiError(res.status, (data as { message?: string }).message || 'No se pudo completar la operación.');
  return data as T;
}

export type LoginResult = { token: string } | { mfaToken: string } | { setupRequired: true };

export async function login(email: string, password: string): Promise<LoginResult> {
  const r = await req<{ access_token?: string; mfa_required?: boolean; mfa_setup_required?: boolean; mfa_token?: string }>(
    'POST', '/auth/login', { body: { email, password, audience: 'web' } });
  if (r.access_token) return { token: r.access_token };
  if (r.mfa_required && r.mfa_token) return { mfaToken: r.mfa_token };
  return { setupRequired: true };
}
export async function loginMfa(mfaToken: string, code: string): Promise<string> {
  const r = await req<{ access_token: string }>('POST', '/auth/login/mfa', { body: { mfa_token: mfaToken, code } });
  return r.access_token;
}

export type SiteInfo = { slug: string; draft: Page | null; published: boolean; published_at: string | null };
export const getSite = (token: string) => req<SiteInfo>('GET', '/site', { token });
export const saveDraft = (token: string, page: Page) => req<void>('PUT', '/site', { token, body: page });
export const publish = (token: string) => req<{ published_at: string }>('POST', '/site/publish', { token });
export const unpublish = (token: string) => req<void>('DELETE', '/site/publish', { token });

/** Sube cada imagen pegada (data:) a la API y devuelve la página con las direcciones definitivas. */
export async function uploadImages(token: string, page: Page, onProgress?: (done: number, total: number) => void): Promise<Page> {
  const json = JSON.stringify(page);
  const found = [...new Set(json.match(/data:image\/[a-z]+;base64,[A-Za-z0-9+/=]+/g) ?? [])];
  let out = json;
  for (let i = 0; i < found.length; i++) {
    onProgress?.(i, found.length);
    const blob = await (await fetch(found[i])).blob();
    const form = new FormData();
    form.append('file', blob, `imagen-${i + 1}.webp`);
    const { url } = await req<{ url: string }>('POST', '/site/assets', { token, form });
    out = out.split(found[i]).join(url);
  }
  onProgress?.(found.length, found.length);
  return JSON.parse(out);
}

// ── Público ────────────────────────────────────────────────────────────────
export const getPublicSite = (slug: string) => req<{ page: Page; published_at: string }>('GET', `/public/sites/${encodeURIComponent(slug)}`);
export type RequestKind = 'contacto' | 'pedido' | 'apartado' | 'cotizacion' | 'reserva';
export const sendRequest = (slug: string, body: { kind: RequestKind; name: string; contact: string; message?: string; payload?: Record<string, unknown> }) =>
  req<{ folio: string }>('POST', `/public/sites/${encodeURIComponent(slug)}/requests`, { body });
