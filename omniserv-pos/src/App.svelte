<script lang="ts">
  import { onMount } from 'svelte';
  import {
    Home, ShoppingCart, Calendar, Users, Package, BarChart2, Settings,
    LogOut, Sparkles, Store, Sliders, Globe, LifeBuoy, PackagePlus,
  } from 'lucide-svelte';
  import { api, login, loginMFA, loginMFASetup, loginMFAActivate, logout, getUser, tryRefresh, renovarSesion, enrollThisDevice, sessionHasDevice, getDeviceId, pedirCodigo, loginConCodigo, contrasenaConCodigo, terminalGuardada, olvidarTerminal, activarTerminal, personasTerminal, entrarConPIN, type TerminalInfo, type TerminalPersona } from './lib/api';
  import { isTauriEnvironment } from './lib/native';
  import { guardarFoto, leerFoto, borrarFoto, fechaFoto } from './lib/sinConexion';
  import type { LoginResponse, MFASetup } from './lib/types';
  import { NativePOS } from './lib/native';
  import { WebOutbox, isNetworkError } from './lib/outbox';
  import type {
    Tab, CatalogItem, CartLine, Shift, Appointment, Customer, CustomerHistory,
    InventoryRow, Supplier, PurchaseOrder, Overview, RecentSale, User, Staff, Device, TenantSettings, TicketResponse,
  } from './lib/types';
  import Inicio from './views/Inicio.svelte';
  import Pos from './views/Pos.svelte';
  import Citas from './views/Citas.svelte';
  import Clientes from './views/Clientes.svelte';
  import Inventario from './views/Inventario.svelte';
  import Reportes from './views/Reportes.svelte';
  import Config from './views/Config.svelte';
  import Ayuda from './views/Ayuda.svelte';
  import MasFunciones from './views/MasFunciones.svelte';
  // Vistas pesadas fuera del paquete inicial: se descargan al abrirlas.
  const loadTienda = () => import('./views/TiendaCliente.svelte');
  const loadSitio = () => import('./views/SitioWeb.svelte');
  import SectionSkeleton from './views/SectionSkeleton.svelte';
  import Splash from './lib/Splash.svelte';
  import BotonInstalar from './lib/BotonInstalar.svelte';
  import { borrarCacheDatos } from './lib/pwa.svelte';
  import { desactivarPush } from './lib/push';
  import NotFound from './views/NotFound.svelte';

  let user = $state<User | null>(null);
  let tab = $state<Tab>('inicio');
  let showStorefront = $state(false);
  // Plantillas y "Arma tu plan" viven en omniserv-web, aparte del POS.
  // Sitio público. Con VITE_WEB_URL=/ (modo presentación, D.30) web y POS comparten dirección.
  const WEB_URL = (import.meta.env.VITE_WEB_URL || 'http://localhost:5173').replace(/\/+$/, '');
  const WEB_INICIO = WEB_URL || '/';
  let toast = $state<{ msg: string; type: 'success' | 'error' } | null>(null);
  let loading = $state(true);
  let dataReady = $state(false);

  // En el .exe de una plantilla (D.24) el POS vive en /negocio/ (Vite `base`); en el resto, en /.
  const BASE = import.meta.env.BASE_URL;
  /** Plantilla del .exe ("OmniServ Salón"…): el .exe abre aquí (D.29) y ofrece "Ver la demostración" de la plantilla. Vacío en el navegador. */
  const PLANTILLA = import.meta.env.VITE_PLANTILLA_NOMBRE || '';
  function isAppPath(path: string) {
    const rel = path.startsWith(BASE) ? path.slice(BASE.length - 1) : path;
    const clean = rel.replace(/\/+$/, '') || '/';
    return clean === '/' || clean === '/index.html';
  }
  let missing = $state(!isAppPath(location.pathname));

  let pendingOutbox = $state(0);
  /** D.20: abierto sin internet con los datos guardados de la última vez (fecha ISO), o ''. */
  let sinRed = $state('');


  let catalog = $state<CatalogItem[]>([]);
  let cart = $state<CartLine[]>([]);
  let shift = $state<Shift | null>(null);
  let appointments = $state<Appointment[]>([]);
  let customers = $state<Customer[]>([]);
  let inventory = $state<InventoryRow[]>([]);
  let suppliers = $state<Supplier[]>([]);
  let purchaseOrders = $state<PurchaseOrder[]>([]);
  let overview = $state<Overview | null>(null);
  let salesHistory = $state<RecentSale[]>([]);
  let staff = $state<Staff[]>([]);
  let devices = $state<Device[]>([]);
  let lastPairing = $state<string | null>(null);
  let tenant = $state<TenantSettings | null>(null);
  // El POS es la app del negocio del cliente, no de OmniServ (D.25): lleva su nombre. Se recuerda
  // el último para mostrarlo también en el inicio de sesión de este dispositivo.
  const NEGOCIO_KEY = 'omniserv_pos_negocio';
  let negocioGuardado = $state(localStorage.getItem(NEGOCIO_KEY) || '');
  const negocio = $derived(tenant?.brand_name || tenant?.name || negocioGuardado);
  $effect(() => {
    const n = tenant?.brand_name || tenant?.name;
    if (n && n !== negocioGuardado) {
      negocioGuardado = n;
      try { localStorage.setItem(NEGOCIO_KEY, n); } catch { /* sin almacenamiento */ }
    }
    document.title = negocio ? `${negocio} — Punto de venta` : PLANTILLA || 'Punto de venta';
  });
  let activeTicket = $state<TicketResponse | null>(null);

  // Credenciales demo precargadas solo en desarrollo (hallazgo H6).
  // "Entrar a mi negocio" desde el sitio llega con #correo= (o ?email=) para no volver a
  // escribirlo (D.35). El fragmento no viaja al servidor; se quita de la barra al leerlo.
  const emailDeEnlace = (() => {
    const h = new URLSearchParams(location.hash.slice(1)).get('correo');
    if (h) history.replaceState(null, '', location.pathname + location.search);
    return (h ?? new URLSearchParams(location.search).get('email') ?? '').trim();
  })();
  let email = $state(emailDeEnlace || (import.meta.env.DEV ? 'admin@demo.com' : ''));
  let password = $state(import.meta.env.DEV ? 'OmniServ2026!' : '');
  // Login en dos pasos (MFA): 'code' = pedir código; 'setup' = alta obligatoria.
  let mfaStep = $state<'none' | 'code' | 'setup'>('none');
  let mfaToken = $state('');
  let mfaCode = $state('');
  let mfaSetup = $state<MFASetup | null>(null);
  // D.35: por defecto se entra con un código al correo; la contraseña queda como alternativa.
  // 'olvido' pone una contraseña nueva con el código.
  // D.37: 'activacion' = escribir el código de activación (OMNI-…) de la compra o de Ajustes;
  // 'pin' = esta terminal ya está activada: cada persona entra con su PIN.
  let loginModo = $state<'codigo' | 'password' | 'olvido' | 'activacion' | 'pin'>(emailDeEnlace ? 'codigo' : terminalGuardada() ? 'pin' : 'activacion');
  let codigoActivacion = $state('');
  let nombreTerminal = $state(isTauriEnvironment() ? 'Caja principal' : 'Navegador de caja');
  let terminal = $state<TerminalInfo | null>(null);
  let personaSel = $state<TerminalPersona | null>(null);
  let pinEntrada = $state('');
  let pinConfirma = $state('');
  let codigoEnviado = $state(false);
  let loginCodigo = $state('');
  let devCode = $state('');
  let nuevaPass = $state('');
  let enviando = $state(false);
  let shiftModal = $state(false);
  let closeModal = $state(false);
  let openingAmount = $state('2000.00');
  let closingAmount = $state('');

  function notify(msg: string, type: 'success' | 'error' = 'success') {
    toast = { msg, type };
    setTimeout(() => { toast = null; }, 3200);
  }

  async function loadAll() {
    if (!getUser() && !user) return;
    // Si alguna lectura falla por falta de red, no se sobrescribe la copia sin conexión (D.20).
    let faltoRed = false;
    const wrap = async <T,>(p: Promise<T>, fallback: T): Promise<T> => {
      try { return await p; } catch (err) { if (isNetworkError(err)) faltoRed = true; return fallback; }
    };
    try {
      shift = await api<Shift>('/pos/shifts/current');
    } catch (err) {
      if (isNetworkError(err)) faltoRed = true;
      shift = null;
    }
    const cat = await wrap(api<{ items: CatalogItem[] }>('/sync/catalog'), { items: [] });
    catalog = cat.items || [];
    if (NativePOS.isNative() && catalog.length > 0) {
      const itemsToCache = catalog.map((i) => ({
        id: i.id,
        sku: i.sku,
        name: i.name,
        item_type: i.type,
        base_price: i.base_price,
        tax_rate_pct: i.tax_rate_pct,
        is_active: i.is_active,
      }));
      await NativePOS.cacheCatalog(itemsToCache);
    }
    appointments = await wrap(api<Appointment[]>('/appointments'), []);
    customers = await wrap(api<Customer[]>('/customers'), []);
    inventory = await wrap(api<InventoryRow[]>('/inventory'), []);
    suppliers = await wrap(api<Supplier[]>('/inventory/suppliers'), []);
    purchaseOrders = await wrap(api<PurchaseOrder[]>('/inventory/purchase-orders'), []);
    overview = await wrap(api<Overview>('/reports/overview'), null);
    salesHistory = await wrap(api<RecentSale[]>('/reports/sales'), []);
    staff = await wrap(api<Staff[]>('/users'), []);
    devices = await wrap(api<Device[]>('/auth/devices'), []);
    tenant = await wrap(api<TenantSettings>('/tenant'), null);
    if (tenant && user) user = { ...user, modules: tenant.modules };
    dataReady = true;
    if (!faltoRed && user) guardarFoto<DatosSinRed>(user, { tenant, shift, catalog, customers, appointments, inventory });
  }

  type DatosSinRed = { tenant: TenantSettings | null; shift: Shift | null; catalog: CatalogItem[]; customers: Customer[]; appointments: Appointment[]; inventory: InventoryRow[] };

  /** D.20: sin internet, abre con la última copia del negocio. Devuelve false si no hay copia. */
  function abrirSinRed(): boolean {
    const f = leerFoto<DatosSinRed>();
    if (!f) return false;
    ({ tenant, shift, catalog, customers, appointments, inventory } = f.datos);
    user = f.user;
    sinRed = f.guardada;
    dataReady = true;
    tab = 'pos';
    return true;
  }

  /** Al volver el internet: renueva la sesión, envía las ventas guardadas y recarga. */
  async function reconectar() {
    if (!sinRed) return;
    const estado = await renovarSesion();
    if (estado === 'sin-red') return;
    sinRed = '';
    if (estado === 'rechazado') {
      user = null;
      borrarFoto();
      notify('Volvió el internet, pero tu sesión venció: inicia sesión. Las ventas guardadas se enviarán después.', 'error');
      return;
    }
    user = getUser();
    pendingOutbox = await WebOutbox.getPendingCount();
    if (pendingOutbox > 0) await syncOutboxQueue();
    else await loadAll();
    notify('Volvió el internet: datos al día.');
  }

  function goHome() {
    history.replaceState({}, '', BASE);
    missing = false;
  }

  // El splash (PWA.1) se ve al menos un momento aunque la sesión cargue muy rápido.
  const esperaSplash = () => new Promise((r) => setTimeout(r, 700));

  onMount(async () => {
    const splash = esperaSplash();
    if (NativePOS.isNative()) {
      await NativePOS.init();
    }
    window.addEventListener('online', reconectar);
    // Background Sync (PWA.2): el service worker avisa cuando envió la cola en segundo plano.
    navigator.serviceWorker?.addEventListener('message', async (ev) => {
      if (ev.data?.type !== 'COLA_ENVIADA') return;
      pendingOutbox = await WebOutbox.getPendingCount();
      const { aplicadas = 0, duplicadas = 0, rechazadas = 0 } = ev.data;
      if (aplicadas + duplicadas > 0) notify(`Se enviaron ${aplicadas + duplicadas} ventas guardadas sin conexión.`);
      if (rechazadas > 0) notify(`${rechazadas} ventas guardadas fueron rechazadas por el servidor.`, 'error');
      if (user && !sinRed) await loadAll();
    });
    const estado = await renovarSesion();
    if (estado === 'sin-red' && abrirSinRed()) {
      pendingOutbox = await WebOutbox.getPendingCount();
      await splash;
      loading = false;
      return;
    }
    // Sesión rechazada (vencida o cerrada en otro lado): la copia ya no vale.
    if (estado === 'rechazado') borrarFoto();
    user = getUser();
    if (user) await loadAll();
    await splash;
    loading = false;
  });

  async function enterSession(data: LoginResponse) {
    mfaStep = 'none';
    mfaToken = '';
    mfaCode = '';
    mfaSetup = null;
    password = '';
    user = data.user;
    tab = data.user.role === 'cajero' ? 'pos' : 'inicio';
    notify(`Bienvenido, ${data.user.full_name}`);
    await loadAll();
  }

  // ─── D.37: terminal activada con el código de activación ───
  async function cargarPersonas() {
    try {
      terminal = await personasTerminal();
    } catch (err) {
      terminal = null;
      if (!terminalGuardada()) { loginModo = 'activacion'; notify(err instanceof Error ? err.message : 'Vuelve a activar esta terminal', 'error'); return; }
      if (isNetworkError(err)) notify('Sin conexión: para entrar necesitas internet.', 'error');
      else notify(err instanceof Error ? err.message : 'No se pudo leer la terminal', 'error');
    }
  }

  async function onActivar(e: Event) {
    e.preventDefault();
    enviando = true;
    try {
      terminal = await activarTerminal(codigoActivacion, nombreTerminal);
      codigoActivacion = '';
      loginModo = 'pin';
      personaSel = null;
      notify(`Terminal activada para ${terminal.tenant_name}`);
    } catch (err) {
      if (isNetworkError(err)) { notify('Sin conexión: para activar necesitas internet.', 'error'); return; }
      notify(err instanceof Error ? err.message : 'No se pudo activar', 'error');
    } finally {
      enviando = false;
    }
  }

  function elegirPersona(p: TerminalPersona) {
    personaSel = p;
    pinEntrada = '';
    pinConfirma = '';
  }

  // El dueño sin PIN lo crea aquí (solo si la terminal se activó con el código del pago).
  const creaPin = $derived(Boolean(personaSel && !personaSel.has_pin));

  async function onEntrarPIN(e: Event) {
    e.preventDefault();
    if (!personaSel) return;
    if (creaPin && pinEntrada !== pinConfirma) { notify('Los dos PIN no coinciden', 'error'); return; }
    enviando = true;
    try {
      await completarLogin(() => entrarConPIN(personaSel!.id, pinEntrada), () => { pinEntrada = ''; pinConfirma = ''; });
    } finally {
      enviando = false;
      if (!terminalGuardada()) { terminal = null; loginModo = 'activacion'; }
    }
  }

  function desactivarTerminal() {
    if (!confirm('¿Olvidar la activación en esta computadora? Para volver a entrar con PIN tendrás que escribir otra vez un código de activación.')) return;
    olvidarTerminal();
    terminal = null;
    personaSel = null;
    loginModo = 'activacion';
  }

  $effect(() => {
    if (!user && loginModo === 'pin' && !terminal) cargarPersonas();
  });

  function cambiarModo(m: 'codigo' | 'password' | 'olvido' | 'activacion' | 'pin') {
    loginModo = m;
    personaSel = null;
    codigoEnviado = false;
    loginCodigo = '';
    devCode = '';
    nuevaPass = '';
  }

  async function onPedirCodigo(e?: Event) {
    e?.preventDefault();
    if (!email.trim()) { notify('Escribe tu correo', 'error'); return; }
    enviando = true;
    try {
      const r = await pedirCodigo(email);
      devCode = r.dev_code ?? '';
      codigoEnviado = true;
      loginCodigo = '';
      notify(devCode ? 'Código generado (modo de prueba: se muestra abajo)' : 'Te enviamos un código a tu correo');
    } catch (err) {
      if (isNetworkError(err)) { notify('Sin conexión: para iniciar sesión necesitas internet.', 'error'); return; }
      notify(err instanceof Error ? err.message : 'No se pudo enviar el código', 'error');
    } finally {
      enviando = false;
    }
  }

  async function onEntrarConCodigo(e: Event) {
    e.preventDefault();
    await completarLogin(() => loginConCodigo(email, loginCodigo), () => { loginCodigo = ''; });
  }

  async function onOlvido(e: Event) {
    e.preventDefault();
    enviando = true;
    try {
      await contrasenaConCodigo(email, loginCodigo, nuevaPass);
      const nueva = nuevaPass;
      cambiarModo('password');
      password = nueva;
      notify('Listo: tu contraseña nueva ya funciona. Toca "Iniciar sesión".');
    } catch (err) {
      if (isNetworkError(err)) { notify('Sin conexión: necesitas internet para cambiar la contraseña.', 'error'); return; }
      notify(err instanceof Error ? err.message : 'No se pudo cambiar la contraseña', 'error');
    } finally {
      enviando = false;
    }
  }

  async function onLogin(e: Event) {
    e.preventDefault();
    await completarLogin(() => login(email, password));
  }

  // Lo común a entrar con contraseña o con código: verificación en dos pasos y abrir la sesión.
  async function completarLogin(entrar: () => Promise<LoginResponse>, alFallar?: () => void) {
    try {
      const data = await entrar();
      if (data.mfa_required && data.mfa_token) {
        mfaToken = data.mfa_token;
        mfaStep = 'code';
        return;
      }
      if (data.mfa_setup_required && data.mfa_token) {
        mfaToken = data.mfa_token;
        mfaSetup = await loginMFASetup(mfaToken);
        mfaStep = 'setup';
        return;
      }
      await enterSession(data);
    } catch (err) {
      if (isNetworkError(err)) {
        // D.19: la PWA abre sin internet, pero la sesión la da el servidor (abrirla sin red es D.20).
        notify('Sin conexión: para iniciar sesión necesitas internet. Con la sesión ya abierta, las ventas sin conexión se guardan y se envían después.', 'error');
        return;
      }
      alFallar?.();
      notify(err instanceof Error ? err.message : 'Credenciales inválidas', 'error');
    }
  }

  async function onMFASubmit(e: Event) {
    e.preventDefault();
    try {
      const data = mfaStep === 'setup'
        ? await loginMFAActivate(mfaToken, mfaCode.trim())
        : await loginMFA(mfaToken, mfaCode.trim());
      await enterSession(data);
    } catch (err) {
      mfaCode = '';
      notify(err instanceof Error ? err.message : 'Código inválido', 'error');
    }
  }

  function cancelMFA() {
    mfaStep = 'none';
    mfaToken = '';
    mfaCode = '';
    mfaSetup = null;
  }

  async function onLogout() {
    // Sin internet el servidor no se entera, pero la sesión local se cierra igual.
    // PWA.7: este navegador deja de recibir avisos del negocio al cerrar sesión.
    try { await desactivarPush(); } catch { /* sin red o sin suscripción */ }
    try { await logout(); } catch { /* sin red */ }
    borrarFoto();
    borrarCacheDatos(); // PWA.3: los datos del negocio guardados por el service worker
    sinRed = '';
    // En una terminal activada con código se vuelve a "¿Quién va a usarla?" (D.37).
    terminal = null;
    personaSel = null;
    loginModo = terminalGuardada() ? 'pin' : 'activacion';
    user = null;
    cart = [];
    shift = null;
    tab = 'inicio';
  }

  function askOpenShift() {
    shiftModal = true;
  }

  async function openShift() {
    const amount = Number(openingAmount);
    if (Number.isNaN(amount) || amount < 0) {
      notify('Monto inválido', 'error');
      return;
    }
    try {
      await api('/pos/shifts/open', 'POST', { opening_amount: amount });
      shiftModal = false;
      notify('Turno de caja abierto');
      await loadAll();
      tab = 'pos';
    } catch (err) {
      notify(err instanceof Error ? err.message : 'No se pudo abrir turno', 'error');
    }
  }

  function addToCart(item: CatalogItem) {
    const existing = cart.find((c) => c.item.id === item.id);
    if (existing) existing.quantity += 1;
    else cart = [...cart, { item, quantity: 1, discountPct: 0 }];
  }

  function updateQty(id: string, delta: number) {
    cart = cart
      .map((c) => (c.item.id === id ? { ...c, quantity: c.quantity + delta } : c))
      .filter((c) => c.quantity > 0);
  }

  function removeFromCart(id: string) {
    cart = cart.filter((c) => c.item.id !== id);
  }

  function setDiscount(id: string, pct: number) {
    const n = Math.min(100, Math.max(0, pct));
    cart = cart.map((c) => (c.item.id === id ? { ...c, discountPct: n } : c));
  }

  async function openDrawer() {
    try {
      if (NativePOS.isNative()) {
        await NativePOS.openDrawer();
      }
      await api('/pos/drawer/open', 'POST');
      notify('Apertura de cajón registrada');
    } catch (err) {
      notify(err instanceof Error ? err.message : 'No se pudo abrir cajón', 'error');
    }
  }

  async function processSale(method: 'cash' | 'card' | 'transfer', customerId: string) {
    if (cart.length === 0) return notify('El carrito está vacío', 'error');
    if (!shift) return notify('Abre un turno de caja primero', 'error');
    let total = 0;
    const items = cart.map((c) => {
      const line = c.item.base_price * (1 - c.discountPct / 100) * (1 + (c.item.tax_rate_pct || 16) / 100) * c.quantity;
      total += line;
      return { item_id: c.item.id, quantity: c.quantity, discount_pct: c.discountPct };
    });
    const salePayload = {
      event_id: crypto.randomUUID(),
      shift_id: shift.id,
      customer_id: customerId || undefined,
      items,
      payments: [{ method, amount: Math.round(total * 100) / 100 }],
    };

    try {
      const res = await api<{ sale_id: string; ticket_number: number }>('/pos/sales', 'POST', salePayload);
      notify('Venta cobrada');
      cart = [];
      await loadAll();
      if (res?.sale_id) {
        await printTicketById(res.sale_id);
      }
    } catch (err) {
      // Solo sin red se guarda para enviarla después (Tauri SQLite o localStorage). Si el
      // servidor respondió con un error (datos inválidos, turno cerrado…), reintentarla
      // tal cual volvería a fallar: se muestra el error y el carrito se conserva (QA.16).
      if (isNetworkError(err)) {
        try {
          await WebOutbox.enqueue('sale.create', salePayload);
          pendingOutbox = await WebOutbox.getPendingCount();
          notify(
            sessionHasDevice() || getDeviceId()
              ? 'Sin conexión: venta guardada en esta terminal; se enviará al sincronizar'
              : 'Sin conexión: venta guardada. Vincula esta terminal en Ajustes para poder enviarla',
            'success',
          );
          cart = [];
          return;
        } catch (enqueueErr) {
          console.error('Failed to enqueue sale to outbox:', enqueueErr);
        }
      }
      notify(err instanceof Error ? err.message : 'Error al cobrar', 'error');
    }
  }

  async function printTicketById(saleId: string) {
    try {
      const t = await api<TicketResponse>(`/pos/sales/${saleId}/ticket`);
      if (t) {
        activeTicket = t;
      }
    } catch (err) {
      console.error('Error al obtener comprobante de ticket:', err);
      notify(err instanceof Error ? `Ticket: ${err.message}` : 'No se pudo cargar el ticket', 'error');
    }
  }

  async function closeShift() {
    if (!shift) return;
    const amount = Number(closingAmount);
    if (Number.isNaN(amount) || amount < 0) {
      notify('Monto de cierre inválido', 'error');
      return;
    }
    try {
      await api(`/pos/shifts/${shift.id}/close`, 'POST', { closing_amount: amount, notes: '' });
      closeModal = false;
      notify('Turno cerrado');
      await loadAll();
    } catch (err) {
      notify(err instanceof Error ? err.message : 'No se pudo cerrar', 'error');
    }
  }

  async function voidSale(id: string) {
    const reason = window.prompt('Motivo de anulación (mín. 10 caracteres)');
    if (!reason || reason.trim().length < 10) {
      notify('Motivo demasiado corto', 'error');
      return;
    }
    try {
      await api(`/pos/sales/${id}/void`, 'POST', { reason: reason.trim() });
      notify('Ticket anulado');
      await loadAll();
    } catch (err) {
      notify(err instanceof Error ? err.message : 'No se pudo anular', 'error');
    }
  }

  async function createAppt(payload: { customer_id: string; staff_id: string; serviceId: string; start: string; notes: string }) {
    const start = new Date(payload.start);
    const end = new Date(start.getTime() + 45 * 60 * 1000);
    try {
      await api('/appointments', 'POST', {
        customer_id: payload.customer_id || null,
        staff_id: payload.staff_id,
        scheduled_start: start.toISOString(),
        scheduled_end: end.toISOString(),
        notes: payload.notes,
        item_ids: [payload.serviceId],
      });
      notify('Cita agendada');
      await loadAll();
    } catch (err) {
      notify(err instanceof Error ? err.message : 'No se pudo agendar', 'error');
    }
  }

  async function updateAppt(id: string, status: string) {
    try {
      await api(`/appointments/${id}/status`, 'PATCH', { status });
      await loadAll();
    } catch (err) {
      notify(err instanceof Error ? err.message : 'Error', 'error');
    }
  }

  async function createCustomer(payload: { full_name: string; phone: string; email: string; notes: string }) {
    try {
      await api('/customers', 'POST', payload);
      notify('Cliente guardado');
      await loadAll();
    } catch (err) {
      notify(err instanceof Error ? err.message : 'Error al guardar', 'error');
    }
  }

  async function updateCustomer(id: string, payload: { full_name: string; phone: string; email: string; notes: string }) {
    try {
      await api(`/customers/${id}`, 'PATCH', payload);
      notify('Ficha actualizada');
      await loadAll();
    } catch (err) {
      notify(err instanceof Error ? err.message : 'Error al actualizar', 'error');
    }
  }

  async function customerHistory(id: string): Promise<CustomerHistory> {
    return api<CustomerHistory>(`/customers/${id}/history`);
  }

  async function createSupplier(payload: Record<string, string>) {
    try {
      await api('/inventory/suppliers', 'POST', payload);
      notify('Proveedor registrado');
      await loadAll();
    } catch (err) {
      notify(err instanceof Error ? err.message : 'Error', 'error');
    }
  }

  async function createItem(payload: { name: string; type: string; base_price: number; track_inventory: boolean; min_stock: number; initial_qty: number }) {
    try {
      await api('/catalog/items', 'POST', payload);
      notify('Ítem creado');
      await loadAll();
    } catch (err) {
      notify(err instanceof Error ? err.message : 'Error al crear ítem', 'error');
    }
  }

  async function adjustStock(itemId: string, delta: number) {
    try {
      await api('/inventory/adjust', 'POST', { item_id: itemId, delta, note: 'ajuste manual' });
      await loadAll();
    } catch (err) {
      notify(err instanceof Error ? err.message : 'Error al ajustar', 'error');
    }
  }

  async function createPurchaseOrder(supplierId: string, items: { item_id: string; quantity: number; unit_cost: number }[]) {
    try {
      await api('/inventory/purchase-orders', 'POST', { supplier_id: supplierId, items });
      notify('Orden de compra generada');
      await loadAll();
    } catch (err) {
      notify(err instanceof Error ? err.message : 'Error al crear orden de compra', 'error');
    }
  }

  async function updatePOStatus(poId: string, status: string) {
    try {
      await api(`/inventory/purchase-orders/${poId}/status`, 'PATCH', { status });
      notify(status === 'received' ? 'Orden recibida e ingresada al stock' : 'Estado de orden actualizado');
      await loadAll();
    } catch (err) {
      notify(err instanceof Error ? err.message : 'Error al actualizar orden', 'error');
    }
  }

  async function syncOutboxQueue() {
    try {
      const res = await WebOutbox.sync();
      if (res.synced > 0 && res.errors.length === 0) {
        notify(`Sincronizadas ${res.synced} de ${res.total} ventas hechas sin conexión.`);
        await loadAll();
      } else if (res.synced > 0) {
        notify(`Sincronizadas ${res.synced} de ${res.total}. ${res.errors.join(' · ')}`, 'error');
        await loadAll();
      } else if (res.total === 0) {
        notify('No hay eventos pendientes por sincronizar.');
      } else {
        notify(`Error al sincronizar: ${res.errors.join(', ')}`, 'error');
      }
      pendingOutbox = await WebOutbox.getPendingCount();
    } catch (err) {
      notify(err instanceof Error ? err.message : 'Error de sincronización', 'error');
    }
  }

  async function saveTenant(payload: Partial<TenantSettings>) {
    try {
      tenant = await api<TenantSettings>('/tenant', 'PATCH', payload);
      if (user) user = { ...user, modules: tenant.modules };
      notify('Ajustes guardados. Vuelve a entrar para aplicar módulos en el token.');
      await loadAll();
    } catch (err) {
      notify(err instanceof Error ? err.message : 'No se pudo guardar', 'error');
    }
  }

  async function createUser(payload: { email: string; password: string; full_name: string; role: string }) {
    try {
      await api('/users', 'POST', payload);
      notify('Usuario creado');
      await loadAll();
    } catch (err) {
      notify(err instanceof Error ? err.message : 'No se pudo crear', 'error');
    }
  }

  async function patchUser(id: string, payload: { role?: string; status?: string }) {
    try {
      await api(`/users/${id}`, 'PATCH', payload);
      await loadAll();
    } catch (err) {
      notify(err instanceof Error ? err.message : 'No se pudo actualizar', 'error');
    }
  }

  // M2.4: PIN del empleado para los teléfonos activados (se verifica sin red en la app).
  async function setUserPin(id: string, pin: string | null): Promise<string | null> {
    try {
      if (pin === null) await api(`/users/${id}/pin`, 'DELETE');
      else await api(`/users/${id}/pin`, 'PUT', { pin });
      notify(pin === null ? 'PIN quitado' : 'PIN guardado: llega a los teléfonos en su siguiente sincronización');
      await loadAll();
      return null;
    } catch (err) {
      return err instanceof Error ? err.message : 'No se pudo guardar el PIN';
    }
  }

  function hasMod(flag: string): boolean {
    const mods = tenant?.modules ?? user?.modules ?? [];
    if (!mods.length) return true;
    const need = flag === 'citas' || flag === 'agenda' ? ['agenda', 'citas']
      : flag === 'inventario' || flag === 'inventory' ? ['inventory', 'inventario']
      : flag === 'clientes' || flag === 'crm' ? ['crm', 'clientes']
      : flag === 'pos' ? ['pos', 'caja']
      : [flag];
    return mods.some((m) => need.includes(m.toLowerCase()));
  }

  async function createPairing(name: string, type: string) {
    try {
      const res = await api<{ pairing_code: string }>('/auth/devices/pairing', 'POST', { name, type });
      lastPairing = res.pairing_code;
      notify('Código generado');
      await loadAll();
    } catch (err) {
      notify(err instanceof Error ? err.message : 'Error de pairing', 'error');
    }
  }

  // F2.11: vincular esta terminal. El token actual no lleva el dispositivo (claim `did`),
  // así que tras vincularla hay que volver a iniciar sesión.
  async function enrollThis(code: string, name: string) {
    try {
      await enrollThisDevice(code, name);
      await onLogout();
      notify('Terminal vinculada. Vuelve a iniciar sesión para usarla.');
    } catch (err) {
      notify(err instanceof Error ? err.message : 'No se pudo vincular la terminal', 'error');
    }
  }

  /** Vincular esta terminal en un paso (dueño o administrador): genera el código y lo usa aquí mismo. */
  async function enrollThisQuick(name: string) {
    try {
      const res = await api<{ pairing_code: string }>('/auth/devices/pairing', 'POST', { name, type: 'pos' });
      await enrollThis(res.pairing_code, name);
    } catch (err) {
      notify(err instanceof Error ? err.message : 'No se pudo vincular la terminal', 'error');
    }
  }

  // M1.8: desvincular un dispositivo. La app del teléfono borra sus datos al siguiente contacto.
  async function revokeDevice(id: string, reason: string) {
    try {
      await api(`/auth/devices/${id}/revoke`, 'POST', { reason });
      notify('Dispositivo desvinculado');
      await loadAll();
    } catch (err) {
      notify(err instanceof Error ? err.message : 'No se pudo desvincular', 'error');
    }
  }

  /** Tras agregar o quitar una función (D.23): el token nuevo trae los módulos y las secciones se recalculan. */
  async function membershipChanged() {
    await tryRefresh();
    await loadAll();
  }

  const canCharge = $derived(user?.role === 'owner' || user?.role === 'admin' || user?.role === 'cajero');
  const showMgmt = $derived(user?.role === 'owner' || user?.role === 'admin');
  const navOps = $derived((() => {
    const items: { id: Tab; label: string }[] = [];
    if (canCharge && hasMod('pos')) items.push({ id: 'pos', label: 'Cobrar' });
    if (hasMod('agenda')) items.push({ id: 'citas', label: 'Agenda' });
    if (!showMgmt) items.push({ id: 'inicio', label: 'Hoy' });
    return items;
  })());
  const navMgmt = $derived((() => {
    const items: { id: Tab; label: string }[] = [{ id: 'inicio', label: 'Hoy' }];
    if (hasMod('crm')) items.push({ id: 'clientes', label: 'Clientes' });
    if (hasMod('inventory')) items.push({ id: 'inventario', label: 'Inventario' });
    items.push({ id: 'reportes', label: 'Reportes' });
    if (hasMod('escaparate')) items.push({ id: 'sitio', label: 'Sitio web' });
    items.push({ id: 'funciones', label: 'Más funciones' });
    items.push({ id: 'config', label: 'Ajustes' });
    return items;
  })());
