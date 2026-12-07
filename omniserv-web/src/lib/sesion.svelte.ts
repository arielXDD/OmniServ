// Sesión de "Mi cuenta" compartida por la galería (ícono y filtro "Tuyas") y la vista de la cuenta.
// La cookie es HttpOnly: aquí solo se guarda lo que respondió /cuenta/perfil.
import { templatesForPayment } from './offerings';

export type Order = {
  id: string;
  business_name: string;
  billing: 'monthly' | 'annual';
  scale_tier: string;
  users: number;
  branches: number;
  service_ids: string[];
  vertical_id: string;
  amount_cents: number;
  status: 'provisioned' | 'pending';
  created_at: string;
  paid_at: string | null;
  slug: string;
  /** Correo de la cuenta del negocio (puede ser distinto al de Mi cuenta). */
  owner_email?: string;
};
export type Profile = { email: string; name: string; created_at: string; orders: Order[]; has_password?: boolean };

export const sesion = $state<{ profile: Profile | null; checked: boolean }>({ profile: null, checked: false });

let pending: Promise<void> | null = null;

export function cargarSesion(): Promise<void> {
  if (sesion.checked) return Promise.resolve();
  pending ??= fetch('/api/v1/cuenta/perfil', { credentials: 'same-origin' })
    .then(async (r) => {
      sesion.profile = r.ok ? ((await r.json()) as Profile) : null;
    })
    .catch(() => {
      sesion.profile = null;
    })
    .finally(() => {
      sesion.checked = true;
      pending = null;
    });
  return pending;
}

export function iniciales(name: string): string {
  const parts = name.trim().split(/\s+/).filter(Boolean);
  return ((parts[0]?.[0] ?? '') + (parts.length > 1 ? parts[parts.length - 1][0] : '')).toUpperCase() || '?';
}

/** Ids de plantilla (de lib/offerings) que cubre algún negocio pagado de la cuenta. */
export function plantillasPropias(profile: Profile | null): Set<string> {
  const ids = new Set<string>();
  for (const o of profile?.orders ?? []) {
    if (o.status !== 'provisioned') continue;
    for (const t of templatesForPayment(o.service_ids, null)) ids.add(t.id);
  }
  return ids;
}
