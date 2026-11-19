export function money(n: number): string {
  return n.toLocaleString('es-MX', { style: 'currency', currency: 'MXN' });
}

export function pctDelta(today: number, yesterday: number): { text: string; up: boolean } | null {
  if (yesterday <= 0 && today <= 0) return null;
  if (yesterday <= 0) return { text: 'nuevo', up: true };
  const p = ((today - yesterday) / yesterday) * 100;
  return { text: `${p >= 0 ? '+' : ''}${p.toFixed(0)}% vs ayer`, up: p >= 0 };
}

export function timeHm(iso: string): string {
  const d = new Date(iso);
  return d.toLocaleTimeString('es-MX', { hour: '2-digit', minute: '2-digit' });
}

export function payLabel(method: string): string {
  const map: Record<string, string> = {
    cash: 'Efectivo',
    card: 'Tarjeta',
    transfer: 'Transferencia',
    voucher: 'Voucher',
    mixed: 'Mixto',
  };
  return map[method] || method;
}

export function payClass(method: string): string {
  if (method === 'cash') return 'success';
  if (method === 'card') return 'primary';
  if (method === 'transfer') return 'purple';
  if (method === 'voucher') return 'warning';
  return 'neutral';
}

export function apptClass(status: string): string {
  if (status === 'completed' || status === 'confirmed') return 'success';
  if (status === 'cancelled' || status === 'no_show') return 'danger';
  if (status === 'in_progress') return 'primary';
  return 'neutral';
}