</script>

{#if missing}
  <NotFound onHome={goHome} />
{:else if loading}
  <Splash {negocio} />
{:else if showStorefront}
  {#await loadTienda()}<SectionSkeleton kind="inicio" frame />{:then { default: TiendaCliente }}
    <TiendaCliente
      {catalog}
      tenantName={tenant?.brand_name || tenant?.name || 'OmniServ Store'}
      onClosePortal={() => (showStorefront = false)}
    />
  {/await}
{:else if !user}
  <div class="login-wrap">
    <div class="login-card">
      <div class="brand">
        <div class="logo"><Sparkles size={18} color="#fff" /></div>
        <div>
          <!-- En el navegador (que puede ser compartido) no se muestra el último negocio que entró,
               salvo que esta caja esté activada con código; en el .exe sí (es la caja del negocio). -->
          <h1>{terminal?.tenant_name || terminalGuardada()?.tenant_name || (isTauriEnvironment() ? negocio : '') || PLANTILLA || 'Tu negocio'}</h1>
          <p>Punto de venta y gestión · con OmniServ</p>
        </div>
      </div>
      <!-- Home de la PWA (PWA.1, C6): instalar antes de entrar. -->
      <div class="instalar-login"><BotonInstalar /></div>
      {#if PLANTILLA}
        <a class="btn-outline plan-link volver" href="/?demo">Ver la demostración de {PLANTILLA}</a>
      {/if}
      {#if mfaStep === 'none'}
        {#if loginModo === 'activacion'}
          <p class="mfa-help">
            Escribe tu <strong>clave de activación</strong> (OMNI-XXXX-XXXX-XXXX): te la dimos al pagar y, si la perdiste, generas
            otra en "Mi cuenta" del sitio. Esta app queda con tu negocio, tu plan y tu personalización; después cada persona
            entra con su PIN.
          </p>
          <form onsubmit={onActivar}>
            <label for="act-code">Clave de activación</label>
            <input id="act-code" bind:value={codigoActivacion} placeholder="OMNI-XXXX-XXXX-XXXX" autocomplete="off" autocapitalize="characters" spellcheck="false" required />
            <label for="act-name">Nombre de esta caja</label>
            <input id="act-name" bind:value={nombreTerminal} maxlength="60" required />
            <button class="btn-solid" type="submit" disabled={enviando} style="width:100%;margin-top:8px;padding:11px">
              {enviando ? 'Activando…' : 'Activar esta computadora'}
            </button>
          </form>
          <div class="login-alt">
            <button type="button" class="link-btn" onclick={() => cambiarModo('codigo')}>¿Sin tu clave? Entra con un código a tu correo</button>
            <button type="button" class="link-btn" onclick={() => cambiarModo('password')}>Entrar con mi contraseña</button>
          </div>
        {:else if loginModo === 'pin'}
          {#if !terminal}
            <p class="mfa-help">Cargando quién puede entrar en esta caja…</p>
          {:else if !personaSel}
            <p class="mfa-help">Caja de <strong>{terminal.tenant_name}</strong>. ¿Quién va a usarla?</p>
            <div class="personas">
              {#each terminal.people as p (p.id)}
                {@const puede = p.has_pin || (p.role === 'owner' && terminal.owner_can_set_pin)}
                <button type="button" class="persona" disabled={!puede} onclick={() => elegirPersona(p)}>
                  <strong>{p.name}</strong>
                  <span>{p.role === 'owner' ? 'Dueño' : p.role === 'admin' ? 'Administrador' : p.role === 'cajero' ? 'Cajero' : p.role}{!p.has_pin ? (puede ? ' · crear PIN' : ' · sin PIN') : ''}</span>
                </button>
              {/each}
            </div>
            {#if terminal.people.some((p) => !p.has_pin && !(p.role === 'owner' && terminal?.owner_can_set_pin))}
              <p class="mfa-help small-help">Quien diga "sin PIN" todavía no puede entrar aquí: el dueño le pone uno en Ajustes → Usuarios.</p>
            {/if}
          {:else}
            <form onsubmit={onEntrarPIN}>
              <p class="mfa-help">
                {creaPin
                  ? `Hola, ${personaSel.name}. Crea tu PIN de 4 a 8 dígitos: con él entras a esta caja (y a los teléfonos del negocio).`
                  : `Hola, ${personaSel.name}. Escribe tu PIN.`}
              </p>
              <label for="pin-entrada">{creaPin ? 'PIN nuevo' : 'PIN'}</label>
              <input id="pin-entrada" type="password" bind:value={pinEntrada} inputmode="numeric" pattern={'[0-9]{4,8}'} minlength="4" maxlength="8" autocomplete="off" required />
              {#if creaPin}
                <label for="pin-confirma">Repite el PIN</label>
                <input id="pin-confirma" type="password" bind:value={pinConfirma} inputmode="numeric" pattern={'[0-9]{4,8}'} minlength="4" maxlength="8" autocomplete="off" required />
              {/if}
              <button class="btn-solid" type="submit" disabled={enviando} style="width:100%;margin-top:8px;padding:11px">
                {creaPin ? 'Guardar PIN y entrar' : 'Entrar'}
              </button>
              <button type="button" class="link-btn" onclick={() => (personaSel = null)}>Elegir otra persona</button>
            </form>
          {/if}
          <div class="login-alt">
            <button type="button" class="link-btn" onclick={() => cambiarModo('codigo')}>Entrar con un código a mi correo</button>
            <button type="button" class="link-btn" onclick={desactivarTerminal}>Olvidar la activación de esta computadora</button>
          </div>
        {:else if loginModo === 'password'}
          <form onsubmit={onLogin}>
            <label for="login-email">Correo</label>
            <input id="login-email" type="email" bind:value={email} autocomplete="email" required />
            <label for="login-password">Contraseña</label>
            <input id="login-password" type="password" bind:value={password} autocomplete="current-password" required />
            <button class="btn-solid" type="submit" style="width:100%;margin-top:8px;padding:11px">Iniciar sesión</button>
          </form>
          <div class="login-alt">
            <button type="button" class="link-btn" onclick={() => cambiarModo('codigo')}>Entrar con un código a mi correo</button>
            <button type="button" class="link-btn" onclick={() => cambiarModo('olvido')}>¿Olvidaste tu contraseña?</button>
          </div>
        {:else}
          <p class="mfa-help">
            {loginModo === 'olvido'
              ? 'Te mandamos un código a tu correo y con él pones una contraseña nueva.'
              : 'Escribe el correo con el que contrataste tu plan. Te mandamos un código de 6 dígitos para entrar; no necesitas contraseña.'}
          </p>
          <form onsubmit={onPedirCodigo}>
            <label for="login-email">Correo</label>
            <input id="login-email" type="email" bind:value={email} autocomplete="email" required readonly={codigoEnviado} />
            {#if !codigoEnviado}
              <button class="btn-solid" type="submit" disabled={enviando} style="width:100%;margin-top:8px;padding:11px">
                {enviando ? 'Enviando…' : 'Enviarme un código'}
              </button>
            {/if}
          </form>
          {#if codigoEnviado}
            <form onsubmit={loginModo === 'olvido' ? onOlvido : onEntrarConCodigo}>
              {#if devCode}
                <p class="dev-code">Modo de prueba (sin correo configurado). Tu código es <strong>{devCode}</strong></p>
              {:else}
                <p class="mfa-help">Revisa tu correo (y la carpeta de spam). El código vence en 10 minutos.</p>
              {/if}
              <label for="login-code">Código de 6 dígitos</label>
              <input id="login-code" bind:value={loginCodigo} inputmode="numeric" autocomplete="one-time-code" pattern={'[0-9]{6}'} maxlength="6" required />
              {#if loginModo === 'olvido'}
                <label for="login-new-password">Contraseña nueva (mínimo 8 caracteres)</label>
                <input id="login-new-password" type="password" bind:value={nuevaPass} autocomplete="new-password" minlength="8" maxlength="72" required />
              {/if}
              <button class="btn-solid" type="submit" disabled={enviando} style="width:100%;margin-top:8px;padding:11px">
                {loginModo === 'olvido' ? 'Guardar contraseña nueva' : 'Entrar'}
              </button>
              <button type="button" class="link-btn" onclick={() => onPedirCodigo()} disabled={enviando}>Mandar otro código</button>
              <button type="button" class="link-btn" onclick={() => { codigoEnviado = false; devCode = ''; loginCodigo = ''; }}>Usar otro correo</button>
            </form>
          {/if}
          <div class="login-alt">
            {#if loginModo === 'olvido'}
              <button type="button" class="link-btn" onclick={() => cambiarModo('codigo')}>Entrar con un código</button>
            {/if}
            <button type="button" class="link-btn" onclick={() => cambiarModo('password')}>Entrar con mi contraseña</button>
            <button type="button" class="link-btn" onclick={() => cambiarModo(terminalGuardada() ? 'pin' : 'activacion')}>
              {terminalGuardada() ? 'Entrar con mi PIN' : 'Tengo mi clave de activación'}
            </button>
          </div>
        {/if}
      {:else}
        <form onsubmit={onMFASubmit}>
          {#if mfaStep === 'setup' && mfaSetup}
            <p class="mfa-help">
              Tu rol requiere verificación en dos pasos. Agrega esta clave en tu app de
              autenticación (Google Authenticator, Microsoft Authenticator, 1Password…) y escribe
              el código de 6 dígitos que muestre.
            </p>
            <code class="mfa-secret">{mfaSetup.secret}</code>
            <a class="mfa-link" href={mfaSetup.otpauth_url}>Abrir en la app de autenticación</a>
          {:else}
            <p class="mfa-help">Escribe el código de 6 dígitos de tu app de autenticación.</p>
          {/if}
          <label for="login-mfa">Código</label>
          <input
            id="login-mfa"
            bind:value={mfaCode}
            inputmode="numeric"
            autocomplete="one-time-code"
            pattern={'[0-9]{6}'}
            maxlength="6"
            required
          />
          <button class="btn-solid" type="submit" style="width:100%;margin-top:8px;padding:11px">
            {mfaStep === 'setup' ? 'Activar y entrar' : 'Verificar'}
          </button>
          <button type="button" class="btn-outline" style="width:100%;margin-top:6px" onclick={cancelMFA}>Volver</button>
        </form>
      {/if}
      <div style="display:flex;gap:8px;margin-top:10px;">
        <a class="btn-outline plan-link" style="flex:1" href="{WEB_URL}/?plan">Arma tu plan</a>
        <a class="btn-outline plan-link" style="flex:1" href={WEB_INICIO}>Ver Plantillas 🎨</a>
      </div>
    </div>
  </div>
{:else}
  <div class="shell" class:pos-mode={tab === 'pos'}>
    <aside>
      <div>
        <div class="brand-side">
          <div class="logo"><Sparkles size={16} color="#fff" /></div>
          <div>
            <h1>{negocio || 'Tu negocio'}</h1>
            <p>{shift ? 'Caja abierta' : 'Caja cerrada'}</p>
          </div>
        </div>
        <p class="nav-label">Mostrador</p>
        <nav>
          {#each navOps as n}
            <button class="nav-item" class:active={tab === n.id} onclick={() => (tab = n.id)}>
              {#if n.id === 'pos'}<ShoppingCart size={17} />
              {:else if n.id === 'inicio'}<Home size={17} />
              {:else}<Calendar size={17} />{/if}
              {n.label}
            </button>
          {/each}
        </nav>
        {#if showMgmt}
          <p class="nav-label">Gestión</p>
          <nav>
            {#each navMgmt as n}
              <button class="nav-item" class:active={tab === n.id} onclick={() => (tab = n.id)}>
                {#if n.id === 'inicio'}<Home size={17} />
                {:else if n.id === 'clientes'}<Users size={17} />
                {:else if n.id === 'inventario'}<Package size={17} />
                {:else if n.id === 'config'}<Settings size={17} />
                {:else if n.id === 'funciones'}<PackagePlus size={17} />
                {:else if n.id === 'sitio'}<Globe size={17} />
                {:else}<BarChart2 size={17} />{/if}
                {n.label}
              </button>
            {/each}
          </nav>
        {/if}
      </div>
      <div class="side-foot">
        {#if PLANTILLA}
          <a class="nav-item" href="/?demo" style="color:var(--text-main);font-weight:600;margin-bottom:4px">Ver la demostración</a>
        {/if}
        <a class="nav-item" href="{WEB_URL}/?plan" target="_blank" rel="noopener" style="color:var(--text-main);font-weight:600;margin-bottom:4px">
          <Sliders size={15} /> Arma tu plan / Contratar 📋
        </a>
        <a class="nav-item" href={WEB_INICIO} target="_blank" rel="noopener" style="color:var(--text-main);font-weight:600;margin-bottom:4px">
          <Sparkles size={15} /> Plantillas y Portales 🎨
        </a>
        <button class="nav-item" onclick={() => (showStorefront = true)} style="color:var(--text-main);font-weight:600;margin-bottom:6px">
          <Store size={15} /> Ver Tienda Online 🛍️
        </button>

        <div class="store">
          <div class="store-ico"><Store size={14} /></div>
          <div>
            <div class="store-name">{user.full_name.split(' ')[0]}</div>
            <div class="store-sub">{user.role}</div>
          </div>
        </div>
        <button class="nav-item" class:active={tab === 'ayuda'} onclick={() => (tab = 'ayuda')}><LifeBuoy size={15} /> Ayuda y manual</button>
        <button class="nav-item" onclick={onLogout}><LogOut size={15} /> Cerrar sesión</button>
      </div>

    </aside>
    <main>
      {#if sinRed}
        <div class="sin-red" role="status">
          <strong>Sin conexión</strong>
          <span>Trabajas con los datos guardados el {fechaFoto(sinRed).replace(/\.$/, '')}. Las ventas se guardan en este equipo y se envían solas al volver el internet{pendingOutbox ? ` (${pendingOutbox} pendientes)` : ''}.</span>
        </div>
      {/if}
      {#if tab !== 'pos'}
        <header>
          <div>
            <h2>{tab === 'inicio' ? 'Operación de hoy' : tab === 'citas' ? 'Agenda' : tab === 'clientes' ? 'Clientes' : tab === 'inventario' ? 'Inventario' : tab === 'config' ? 'Ajustes' : tab === 'sitio' ? 'Sitio web' : tab === 'ayuda' ? 'Ayuda' : tab === 'funciones' ? 'Más funciones' : 'Reportes'}</h2>
            <p>{user.full_name} · {shift ? 'turno abierto' : 'sin turno'}</p>
          </div>
          <div class="hdr-actions">
            {#if shift}
              <button class="btn-outline" onclick={() => { closingAmount = String(overview?.shift.expected_amount ?? shift?.opening_amount ?? 0); closeModal = true; }}>Cerrar turno</button>
            {:else}
              <button class="btn-solid" onclick={askOpenShift}>Abrir turno</button>
            {/if}
          </div>
        </header>
      {/if}
      <div class="body">
        {#if !dataReady}
          <SectionSkeleton kind={tab} />
        {:else if tab === 'inicio'}
          <Inicio {overview} {appointments} {shift} conAgenda={hasMod('agenda')} onGoto={(t) => (tab = t)} onOpenShift={askOpenShift} />
        {:else if tab === 'pos'}
          <Pos
            {catalog}
            {cart}
            {shift}
            {customers}
            accounts={tenant?.payment_accounts ?? []}
            pendingOutboxCount={pendingOutbox}
            onAdd={addToCart}
            onQty={updateQty}
            onDiscount={setDiscount}
            onRemove={removeFromCart}
            onPay={processSale}
            onOpenShift={askOpenShift}
            onDrawer={openDrawer}
            onCloseShift={() => { closingAmount = String(overview?.shift.expected_amount ?? shift?.opening_amount ?? 0); closeModal = true; }}
            onSyncOutbox={syncOutboxQueue}
          />
        {:else if tab === 'citas'}
          <Citas {appointments} {catalog} {customers} {staff} onCreate={createAppt} onStatus={updateAppt} onSync={loadAll} />
        {:else if tab === 'clientes'}
          <Clientes {customers} onCreate={createCustomer} onUpdate={updateCustomer} onHistory={customerHistory} />
        {:else if tab === 'inventario'}
          <Inventario
            {inventory}
            {suppliers}
            {purchaseOrders}
            onSupplier={createSupplier}
            onItem={createItem}
            onAdjust={adjustStock}
            onSync={loadAll}
            onCreatePO={createPurchaseOrder}
            onPOStatus={updatePOStatus}
          />
        {:else if tab === 'reportes'}
          <Reportes {overview} {salesHistory} canVoid={user.role === 'owner' || user.role === 'admin'} onVoid={voidSale} onPrintTicket={printTicketById} />
        {:else if tab === 'config'}
          <Config {devices} lastCode={lastPairing} {staff} {tenant} onPair={createPairing} onRevokeDevice={revokeDevice} onSaveTenant={saveTenant} onCreateUser={createUser} onPatchUser={patchUser} onSetPin={setUserPin} onEnrollThis={enrollThis} onEnrollQuick={enrollThisQuick} miCorreo={email} onPasswordChanged={onLogout} />
        {:else if tab === 'sitio'}
          {#await loadSitio() then { default: SitioWeb }}<SitioWeb webUrl={WEB_URL} />{/await}
        {:else if tab === 'tienda'}
          {#await loadTienda() then { default: TiendaCliente }}
            <TiendaCliente
              {catalog}
              tenantName={tenant?.brand_name || tenant?.name || 'OmniServ Store'}
              onClosePortal={() => (tab = 'inicio')}
            />
          {/await}
        {:else if tab === 'funciones'}
          <MasFunciones {notify} plantilla={PLANTILLA} onChanged={membershipChanged} />
        {:else if tab === 'ayuda'}
          <Ayuda role={user.role} terminal={NativePOS.isNative()} />
        {/if}

      </div>
    </main>
  </div>
{/if}

{#if toast}
  <div class="toast">
    {toast.msg}
  </div>
{/if}

{#if shiftModal}
  <div class="modal-bg" role="presentation">
    <form class="modal" onsubmit={(e) => { e.preventDefault(); openShift(); }}>
      <h3>Abrir turno de caja</h3>
      <p>Fondo inicial en efectivo. Queda en el audit log.</p>
      <label for="open-amt">Fondo</label>
      <input id="open-amt" inputmode="decimal" bind:value={openingAmount} />
      <div class="modal-acts">
        <button type="button" class="btn-outline" onclick={() => (shiftModal = false)}>Cancelar</button>
        <button type="submit" class="btn-solid">Abrir turno</button>
      </div>
    </form>
  </div>
{/if}

{#if closeModal}
  <div class="modal-bg" role="presentation">
    <form class="modal" onsubmit={(e) => { e.preventDefault(); closeShift(); }}>
      <h3>Cerrar turno</h3>
      <p>Cuenta el efectivo real. El sistema compara contra el esperado.</p>
      <label for="close-amt">Efectivo en caja</label>
      <input id="close-amt" inputmode="decimal" bind:value={closingAmount} />
      <div class="modal-acts">
        <button type="button" class="btn-outline" onclick={() => (closeModal = false)}>Cancelar</button>
        <button type="submit" class="btn-solid">Cerrar turno</button>
      </div>
    </form>
  </div>
{/if}

{#if activeTicket}
  <div class="modal-bg" role="presentation">
    <div class="modal ticket-dialog">
      <div class="ticket-dialog-head">
        <div>
          <h3>Comprobante #{activeTicket.ticket_number}</h3>
          <p class="ticket-sub">{activeTicket.business_name} · {activeTicket.pay_method.toUpperCase()}</p>
        </div>
        <button class="btn-outline" onclick={() => (activeTicket = null)}>✕</button>
      </div>
      <div class="ticket-preview">
        <pre>{activeTicket.plain_text}</pre>
      </div>
      <div class="modal-acts">
        <button type="button" class="btn-outline" onclick={() => {
          if (activeTicket?.plain_text) {
            navigator.clipboard.writeText(activeTicket.plain_text);
            notify('Ticket copiado al portapapeles');
          }
        }}>Copiar texto</button>
        <button type="button" class="btn-solid" onclick={() => window.print()}>Imprimir</button>
      </div>
    </div>
  </div>
{/if}

<style>
  .login-wrap { min-height: 100vh; display: flex; align-items: center; justify-content: center; padding: 20px; }
  .login-card { width: 100%; max-width: 400px; padding: 32px; border: 1px solid var(--divider-subtle); border-radius: 4px; }
  .login-card form { display: flex; flex-direction: column; gap: 8px; }
  .mfa-help { font-size: 13px; color: var(--text-secondary); line-height: 1.45; margin: 0; }
  .mfa-secret { display: block; padding: 10px; border: 1px solid var(--divider-subtle); border-radius: 4px; font-size: 14px; letter-spacing: 1px; word-break: break-all; text-align: center; user-select: all; }
  .mfa-link { font-size: 12px; text-align: center; }
  .login-alt { display: flex; flex-direction: column; align-items: center; gap: 2px; margin-top: 10px; }
  .link-btn { background: none; border: 0; padding: 6px; font: inherit; font-size: 13px; font-weight: 600; color: var(--text-secondary); text-decoration: underline; cursor: pointer; }
  .link-btn:hover { color: var(--text-primary, inherit); }
  .personas { display: flex; flex-direction: column; gap: 6px; margin-top: 8px; }
  .persona { display: flex; flex-direction: column; align-items: flex-start; gap: 2px; padding: 10px 12px; border: 1px solid var(--divider-subtle); border-radius: 4px; background: none; font: inherit; text-align: left; cursor: pointer; color: inherit; }
  .persona:hover:not(:disabled) { border-color: currentColor; }
  .persona:disabled { opacity: 0.5; cursor: not-allowed; }
  .persona span { font-size: 12px; color: var(--text-secondary); }
  .small-help { font-size: 12px; margin-top: 8px; }
  .dev-code { font-size: 13px; margin: 4px 0 0; padding: 8px 10px; border: 1px dashed var(--divider-subtle); border-radius: 4px; }
  .dev-code strong { font-size: 16px; letter-spacing: 0.15em; }
  .login-card label { font-size: 12px; font-weight: 600; color: var(--text-secondary); margin-top: 8px; }
  .volver { margin: 0 0 12px; }
  .plan-link { width: 100%; margin-top: 14px; padding: 10px; display: inline-flex; align-items: center; justify-content: center; text-decoration: none; }
  .brand, .brand-side { display: flex; align-items: center; gap: 10px; }
  .brand { margin-bottom: 22px; }
  .brand h1, .brand-side h1 { font-size: 18px; font-weight: 800; }
  .brand p, .brand-side p { font-size: 11px; color: var(--text-muted); }
  .logo { width: 32px; height: 32px; background: #0f172a; border-radius: 2px; display: flex; align-items: center; justify-content: center; }
  .shell { display: flex; height: 100vh; overflow: hidden; }
  aside { width: 230px; border-right: 1px solid var(--divider-subtle); display: flex; flex-direction: column; justify-content: space-between; padding: 20px 14px; overflow-y: auto; /* laptops de 768 px: "Cerrar sesión" debe alcanzarse */ }
  .brand-side { padding: 0 6px 18px; border-bottom: 1px solid var(--divider-line); }
  nav { margin-top: 14px; display: flex; flex-direction: column; gap: 3px; }
  .nav-label {
    margin: 16px 6px 6px;
    font-size: 10px;
    font-weight: 800;
    letter-spacing: 0.14em;
    text-transform: uppercase;
    color: var(--text-muted);
  }
  .pos-mode aside { background: #f4f1ea; }
  .side-foot { display: flex; flex-direction: column; gap: 8px; padding-top: 14px; border-top: 1px solid var(--divider-line); }
  .modal-bg {
    position: fixed; inset: 0; background: rgba(15,23,42,0.45);
    display: flex; align-items: center; justify-content: center; z-index: 40;
  }
  .modal {
    width: min(400px, 92vw); background: #fff; padding: 24px;
    border: 2px solid #0f172a; display: flex; flex-direction: column; gap: 8px;
  }
  .ticket-dialog { width: min(440px, 94vw); max-height: 90vh; }
  .ticket-dialog-head { display: flex; justify-content: space-between; align-items: flex-start; }
  .ticket-sub { font-size: 11px; color: var(--text-muted); text-transform: uppercase; letter-spacing: 0.08em; }
  .ticket-preview {
    background: #fffdf7;
    border: 2px dashed #0f172a;
    padding: 16px;
    margin: 10px 0;
    overflow-y: auto;
    max-height: 55vh;
  }
  .ticket-preview pre {
    margin: 0;
    font-family: var(--font-mono);
    font-size: 12px;
    line-height: 1.4;
    white-space: pre-wrap;
    color: #0f172a;
  }
  .modal h3 { font-size: 18px; font-weight: 800; }
  .modal p { font-size: 13px; color: var(--text-secondary); margin-bottom: 8px; }
  .modal-acts { display: flex; justify-content: flex-end; gap: 8px; margin-top: 12px; }
  .store { display: flex; align-items: center; gap: 8px; padding: 8px 10px; border: 1px solid var(--divider-subtle); border-radius: 2px; }
  .store-ico { width: 26px; height: 26px; background: #475569; color: #fff; border-radius: 2px; display: flex; align-items: center; justify-content: center; }
  .store-name { font-size: 12px; font-weight: 700; }
  .store-sub { font-size: 10px; color: var(--text-muted); text-transform: capitalize; }
  main { flex: 1; display: flex; flex-direction: column; overflow: hidden; }
  header { height: 64px; border-bottom: 1px solid var(--divider-subtle); display: flex; align-items: center; justify-content: space-between; padding: 0 36px; }
  header h2 { font-size: 18px; font-weight: 800; }
  header p { font-size: 12px; color: var(--text-secondary); }
  .hdr-actions { display: flex; align-items: center; gap: 12px; }
  .body { flex: 1; overflow: hidden; }
  .toast { position: fixed; bottom: 24px; right: 24px; background: #0f172a; color: #fff; padding: 11px 16px; font-size: 13px; font-weight: 600; border-radius: 2px; z-index: 20; }
  /* Celular (PWA en /negocio/): el menú lateral pasa a una barra superior que se desliza
     de lado y el contenido usa todo el ancho. */
  @media (max-width: 760px) {
    .shell { flex-direction: column; height: 100dvh; }
    aside { width: 100%; flex: none; justify-content: flex-start; gap: 6px; padding: calc(8px + env(safe-area-inset-top)) 10px 8px; border-right: none; border-bottom: 1px solid var(--divider-subtle); overflow-y: visible; }
    aside > div:first-child { display: flex; align-items: center; gap: 8px; overflow-x: auto; scrollbar-width: none; }
    .brand-side { flex: none; padding: 0 8px 0 0; border-bottom: none; }
    .brand-side h1 { font-size: 15px; }
    .nav-label, .store { display: none; }
    nav, .side-foot { flex-direction: row; flex: none; margin-top: 0; gap: 4px; }
    .side-foot { overflow-x: auto; padding-top: 6px; scrollbar-width: none; }
    aside :global(.nav-item) { white-space: nowrap; width: auto; margin-bottom: 0 !important; }
    header { height: auto; min-height: 52px; padding: 8px 14px; gap: 8px; }
    .toast { left: 12px; right: 12px; bottom: calc(12px + env(safe-area-inset-bottom)); }
  }
  .sin-red { display: flex; gap: 10px; align-items: baseline; flex-wrap: wrap; margin: 0 0 14px; padding: 10px 14px; border-radius: var(--radius-sm); background: #fff4e5; color: #8a4b00; font-size: 13px; border: 1px solid #f3d2a2; }
  .sin-red strong { font-weight: 800; }
</style>
