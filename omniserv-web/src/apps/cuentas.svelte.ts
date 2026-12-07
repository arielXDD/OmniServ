// Cuentas para cobrar por transferencia en las apps por plantilla (D.22).
// Las apps por plantilla no tienen servidor: las cuentas se guardan en este dispositivo
// (localStorage) y las comparten todas las plantillas abiertas en él.

export type Cuenta = { clabe: string; titular: string };

const CLAVE = 'omniserv_app_cuentas_transferencia';
export const MAX_CUENTAS = 10;
/** Cuenta con la que arranca la demostración: se avisa que hay que cambiarla. */
export const EJEMPLO: Cuenta = { clabe: '002010077777777771', titular: 'Cuenta de ejemplo' };

function leer(): Cuenta[] {
  try {
    const raw = localStorage.getItem(CLAVE);
    if (raw === null) return [EJEMPLO];
    const v = JSON.parse(raw);
    return Array.isArray(v)
      ? v.filter((c) => typeof c?.clabe === 'string' && typeof c?.titular === 'string').slice(0, MAX_CUENTAS)
      : [];
  } catch {
    return [];
  }
}

export const cuentas = $state<{ lista: Cuenta[] }>({ lista: leer() });

/** Limpia y valida como la API del POS: CLABE de 18 números y titular de hasta 80 caracteres. */
export function validar(lista: Cuenta[]): { ok: Cuenta[] } | { error: string } {
  const ok: Cuenta[] = [];
  for (const [i, c] of lista.entries()) {
    const clabe = c.clabe.replace(/\s+/g, '');
    const titular = c.titular.trim();
    if (!clabe && !titular) continue;
    if (!/^\d{18}$/.test(clabe)) return { error: `Cuenta ${i + 1}: la CLABE debe tener 18 números.` };
    if ([...titular].length > 80) return { error: `Cuenta ${i + 1}: el titular admite hasta 80 caracteres.` };
    ok.push({ clabe, titular });
  }
  if (ok.length > MAX_CUENTAS) return { error: `Se admiten hasta ${MAX_CUENTAS} cuentas.` };
  return { ok };
}

export function guardar(lista: Cuenta[]) {
  cuentas.lista = lista;
  try {
    localStorage.setItem(CLAVE, JSON.stringify(lista));
  } catch {
    // Sin almacenamiento (modo privado): quedan solo mientras la app esté abierta.
  }
}

/** 002 010 07777777777 1: banco, plaza, cuenta y dígito verificador. */
export const clabeLegible = (c: string) => c.replace(/^(\d{3})(\d{3})(\d{11})(\d)$/, '$1 $2 $3 $4');

/** Texto del QR: el mismo que usan el POS y la app del teléfono. */
export const textoQr = (c: Cuenta) => `CLABE: ${c.clabe}` + (c.titular.trim() ? `\nTitular: ${c.titular.trim()}` : '');
