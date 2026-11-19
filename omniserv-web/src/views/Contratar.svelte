<script lang="ts">
  import { onMount, tick } from 'svelte';
  import {
    Sparkles,
    Users,
    Store,
    Plus,
    Minus,
    Eye,
    Check,
    X,
    ShieldCheck,
    ArrowRight,
    Briefcase,
    UserCheck,
    ChevronLeft,
    ChevronRight,
    Wrench,
    Settings,
    ShoppingBag,
    HeartPulse,
    Tag,
    SlidersHorizontal,
    Trash2,
    Key,
    Smartphone,
    Download,
    Copy,
  } from 'lucide-svelte';
  import { money } from '../lib/format';
  import {
    CUSTOM_PLAN_ID,
    SCALE_TIERS,
    scaleTierById,
    USER_EXTRA_MONTHLY_CENTS,
    BRANCH_EXTRA_MONTHLY_CENTS,
    offerings,
    verticals,
    offeringById,
    verticalById,
    requirementNames,
    toggleService,
    selectionForVertical,
    buildQuote,
    templatesForPayment,
    type Billing,
    type Offering,
    type OfferingStatus,
    type Template,
  } from '../lib/offerings';

  // theme y switching vienen de la galería: el menú y el plan cambian de tema juntos.
  let { onBack, theme = 'light', switching = false }: { onBack: () => void; theme?: 'light' | 'dark'; switching?: boolean } = $props();

  type Step = 'build' | 'pay' | 'done';

  let moduleCategory = $state<'all' | 'negocio' | 'consumidor'>('all');
  let activeDetailModal = $state<Offering | null>(null);
  let showClearConfirm = $state<boolean>(false);
  let scaleTierId = $state<string | null>('alacarta');
  let customUsers = $state<number>(1);
  let customBranches = $state<number>(1);
  let verticalId = $state<string | null>(null);
  let selected = $state<string[]>([]);
  let billing = $state<Billing>('monthly');
  let step = $state<Step>('build');
  let planName = $state('');
  let businessName = $state('');
  let sells = $state('');
  let storefrontNote = $state('');
  let formError = $state('');
  let ownerEmail = $state('');
  let ownerName = $state('');
  let accessPassword = $state('');
  let payError = $state('');
  let paying = $state(false);
  let confirming = $state(false);
  let reference = $state('');

  function clearCart() {
    selected = [];
    scaleTierId = 'alacarta';
    customUsers = 1;
    customBranches = 1;
    verticalId = null;
    planName = '';
    businessName = '';
    sells = '';
    storefrontNote = '';
    formError = '';
    showClearConfirm = false;
  }

  let scaleTrackRef = $state<HTMLElement | null>(null);
  let girosTrackRef = $state<HTMLElement | null>(null);
  let scaleScrollLeft = $state<number>(0);
  let scaleCanScrollRight = $state<boolean>(true);
  let girosScrollLeft = $state<number>(0);
  let girosCanScrollRight = $state<boolean>(true);

  function scrollTrack(el: HTMLElement | null, offset: number) {
    if (!el) return;
    el.scrollBy({ left: offset, behavior: 'smooth' });
  }

  function handleScaleScroll(e: Event) {
    const target = e.currentTarget as HTMLElement;
    scaleScrollLeft = target.scrollLeft;
    scaleCanScrollRight = target.scrollLeft + target.clientWidth < target.scrollWidth - 10;
  }

  function handleGirosScroll(e: Event) {
    const target = e.currentTarget as HTMLElement;
    girosScrollLeft = target.scrollLeft;
    girosCanScrollRight = target.scrollLeft + target.clientWidth < target.scrollWidth - 10;
  }

  $effect(() => {
    if (scaleTrackRef) {
      scaleCanScrollRight = scaleTrackRef.scrollWidth > scaleTrackRef.clientWidth + 5;
    }
    if (girosTrackRef) {
      girosCanScrollRight = girosTrackRef.scrollWidth > girosTrackRef.clientWidth + 5;
    }
  });

  const quote = $derived(buildQuote(selected, verticalId, billing, scaleTierId || 'alacarta', customUsers, customBranches));

  const hasChosenPlan = $derived(
    Boolean((scaleTierId && scaleTierId !== 'alacarta') || verticalId || selected.length > 0)
  );

  const canProceedToPay = $derived(
    quote.dueCents > 0
  );

  const vertical = $derived(verticalId && verticalId !== CUSTOM_PLAN_ID ? verticalById(verticalId) : undefined);
  const custom = $derived(verticalId === CUSTOM_PLAN_ID);
  const currentTier = $derived(scaleTierId ? scaleTierById(scaleTierId) : null);
  const negocio = offerings.filter((item) => item.side === 'negocio');
  const consumidor = offerings.filter((item) => item.side === 'consumidor');
  const filteredOfferings = $derived(
    moduleCategory === 'all' ? offerings : offerings.filter((item) => item.side === moduleCategory)
  );
  const pesos = (cents: number) => cents / 100;
  const customBlurb = $derived(
    [[businessName.trim(), sells.trim()].filter(Boolean).join(' · '), storefrontNote.trim()]
      .filter(Boolean)
      .join('. '),
  );
  const planTitle = $derived(
    custom ? (planName.trim() || 'Plan personalizado') : (vertical?.name ?? (currentTier ? currentTier.name : 'Sin plan seleccionado')),
  );
  const unlocked = $derived(
    templatesForPayment(selected, custom ? { name: planName, summary: customBlurb } : null),
  );
  const negocioTemplates = $derived(unlocked.filter((item) => item.side === 'negocio'));
  const consumidorTemplates = $derived(unlocked.filter((item) => item.side === 'consumidor'));
  const claimKey = 'omniserv.billing.claim';

  type CheckoutResponse = {
    order_id: string;
    amount_cents: number;
    init_point?: string;
    claim_token: string;
    dev_mode: boolean;
  };
  type RevealResponse = {
    status: string;
    business_name: string;
    email: string;
    credentials?: { password: string; activation_code: string };
  };

  function saveClaim(orderId: string, token: string) {
    sessionStorage.setItem(claimKey, JSON.stringify({ orderId, token }));
  }

  function readClaim(orderId: string): string {
    try {
      const raw = sessionStorage.getItem(claimKey);
      if (!raw) return '';
      const parsed = JSON.parse(raw) as { orderId: string; token: string };
      return parsed.orderId === orderId ? parsed.token : '';
    } catch {
      return '';
    }
  }

  async function billingRequest<T>(path: string, method: string, body?: unknown): Promise<T> {
    const res = await fetch('/api/v1' + path, {
      method,
      headers: { 'Content-Type': 'application/json' },
      body: body === undefined ? undefined : JSON.stringify(body),
    });
    if (!res.ok) {
      let message = 'No se pudo completar el pago.';
      try {
        const data = (await res.json()) as { message?: string };
        if (data.message) message = data.message;
      } catch {
        /* el cuerpo no era JSON */
      }
      throw new Error(message);
    }
    if (res.status === 204) return undefined as T;
    return (await res.json()) as T;
  }

  async function showAccess(orderId: string, token: string) {
    const rev = await billingRequest<RevealResponse>(`/billing/orders/${orderId}?claim=${encodeURIComponent(token)}`, 'GET');
    reference = orderId;
    if (rev.email) ownerEmail = rev.email;
    if (rev.business_name) businessName = rev.business_name;
    if (rev.credentials) {
      accessPassword = rev.credentials.password;
      appActivationKey = rev.credentials.activation_code;
    }
    step = 'done';
  }

  async function resume(orderId: string) {
    const token = readClaim(orderId);
    const params = new URLSearchParams(location.search);
    if (params.get('pago') === 'fallo') {
      step = 'pay';
      payError = 'Mercado Pago no completó el cobro. Puedes intentarlo de nuevo.';
      return;
    }
    if (!token) {
      step = 'pay';
      payError = 'Si ya pagaste, vuelve a abrir esta página en el mismo navegador donde armaste el plan.';
      return;
    }
    step = 'pay';
    confirming = true;
    payError = '';
    const paymentId = params.get('payment_id') || params.get('collection_id');
    if (paymentId) {
      try {
        await billingRequest('/billing/confirm', 'POST', { order_id: orderId, claim_token: token, payment_id: paymentId });
      } catch (err) {
        payError = err instanceof Error ? err.message : 'No se pudo confirmar el pago.';
      }
    }
    for (let attempt = 0; attempt < 15; attempt += 1) {
      try {
        const rev = await billingRequest<RevealResponse>(`/billing/orders/${orderId}?claim=${encodeURIComponent(token)}`, 'GET');
        if (rev.status === 'provisioned') {
          confirming = false;
          if (rev.email) ownerEmail = rev.email;
          if (rev.business_name) businessName = rev.business_name;
          if (rev.credentials) {
            accessPassword = rev.credentials.password;
            appActivationKey = rev.credentials.activation_code;
          }
          reference = orderId;
          step = 'done';
          return;
        }
        if (rev.status === 'rejected') {
          confirming = false;
          payError = 'El pago no se confirmó. Puedes intentarlo de nuevo.';
          return;
        }
      } catch (err) {
        confirming = false;
        payError = err instanceof Error ? err.message : 'No se pudo consultar el pago.';
        return;
      }
      await new Promise((resolve) => setTimeout(resolve, 2000));
    }
    confirming = false;
    payError = 'El pago sigue en proceso. Recarga esta página en un momento.';
  }

  onMount(() => {
    const orderId = new URLSearchParams(location.search).get('contratacion');
    if (orderId) void resume(orderId);
  });

  function pickScaleTier(tierId: string) {
    if (scaleTierId === tierId) {
      scaleTierId = null;
    } else {
      scaleTierId = tierId;
      const tier = scaleTierById(tierId);
      customUsers = tier.users;
      customBranches = tier.branches;
    }
    formError = '';
  }

  function pickVertical(id: string) {
    verticalId = id;
    selected = selectionForVertical(id);
    step = 'build';
    formError = '';
  }

  function pickCustom() {
    verticalId = CUSTOM_PLAN_ID;
    step = 'build';
    formError = '';
  }

  function toggle(id: string) {
    selected = toggleService(selected, id);
    if (!verticalId) verticalId = CUSTOM_PLAN_ID;
    if (step !== 'build') step = 'build';
    formError = '';
  }

  let quoteEl = $state<HTMLElement | null>(null);
  let quoteInView = $state(false);
  let savedScroll = 0;

  $effect(() => {
    const el = quoteEl;
    if (!el) return;
    const observer = new IntersectionObserver(
      ([entry]) => {
        const top = entry.boundingClientRect.top;
        quoteInView = top < window.innerHeight - 96 && entry.boundingClientRect.bottom > 64;
      },
      { threshold: [0, 0.05, 0.2, 0.5, 1] },
    );
    observer.observe(el);
    return () => observer.disconnect();
  });

  function goToPay() {
    if (!canProceedToPay || quote.dueCents === 0) {
      formError = 'Es obligatorio armar tu plan seleccionando al menos un servicio, giro o escala con costo para continuar.';
      return false;
    }
    if (custom && planName.trim().length < 2) {
      planName = businessName.trim() ? `Plan ${businessName.trim()}` : 'Plan Personalizado';
    }
    formError = '';
    payError = '';
    step = 'pay';
    return true;
  }

  function goToPayFromCart() {
    savedScroll = window.scrollY;
    if (!goToPay()) return;
    window.scrollTo({ top: 0, behavior: 'smooth' });
  }

  let appActivationKey = $state('');
  let copiedKey = $state(false);

  async function onPay(e: Event) {
    e.preventDefault();
    if (paying || confirming) return;
    payError = '';
    paying = true;
    try {
      const res = await billingRequest<CheckoutResponse>('/billing/checkout', 'POST', {
        email: ownerEmail.trim(),
        owner_name: ownerName.trim(),
        business_name: businessName.trim(),
        billing,
        scale_tier: scaleTierId || 'alacarta',
        users: customUsers,
        branches: customBranches,
        service_ids: selected,
        vertical_id: verticalId && verticalId !== CUSTOM_PLAN_ID ? verticalId : '',
      });
      saveClaim(res.order_id, res.claim_token);
      reference = res.order_id;
      if (res.init_point) {
        location.href = res.init_point;
        return;
      }
      if (res.dev_mode) {
        await billingRequest('/billing/dev/approve', 'POST', { order_id: res.order_id, claim_token: res.claim_token });
        await showAccess(res.order_id, res.claim_token);
        return;
      }
      payError = 'El cobro no devolvió una página de pago.';
    } catch (err) {
      payError = err instanceof Error ? err.message : 'No se pudo iniciar el pago.';
    } finally {
      paying = false;
    }
  }

  function copyKeyToClipboard() {
    if (!appActivationKey) return;
    navigator.clipboard?.writeText(appActivationKey);
    copiedKey = true;
    setTimeout(() => { copiedKey = false; }, 3000);
  }

  async function editAgain() {
    const y = savedScroll;
    step = 'build';
    payError = '';
    reference = '';
    await tick();
    window.scrollTo({ top: y, behavior: 'auto' });
  }

  function anotherPlan() {
    verticalId = null;
    selected = [];
    billing = 'monthly';
    step = 'build';
    planName = '';
    businessName = '';
    sells = '';
    storefrontNote = '';
    formError = '';
    ownerEmail = '';
    ownerName = '';
    accessPassword = '';
    payError = '';
    reference = '';
    appActivationKey = '';
    copiedKey = false;
  }

  function statusLabel(status: OfferingStatus): string {
    if (status === 'listo') return 'En el sistema';
    if (status === 'parcial') return 'Parcial';
    return 'Por agregar';
  }

  function statusClass(status: OfferingStatus): string {
    if (status === 'listo') return 'success';
    if (status === 'parcial') return 'warning';
    return 'neutral';
  }
</script>

<div class="plan-page" class:switching data-theme={theme}>
<div class="plan">
  <header class="plan-head">
    <div class="brand">
      <div>
        <h1>Arma tu plan</h1>
        <p>Cada servicio que marques se suma al total.</p>
      </div>
    </div>
    <button type="button" class="btn-outline" onclick={onBack}>Volver a plantillas</button>
  </header>

  {#if step === 'done'}
    <section class="done">
      <p class="status-pill success">{accessPassword ? 'Negocio activo' : 'Pago registrado'}</p>
      <h2>{planTitle}</h2>
      {#if custom && (businessName.trim() || sells.trim())}
        <p class="muted">{[businessName.trim(), sells.trim()].filter(Boolean).join(' · ')}</p>
      {/if}
      <p class="ref">Pedido <span class="money">{reference}</span></p>
      {#if accessPassword}
        <p class="note">Entra al punto de venta con este correo y esta contraseña temporal. Si tu rol lo pide, la primera vez activarás la verificación en dos pasos. Esta contraseña no se vuelve a mostrar.</p>
        <p class="ref">Correo <strong>{ownerEmail}</strong></p>
        <p class="ref">Contraseña temporal <strong class="money">{accessPassword}</strong></p>
      {:else}
        <p class="note">El negocio ya quedó activo. Los accesos se mostraron una sola vez en este navegador; si no los anotaste, usa el correo de bienvenida.</p>
      {/if}

      <!-- TARJETA DE CLAVE DE ACTIVACIÓN PARA APP MÓVIL -->
      <div class="app-activation-box">
        <div class="activation-header">
          <div class="activation-badge-ico">
            <Smartphone size={22} />
            <Key size={14} class="key-sub-ico" />
          </div>
          <div class="activation-titles">
            <h3>Clave de Plantilla & Desbloqueo Móvil</h3>
            <p>Ingresa esta clave en tu teléfono o tablet para descargar automáticamente la configuración de este plan.</p>
          </div>
        </div>

        <div class="key-display-row">
          <div class="key-code-pill">
            <span class="key-label">CÓDIGO DE ACTIVACIÓN:</span>
            {#if appActivationKey}
              <strong class="key-string">{appActivationKey}</strong>
            {:else}
              <span class="key-pending">El código ya se mostró, o todavía no está listo. Revisa el correo de bienvenida.</span>
            {/if}
          </div>
          {#if appActivationKey}
            <button type="button" class="btn-copy-key" onclick={copyKeyToClipboard}>
              {#if copiedKey}
                <Check size={16} />
                <span>¡Copiada!</span>
              {:else}
                <Copy size={16} />
                <span>Copiar clave</span>
              {/if}
            </button>
          {/if}
        </div>

        <div class="activation-features-list">
          <div class="feat-item">
            <Check size={14} color="#16a34a" />
            <span>Descarga inmediata de servicios de <strong>{selected.includes('inventario') ? 'Inventario Físico & Báscula' : 'Caja & Mostrador'}</strong></span>
          </div>
          <div class="feat-item">
            <Check size={14} color="#16a34a" />
            <span>Configuración de usuarios ({quote.users}) y sucursales ({quote.branches}) en la app</span>
          </div>
        </div>
      </div>

      <h2 class="block-title">Plantillas de este pago</h2>
      <p class="muted">Entran las plantillas cuyos servicios cubre este plan.</p>

      <h3>Para tu negocio</h3>
      {#if negocioTemplates.length === 0}
        <p class="empty-line">Este pago no cubre una plantilla de giro.</p>
      {:else}
        <div class="tpls">
          {#each negocioTemplates as item (item.id)}
            {@render templateCard(item)}
          {/each}
        </div>
      {/if}

      <h3>Para tus clientes</h3>
      {#if consumidorTemplates.length === 0}
        <p class="empty-line">Este pago no cubre una plantilla de consumidor.</p>
      {:else}
        <div class="tpls">
          {#each consumidorTemplates as item (item.id)}
            {@render templateCard(item)}
          {/each}
        </div>
      {/if}

      <div class="summary-acts">
        <button type="button" class="btn-outline" onclick={editAgain}>Volver a editar</button>
        <button type="button" class="btn-solid" onclick={anotherPlan}>Armar otro plan</button>
      </div>
    </section>
  {:else if step === 'pay'}
    <div class="pay-layout">
      <section class="summary">
        <h2>{planTitle}</h2>
        <p class="muted">{custom ? (customBlurb || 'Plan armado a mano, a precio de lista.') : (vertical?.blurb ?? 'Cuenta base, sin servicios extra.')}</p>
        <ul>
          <li>
            <span>Escala: {quote.scaleTierName} ({quote.users} {quote.users === 1 ? 'usuario' : 'usuarios'}, {quote.branches} {quote.branches === 1 ? 'sucursal' : 'sucursales'})</span>
            <span class="money">{money(pesos(quote.baseCents))}</span>
          </li>
          {#if quote.extraUsersCents > 0}
            <li>
              <span>Usuarios adicionales (+{Math.max(0, quote.users - (currentTier ? currentTier.users : 1))})</span>
              <span class="money">+{money(pesos(quote.extraUsersCents))}</span>
            </li>
          {/if}
          {#if quote.extraBranchesCents > 0}
            <li>
              <span>Sucursales adicionales (+{Math.max(0, quote.branches - (currentTier ? currentTier.branches : 1))})</span>
              <span class="money">+{money(pesos(quote.extraBranchesCents))}</span>
            </li>
          {/if}
          {#each quote.lines as line (line.id)}
            <li>
              <span>{line.name}</span>
              <span class="money">{money(pesos(line.listCents))}</span>
            </li>
          {/each}
        </ul>
        {#if quote.packageDiscountCents > 0}
          <div class="row discount">
            <span>Descuento del giro (10 %)</span>
            <span class="money">−{money(pesos(quote.packageDiscountCents))}</span>
          </div>
        {/if}
        {#if billing === 'annual'}
          <div class="row">
            <span>12 meses</span>
            <span class="money">{money(pesos(quote.annualSubtotalCents))}</span>
          </div>
          <div class="row discount">
            <span>Descuento anual (15 %)</span>
            <span class="money">−{money(pesos(quote.annualDiscountCents))}</span>
          </div>
          <div class="row">
            <span>IVA 16 %</span>
            <span class="money">{money(pesos(quote.annualTaxCents))}</span>
          </div>
        {:else}
          <div class="row">
            <span>Subtotal</span>
            <span class="money">{money(pesos(quote.monthlySubtotalCents))}</span>
          </div>
          <div class="row">
            <span>IVA 16 %</span>
            <span class="money">{money(pesos(quote.monthlyTaxCents))}</span>
          </div>
        {/if}
        <p class="due">
          <span>{billing === 'annual' ? 'Total del año' : 'Total al mes'}</span>
          <strong class="money">{money(pesos(quote.dueCents))}</strong>
        </p>
      </section>

      <form class="pay-card" onsubmit={onPay}>
        <h2>Datos para activar el negocio</h2>
        <p class="note">El servidor recalcula el total. Mercado Pago cobra exactamente esa cantidad. Aquí no se escribe la tarjeta. Sin llave de Mercado Pago, el entorno de desarrollo activa el negocio en este momento para que puedas probar el alta.</p>
        <div class="field-group">
          <label for="pay-email">Correo del dueño</label>
          <input id="pay-email" type="email" bind:value={ownerEmail} autocomplete="email" required maxlength="120" />
        </div>
        <div class="field-group">
          <label for="pay-owner">Nombre de quien administra</label>
          <input id="pay-owner" bind:value={ownerName} autocomplete="name" required minlength="2" maxlength="80" />
        </div>
        <div class="field-group">
          <label for="pay-business-name">Nombre del negocio</label>
          <input id="pay-business-name" bind:value={businessName} required minlength="2" maxlength="80" />
        </div>
        {#if payError}<p class="pay-error">{payError}</p>{/if}
        <button class="btn-solid continue" type="submit" disabled={paying || confirming}>
          {paying ? 'Conectando con Mercado Pago…' : confirming ? 'Confirmando el pago…' : 'Pagar con Mercado Pago'}
        </button>
        <button type="button" class="btn-outline continue" onclick={editAgain} disabled={paying}>Volver a editar</button>
      </form>
    </div>
  {:else}
    <div class="layout">
      <div class="picker">
        <section>
          <div class="section-step-header">
            <span class="step-badge">1</span>
            <div class="section-step-text">
              <h2>Capacidad y Escala del Negocio</h2>
              <p class="muted group-note">Elige un nivel o configura a tu medida (inicia desde $0.00 MXN si deseas armar a la carta).</p>
            </div>
          </div>

          <div class="carousel-wrapper">
            {#if scaleScrollLeft > 10}
              <button
                type="button"
                class="carousel-nav-btn prev"
                onclick={() => scrollTrack(scaleTrackRef, -260)}
                aria-label="Ver opciones anteriores"
              >
                <ChevronLeft size={18} />
              </button>
            {/if}

            <div
              class="carousel-track"
              bind:this={scaleTrackRef}
              onscroll={handleScaleScroll}
            >
              {#each SCALE_TIERS as tier (tier.id)}
                <button
                  type="button"
                  class="scale-btn"
                  class:on={scaleTierId === tier.id}
                  aria-pressed={scaleTierId === tier.id}
                  onclick={() => pickScaleTier(tier.id)}
                >
                  <div class="scale-head">
                    <strong>{tier.name}</strong>
                    <span class="scale-price money">{tier.monthlyCents === 0 ? '$0/mes' : `+${money(pesos(tier.monthlyCents))}/mes`}</span>
                  </div>
                  <span class="scale-summary">{tier.summary}</span>
                  <div class="scale-specs">
                    <span><Users size={13} style="vertical-align: middle; margin-right: 4px;" /> {tier.users} {tier.users === 1 ? 'Usuario' : 'Usuarios'}</span>
                    <span><Store size={13} style="vertical-align: middle; margin-right: 4px;" /> {tier.branches} {tier.branches === 1 ? 'Sucursal' : 'Sucursales'}</span>
                  </div>
                </button>
              {/each}
            </div>

            {#if scaleCanScrollRight}
              <button
                type="button"
                class="carousel-nav-btn next"
                onclick={() => scrollTrack(scaleTrackRef, 260)}
                aria-label="Ver más opciones"
              >
                <ChevronRight size={18} />
              </button>
            {/if}
          </div>

          <div class="capacity-box-wrapper">
            <div class="capacity-box-header">
              <div class="capacity-box-icon"><Users size={16} /></div>
              <div>
                <strong>Configura usuarios y sucursales</strong>
                <p class="muted-note">Agrega o ajusta la cantidad de usuarios y sucursales que necesitas para tu negocio.</p>
              </div>
            </div>
            <div class="capacity-adjusters">
              <div class="adjuster-box">
                <div class="adjuster-info">
                  <strong><Users size={15} style="vertical-align: middle; margin-right: 5px;" /> Usuarios Activos</strong>
                  <span>Incluidos en base: {currentTier ? currentTier.users : 1} | Extra: {money(pesos(USER_EXTRA_MONTHLY_CENTS))}/mes c/u</span>
                </div>
                <div class="counter-ctrl">
                  <button
                    type="button"
                    class="btn-icon-counter"
                    disabled={customUsers <= 1}
                    onclick={() => customUsers = Math.max(1, customUsers - 1)}
                    aria-label="Restar usuario"
                  >
                    <Minus size={14} />
                  </button>
                  <span class="counter-val">{customUsers}</span>
                  <button
                    type="button"
                    class="btn-icon-counter"
                    onclick={() => customUsers += 1}
                    aria-label="Sumar usuario"
                  >
                    <Plus size={14} />
                  </button>
                </div>
              </div>

              <div class="adjuster-box">
                <div class="adjuster-info">
                  <strong><Store size={15} style="vertical-align: middle; margin-right: 5px;" /> Sucursales / Locales</strong>
                  <span>Incluidos en base: {currentTier ? currentTier.branches : 1} | Extra: {money(pesos(BRANCH_EXTRA_MONTHLY_CENTS))}/mes c/u</span>
                </div>
                <div class="counter-ctrl">
                  <button
                    type="button"
                    class="btn-icon-counter"
                    disabled={customBranches <= 1}
                    onclick={() => customBranches = Math.max(1, customBranches - 1)}
                    aria-label="Restar sucursal"
                  >
                    <Minus size={14} />
                  </button>
                  <span class="counter-val">{customBranches}</span>
                  <button
                    type="button"
                    class="btn-icon-counter"
                    onclick={() => customBranches += 1}
                    aria-label="Sumar sucursal"
                  >
                    <Plus size={14} />
                  </button>
                </div>
              </div>
            </div>
          </div>
        </section>

        <section>
          <div class="section-step-header">
            <span class="step-badge">2</span>
            <div class="section-step-text">
              <h2>Giro o Paquete Especializado</h2>
              <p class="muted group-note">Elige el giro que mejor se adapte a tu negocio. Incluye los servicios base y herramientas específicas.</p>
            </div>
          </div>

          <div class="carousel-wrapper">
            {#if girosScrollLeft > 10}
              <button
                type="button"
                class="carousel-nav-btn prev"
                onclick={() => scrollTrack(girosTrackRef, -260)}
                aria-label="Ver giros anteriores"
              >
                <ChevronLeft size={18} />
              </button>
            {/if}

            <div
              class="carousel-track"
              bind:this={girosTrackRef}
              onscroll={handleGirosScroll}
            >
              <button
                type="button"
                class="giro"
                class:on={custom}
                aria-pressed={custom}
                onclick={pickCustom}
              >
                <div class="giro-icon">
                  <SlidersHorizontal size={18} />
                </div>
                <div class="giro-body">
                  <strong>Personalizado</strong>
                  <span>Tú le pones nombre y eliges cada servicio.</span>
                </div>
              </button>
              {#each verticals as item (item.id)}
                <button
                  type="button"
                  class="giro"
                  class:on={verticalId === item.id}
                  aria-pressed={verticalId === item.id}
                  onclick={() => pickVertical(item.id)}
                >
                  <div class="giro-icon">
                    {@render giroIcon(item.id)}
                  </div>
                  <div class="giro-body">
                    <strong>{item.name}</strong>
                    <span>{item.blurb}</span>
                  </div>
                </button>
              {/each}
            </div>

            {#if girosCanScrollRight}
              <button
                type="button"
                class="carousel-nav-btn next"
                onclick={() => scrollTrack(girosTrackRef, 260)}
                aria-label="Ver más giros"
              >
                <ChevronRight size={18} />
              </button>
            {/if}
          </div>

          {#if custom}
            <form class="custom" onsubmit={(e) => { e.preventDefault(); goToPay(); }}>
              <p class="included">Los servicios que dejes marcados van a precio de lista. El descuento de giro no aplica.</p>
              <label for="plan-name">Nombre del plan</label>
              <input id="plan-name" bind:value={planName} maxlength="60" placeholder="Bodega norte" />
              <label for="plan-business">Nombre del negocio</label>
              <input id="plan-business" bind:value={businessName} maxlength="80" />
              <label for="plan-sells">Qué vende</label>
              <input id="plan-sells" bind:value={sells} maxlength="80" placeholder="Refacciones, abarrotes, telas…" />
              <label for="plan-note">Frase para tus clientes</label>
              <textarea id="plan-note" bind:value={storefrontNote} rows="2" maxlength="180" placeholder="Pasa a recoger el mismo día."></textarea>
            </form>
          {:else if vertical}
            <p class="included">
              Incluye: {vertical.serviceIds.map((id) => offeringById(id).name).join(', ')}.
              El paquete descuenta 10 % sobre esos servicios. Lo que agregues después va a precio de lista.
            </p>
          {/if}
        </section>

        <section class="modules-container-section">
          <div class="section-title-row">
            <div class="section-step-header">
              <span class="step-badge">3</span>
              <div class="section-step-text">
                <h2>Módulos y Servicios Adicionales</h2>
                <p class="muted group-note">Agrega o quita funcionalidades a la carta ({selected.length} seleccionados en total).</p>
              </div>
            </div>
            <div class="filter-pills">
              <button
                type="button"
                class="pill-btn"
                class:active={moduleCategory === 'all'}
                onclick={() => moduleCategory = 'all'}
              >
                Todos ({offerings.length})
              </button>
              <button
                type="button"
                class="pill-btn pill-negocio"
                class:active={moduleCategory === 'negocio'}
                onclick={() => moduleCategory = 'negocio'}
              >
                <Briefcase size={12} style="vertical-align: middle; margin-right: 4px;" /> Para el Negocio ({negocio.length})
              </button>
              <button
                type="button"
                class="pill-btn pill-consumidor"
                class:active={moduleCategory === 'consumidor'}
                onclick={() => moduleCategory = 'consumidor'}
              >
                <UserCheck size={12} style="vertical-align: middle; margin-right: 4px;" /> Para tus Clientes ({consumidor.length})
              </button>
            </div>
          </div>

          {#if moduleCategory === 'all'}
            <!-- SECCIÓN NEGOCIO -->
            <div class="modules-group group-negocio">
              <div class="group-header">
                <div class="group-header-left">
                  <div class="group-icon-badge negocio">
                    <Briefcase size={16} />
                  </div>
                  <div>
                    <h3>Módulos de Gestión Interna y Negocio</h3>
                    <p class="group-sub">Herramientas de inventario, finanzas, cobro, alertas y administración de sucursales.</p>
                  </div>
                </div>
                <span class="group-counter negocio">{negocio.filter(n => selected.includes(n.id)).length} / {negocio.length} activos</span>
              </div>
              <div class="cards compact-grid">
                {#each negocio as item (item.id)}
                  {@render card(item.id)}
                {/each}
              </div>
            </div>

            <!-- SECCIÓN CLIENTE -->
            <div class="modules-group group-consumidor">
              <div class="group-header">
                <div class="group-header-left">
                  <div class="group-icon-badge consumidor">
                    <UserCheck size={16} />
                  </div>
                  <div>
                    <h3>Funciones para tus Clientes y Ventas Online</h3>
                    <p class="group-sub">Catálogo web, pedidos pick-up, avisos WhatsApp, monedero de lealtad y portal cliente.</p>
                  </div>
                </div>
                <span class="group-counter consumidor">{consumidor.filter(c => selected.includes(c.id)).length} / {consumidor.length} activos</span>
              </div>
              <div class="cards compact-grid">
                {#each consumidor as item (item.id)}
                  {@render card(item.id)}
                {/each}
              </div>
            </div>
          {:else}
            <!-- LISTA FILTRADA -->
            <div class="modules-group {moduleCategory === 'negocio' ? 'group-negocio' : 'group-consumidor'}">
              <div class="group-header">
                <div class="group-header-left">
                  <div class="group-icon-badge {moduleCategory}">
                    {#if moduleCategory === 'negocio'}
                      <Briefcase size={16} />
                    {:else}
                      <UserCheck size={16} />
                    {/if}
                  </div>
                  <div>
                    <h3>{moduleCategory === 'negocio' ? 'Módulos de Gestión Interna y Negocio' : 'Funciones para tus Clientes y Ventas Online'}</h3>
                    <p class="group-sub">{moduleCategory === 'negocio' ? 'Herramientas de inventario, finanzas, cobro y administración.' : 'Catálogo web, pedidos pick-up, WhatsApp y portal del consumidor.'}</p>
                  </div>
                </div>
                <span class="group-counter {moduleCategory}">
                  {(moduleCategory === 'negocio' ? negocio : consumidor).filter(i => selected.includes(i.id)).length} / {(moduleCategory === 'negocio' ? negocio : consumidor).length} activos
                </span>
              </div>
              <div class="cards compact-grid">
                {#each filteredOfferings as item (item.id)}
                  {@render card(item.id)}
                {/each}
              </div>
            </div>
          {/if}
        </section>
      </div>

      <aside class="quote" bind:this={quoteEl} id="cotizacion">
        <div class="period">
          <button type="button" class:on={billing === 'monthly'} aria-pressed={billing === 'monthly'} onclick={() => (billing = 'monthly')}>Mensual</button>
          <button type="button" class:on={billing === 'annual'} aria-pressed={billing === 'annual'} onclick={() => (billing = 'annual')}>Anual</button>
        </div>
        <p class="period-note">
          {billing === 'annual' ? '15 % sobre el subtotal de 12 meses, antes de IVA.' : 'Precios mensuales, más IVA.'}
        </p>
        {#if custom && planName.trim()}
          <p class="plan-label">{planName.trim()}</p>
        {/if}

        <ul>
          {#if !hasChosenPlan}
            <li class="empty-quote-notice">
              <div>
                <strong>Selecciona un plan o escala</strong>
                <small>Elige un paquete de giro, un nivel de escala o activa servicios para calcular tu cotización.</small>
              </div>
            </li>
          {:else}
            <li>
              <div>
                <span>Escala: {quote.scaleTierName}</span>
                <small>{quote.users} {quote.users === 1 ? 'usuario' : 'usuarios'}, {quote.branches} {quote.branches === 1 ? 'sucursal' : 'sucursales'}</small>
              </div>
              <span class="money">{money(pesos(quote.baseCents))}</span>
            </li>
            {#if quote.extraUsersCents > 0}
              <li>
                <div>
                  <span>Usuarios adicionales</span>
                  <small>+{Math.max(0, quote.users - (currentTier ? currentTier.users : 1))} extra</small>
                </div>
                <span class="money">+{money(pesos(quote.extraUsersCents))}</span>
              </li>
            {/if}
            {#if quote.extraBranchesCents > 0}
              <li>
                <div>
                  <span>Sucursales adicionales</span>
                  <small>+{Math.max(0, quote.branches - (currentTier ? currentTier.branches : 1))} extra</small>
                </div>
                <span class="money">+{money(pesos(quote.extraBranchesCents))}</span>
              </li>
            {/if}
            {#each quote.lines as line (line.id)}
              <li>
                <div>
                  <span>{line.name}</span>
                  {#if line.inPackage}<small>Del paquete</small>{/if}
                </div>
                <span class="money">{money(pesos(line.listCents))}</span>
              </li>
            {/each}
          {/if}
        </ul>

        {#if quote.packageDiscountCents > 0}
          <div class="row discount">
            <span>Descuento del giro (10 %)</span>
            <span class="money">−{money(pesos(quote.packageDiscountCents))}</span>
          </div>
        {/if}

        {#if billing === 'annual'}
          <div class="row">
            <span>12 meses</span>
            <span class="money">{money(pesos(quote.annualSubtotalCents))}</span>
          </div>
          <div class="row discount">
            <span>Descuento anual (15 %)</span>
            <span class="money">−{money(pesos(quote.annualDiscountCents))}</span>
          </div>
          <div class="row">
            <span>IVA 16 %</span>
            <span class="money">{money(pesos(quote.annualTaxCents))}</span>
          </div>
        {:else}
          <div class="row">
            <span>Subtotal</span>
            <span class="money">{money(pesos(quote.monthlySubtotalCents))}</span>
          </div>
          <div class="row">
            <span>IVA 16 %</span>
            <span class="money">{money(pesos(quote.monthlyTaxCents))}</span>
          </div>
        {/if}

        <p class="due">
          <span>{billing === 'annual' ? 'Total del año' : 'Total al mes'}</span>
          <strong class="money">{money(pesos(quote.dueCents))}</strong>
        </p>
        {#if billing === 'annual'}
          <p class="equiv">Equivale a {money(pesos(quote.annualTotalCents) / 12)} al mes.</p>
        {/if}
        {#if formError}<p class="pay-error">{formError}</p>{/if}
        <button
          type="button"
          class="btn-solid continue"
          disabled={!canProceedToPay}
          title={!canProceedToPay ? 'Selecciona al menos un servicio o escala para continuar' : 'Continuar al pago'}
          onclick={goToPay}
        >
          Continuar al pago
        </button>
        <button
          type="button"
          class="btn-clear-cart"
          onclick={() => (showClearConfirm = true)}
          title="Reiniciar y borrar todas las selecciones"
        >
          <Trash2 size={15} />
          <span>Borrar todo el carrito</span>
        </button>
      </aside>
    </div>

    <div class="cart-dock" class:away={quoteInView}>
      <div class="cart-dock-copy">
        <span class="cart-dock-label">
          <ShoppingBag size={16} />
          {selected.length} {selected.length === 1 ? 'función' : 'funciones'}
        </span>
        <strong class="money">{money(pesos(quote.dueCents))}</strong>
        <span class="cart-dock-when">{billing === 'annual' ? 'Total del año' : 'Total al mes'}</span>
      </div>
      <button type="button" class="cart-dock-go" onclick={goToPayFromCart} disabled={!canProceedToPay}>
        Ir a pagar
      </button>
    </div>
  {/if}
</div>

{#if showClearConfirm}
  <div
    class="modal-backdrop"
    onclick={() => (showClearConfirm = false)}
    onkeydown={(e) => { if (e.key === 'Escape') showClearConfirm = false; }}
    role="presentation"
    tabindex="-1"
  >
    <div
      class="modal-card confirm-modal"
      onclick={(e) => e.stopPropagation()}
      onkeydown={(e) => e.stopPropagation()}
      role="dialog"
      aria-modal="true"
      tabindex="0"
    >
      <header class="modal-head confirm-head">
        <div class="confirm-icon-wrap">
          <Trash2 size={22} />
        </div>
        <div class="confirm-text-wrap">
          <h2>¿Borrar todo el carrito?</h2>
          <p class="muted">Se reiniciarán todos los módulos seleccionados, el giro y la configuración de escala a sus valores iniciales.</p>
        </div>
      </header>

      <footer class="modal-foot confirm-foot">
        <button type="button" class="btn-outline" onclick={() => (showClearConfirm = false)}>
          Cancelar
        </button>
        <button
          type="button"
          class="btn-solid btn-danger"
          onclick={clearCart}
        >
          Sí, borrar todo
        </button>
      </footer>
    </div>
  </div>
{/if}

{#snippet card(id: string)}
  {@const item = offeringById(id)}
  {@const on = selected.includes(id)}
  {@const deps = requirementNames(id)}
  <div
    class="card compact"
    class:on
    class:on-negocio={on && item.side === 'negocio'}
    class:on-consumidor={on && item.side === 'consumidor'}
    role="button"
    tabindex="0"
    aria-pressed={on}
    onclick={() => toggle(id)}
    onkeydown={(e) => { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); toggle(id); } }}
  >
    <div class="card-top">
      <div class="card-title-group">
        <strong>{item.name}</strong>
        <span class="side-pill {item.side}">{item.side === 'negocio' ? 'Negocio' : 'Cliente'}</span>
      </div>
      <div class="card-right-group">
        <span class="price money">+{money(pesos(item.monthlyCents))}<small>/mes</small></span>
        <button
          type="button"
          class="btn-detail-eye"
          title="Ver detalles y vista previa"
          aria-label="Ver detalles de {item.name}"
          onclick={(e) => {
            e.stopPropagation();
            activeDetailModal = item;
          }}
        >
          <Eye size={14} />
        </button>
      </div>
    </div>
    <div class="card-desc">{item.summary}</div>
    {#if deps.length}
      <div class="deps">Requiere: {deps.join(', ')}.</div>
    {/if}
  </div>
{/snippet}

{#if activeDetailModal}
  {@const m = activeDetailModal}
  {@const isSelected = selected.includes(m.id)}
  <div
    class="modal-backdrop"
    onclick={() => (activeDetailModal = null)}
    onkeydown={(e) => { if (e.key === 'Escape') activeDetailModal = null; }}
    role="presentation"
    tabindex="-1"
  >
    <div
      class="modal-card"
      onclick={(e) => e.stopPropagation()}
      onkeydown={(e) => e.stopPropagation()}
      role="dialog"
      aria-modal="true"
      tabindex="0"
    >
      <header class="modal-head">
        <div class="modal-title-wrap">
          <span class="side-pill {m.side}">{m.side === 'negocio' ? 'Módulo para el Negocio' : 'Función para tus Clientes'}</span>
          <h2>{m.name}</h2>
          <span class="modal-price money">+{money(pesos(m.monthlyCents))} MXN / mes</span>
        </div>
        <button type="button" class="btn-close" aria-label="Cerrar ventana" onclick={() => (activeDetailModal = null)}>
          <X size={18} />
        </button>
      </header>

      <div class="modal-body">
        <div class="detail-section">
          <h3>¿Qué es y qué vas a recibir?</h3>
          <p class="modal-desc">{m.detailedDescription || m.summary}</p>
          <div class="includes-box">
            <strong>Incluye en la suscripción:</strong> {m.includes}
          </div>
        </div>

        {#if m.benefits && m.benefits.length > 0}
          <div class="detail-section">
            <h3>Beneficios clave</h3>
            <ul class="benefits-list">
              {#each m.benefits as b}
                <li>
                  <Check size={14} class="check-icon" />
                  <span>{b}</span>
                </li>
              {/each}
            </ul>
          </div>
        {/if}

        <div class="detail-section highlight-box {m.side}">
          <div class="highlight-title">
            <ShieldCheck size={16} />
            <strong>¿Por qué te lo recomendamos?</strong>
          </div>
          <p>{m.whyRecommended || 'Aumenta la eficiencia de tu operación y brinda una mejor experiencia a tus clientes.'}</p>
        </div>

        {#if m.requires.length > 0}
          <div class="deps-notice">
            <strong>Dependencias técnicas:</strong> Requiere {requirementNames(m.id).join(', ')}. Al seleccionarlo se activará automáticamente.
          </div>
        {/if}
      </div>

      <footer class="modal-foot">
        <button type="button" class="btn-outline" onclick={() => (activeDetailModal = null)}>
          Cerrar
        </button>
        <button
          type="button"
          class="btn-solid modal-action-btn"
          class:btn-negocio={m.side === 'negocio'}
          class:btn-consumidor={m.side === 'consumidor'}
          onclick={() => {
            toggle(m.id);
            activeDetailModal = null;
          }}
        >
          {#if isSelected}
            Quitar del plan
          {:else}
            Agregar a mi plan (+{money(pesos(m.monthlyCents))}/mes)
          {/if}
        </button>
      </footer>
    </div>
  </div>
{/if}
</div>

{#snippet templateCard(item: Template)}
  <article class="tpl">
    <strong>{item.name}</strong>
    <span>{item.summary}</span>
  </article>
{/snippet}

{#snippet giroIcon(id: string)}
  {#if id === 'mostrador'}
    <Store size={18} />
  {:else if id === 'ferreteria'}
    <Wrench size={18} />
  {:else if id === 'refaccionaria'}
    <Settings size={18} />
  {:else if id === 'abarrotes'}
    <ShoppingBag size={18} />
  {:else if id === 'farmacia'}
    <HeartPulse size={18} />
  {:else if id === 'boutique'}
    <Tag size={18} />
  {:else if id === 'taller'}
    <Wrench size={18} />
  {:else}
    <Store size={18} />
  {/if}
{/snippet}

<style>
  /* Tema: claro (colores originales) u oscuro, igual que la galería. Cada color va por su uso
     (tx texto, bg fondo, ln borde, sh sombra) para poder cambiarlo sin tocar las reglas. */
  .plan-page {
    --page: #faf9f6;
    --bg-0f172a: #0f172a;
    --bg-94a3b8: #94a3b8;
    --bg-dcfce7: #dcfce7;
    --bg-e0f2fe: #e0f2fe;
    --bg-e2e8f0: #e2e8f0;
    --bg-ecfdf5: #ecfdf5;
    --bg-f0f9ff: #f0f9ff;
    --bg-f0fdf4: #f0fdf4;
    --bg-f1f5f9: #f1f5f9;
    --bg-f8fafc: #f8fafc;
    --bg-fee2e2: #fee2e2;
    --bg-fef08a: #fef08a;
    --bg-fef2f2: #fef2f2;
    --bg-fffbeb: #fffbeb;
    --bg-ffffff: #ffffff;
    --bg-rgba-236-253-245-0-7: rgba(236, 253, 245, 0.7);
    --bg-rgba-240-249-255-0-7: rgba(240, 249, 255, 0.7);
    --ln-0f172a: #0f172a;
    --ln-cbd5e1: #cbd5e1;
    --ln-ffffff: #ffffff;
    --sb-0f172a: #0f172a;
    --sb-e2e8f0: #e2e8f0;
    --sh-0f172a: #0f172a;
    --sh-rgba-15-23-42-0-25: rgba(15, 23, 42, 0.25);
    --sh-rgba-15-23-42-0-3: rgba(15, 23, 42, 0.3);
    --sh-rgba-15-23-42-0-35: rgba(15, 23, 42, 0.35);
    --sh-rgba-15-23-42-0-4: rgba(15, 23, 42, 0.4);
    --tx-0284c7: #0284c7;
    --tx-0369a1: #0369a1;
    --tx-047857: #047857;
    --tx-059669: #059669;
    --tx-0f172a: #0f172a;
    --tx-15803d: #15803d;
    --tx-1e293b: #1e293b;
    --tx-334155: #334155;
    --tx-475569: #475569;
    --tx-64748b: #64748b;
    --tx-854d0e: #854d0e;
    --tx-94a3b8: #94a3b8;
    --tx-b45309: #b45309;
    --tx-dc2626: #dc2626;
    --tx-ef4444: #ef4444;
    min-height: 100vh;
    background: var(--page);
    --solid-ink: #ffffff;
    --solid-ink-2: #cbd5e1;
    --solid-ink-3: #e2e8f0;
    --solid-tint: rgba(255, 255, 255, 0.15);
    --solid-accent: #38bdf8;
    --acc-b: #0284c7;
    --acc-b2: #0369a1;
    --acc-g: #059669;
    --acc-g2: #047857;
    --acc-b-ring: rgba(2, 132, 199, 0.2);
    color-scheme: light;
  }
  .plan-page[data-theme='dark'] {
    /* Grafito cálido con acentos apagados: contraste suficiente sin saturar. */
    --page: #141416;
    --bg-0f172a: #e8e4db;
    --bg-94a3b8: #55555c;
    --bg-dcfce7: rgba(127, 184, 154, 0.16);
    --bg-e0f2fe: rgba(127, 167, 201, 0.14);
    --bg-e2e8f0: #2c2c31;
    --bg-ecfdf5: rgba(127, 184, 154, 0.1);
    --bg-f0f9ff: rgba(127, 167, 201, 0.1);
    --bg-f0fdf4: rgba(127, 184, 154, 0.08);
    --bg-f1f5f9: #232327;
    --bg-f8fafc: #18181b;
    --bg-fee2e2: rgba(217, 139, 139, 0.14);
    --bg-fef08a: rgba(212, 168, 101, 0.18);
    --bg-fef2f2: rgba(217, 139, 139, 0.1);
    --bg-fffbeb: rgba(212, 168, 101, 0.1);
    --bg-ffffff: #1c1c1f;
    --bg-rgba-236-253-245-0-7: rgba(127, 184, 154, 0.08);
    --bg-rgba-240-249-255-0-7: rgba(127, 167, 201, 0.08);
    --ln-0f172a: #d9d5cc;
    --ln-cbd5e1: #34343a;
    --ln-ffffff: #1c1c1f;
    --sb-0f172a: #d9d5cc;
    --sb-e2e8f0: #232327;
    --sh-0f172a: #000000;
    --sh-rgba-15-23-42-0-25: rgba(0, 0, 0, 0.4);
    --sh-rgba-15-23-42-0-3: rgba(0, 0, 0, 0.45);
    --sh-rgba-15-23-42-0-35: rgba(0, 0, 0, 0.5);
    --sh-rgba-15-23-42-0-4: rgba(0, 0, 0, 0.55);
    --tx-0284c7: #8fb3d3;
    --tx-0369a1: #a9c4dc;
    --tx-047857: #8fc2a6;
    --tx-059669: #8fc2a6;
    --tx-0f172a: #ece9e2;
    --tx-15803d: #9cc59c;
    --tx-1e293b: #e2dfd8;
    --tx-334155: #c6c4be;
    --tx-475569: #a8a6a0;
    --tx-64748b: #8d8b86;
    --tx-854d0e: #e2cc96;
    --tx-94a3b8: #6f6e6a;
    --tx-b45309: #d4a865;
    --tx-dc2626: #d98b8b;
    --tx-ef4444: #d98b8b;
    --solid-ink: #1a1a1d;
    --solid-ink-2: #55534e;
    --solid-ink-3: #3a3936;
    --solid-tint: rgba(26, 26, 29, 0.1);
    --solid-accent: #3f6a8f;
    --acc-b: #456f94;
    --acc-b2: #3c6284;
    --acc-g: #437d61;
    --acc-g2: #396d54;
    --acc-b-ring: rgba(127, 167, 201, 0.25);
    color-scheme: dark;
  }
  /* Durante el cambio de tema no hay transiciones: la revelación en círculo captura el estado final. */
  .plan-page.switching :global(*) { transition: none !important; }

  .plan {
    width: 100%;
    max-width: 1240px;
    margin: 0 auto;
    padding: 32px 24px 60px;
    font-family: var(--font-sans, 'Plus Jakarta Sans', sans-serif);
    color: var(--tx-0f172a);
    min-width: 0;
  }
  .plan-head {
    display: flex;
    align-items: center;
    justify-content: space-between;
    padding-bottom: 24px;
    border-bottom: 2px solid var(--ln-0f172a);
    margin-bottom: 28px;
    gap: 16px;
    flex-wrap: wrap;
  }
  .brand {
    display: flex;
    align-items: center;
    gap: 14px;
    min-width: 0;
  }
  .brand > div { min-width: 0; }
  .logo {
    width: 42px;
    height: 42px;
    background: var(--bg-0f172a);
    border-radius: 8px;
    border: 2px solid var(--ln-0f172a);
    box-shadow: 2px 2px 0px var(--sh-0f172a);
    display: flex;
    align-items: center;
    justify-content: center;
    flex: none;
    padding: 6px;
  }
  .logo-img {
    width: 100%;
    height: 100%;
    object-fit: contain;
    filter: brightness(0) invert(1);
  }
  h1 { font-size: 24px; font-weight: 800; letter-spacing: -0.5px; }
  h2 { font-size: 17px; font-weight: 800; margin-bottom: 12px; color: var(--tx-0f172a); letter-spacing: -0.3px; }
  h3 { font-size: 14px; font-weight: 800; margin: 20px 0 10px; text-transform: uppercase; letter-spacing: 0.05em; color: var(--tx-475569); }
  .brand p, .period-note, .equiv, .note, .group-note { color: var(--tx-64748b); font-size: 13px; line-height: 1.45; overflow-wrap: break-word; }
  
  .section-step-header {
    display: flex;
    align-items: flex-start;
    gap: 12px;
    margin-bottom: 8px;
    min-width: 0;
    max-width: 100%;
  }
  .step-badge {
    width: 28px;
    height: 28px;
    background: var(--bg-0f172a);
    color: var(--solid-ink);
    border-radius: 50%;
    display: inline-flex;
    align-items: center;
    justify-content: center;
    font-size: 15px;
    font-weight: 900;
    flex: none;
    box-shadow: 2px 2px 0px var(--sh-rgba-15-23-42-0-4);
    margin-top: 1px;
    font-family: var(--font-mono, monospace);
  }
  .section-step-text {
    display: flex;
    flex-direction: column;
    gap: 2px;
    min-width: 0;
    flex: 1 1 auto;
  }
  .section-step-text h2 {
    margin: 0;
  }
  .section-step-text .group-note {
    margin: 0;
  }

  .carousel-wrapper {
    position: relative;
    width: 100%;
    max-width: 100%;
    min-width: 0;
    margin-bottom: 8px;
  }
  .carousel-track {
    display: flex;
    gap: 12px;
    overflow-x: auto;
    overflow-y: hidden;
    scroll-behavior: smooth;
    padding: 4px 6px 14px 4px;
    width: 100%;
    max-width: 100%;
    min-width: 0;
    -webkit-overflow-scrolling: touch;
    scrollbar-width: thin;
    scrollbar-color: var(--sb-0f172a) var(--sb-e2e8f0);
  }
  .carousel-track::-webkit-scrollbar {
    height: 6px;
  }
  .carousel-track::-webkit-scrollbar-track {
    background: var(--bg-f1f5f9);
    border-radius: 4px;
  }
  .carousel-track::-webkit-scrollbar-thumb {
    background: var(--bg-94a3b8);
    border-radius: 4px;
  }
  .carousel-track::-webkit-scrollbar-thumb:hover {
    background: var(--bg-0f172a);
  }
  .carousel-nav-btn {
    position: absolute;
    top: 50%;
    transform: translateY(-50%);
    z-index: 10;
    width: 32px;
    height: 48px;
    background: var(--bg-ffffff);
    border: 2px solid var(--ln-0f172a);
    border-radius: 4px;
    display: flex;
    align-items: center;
    justify-content: center;
    cursor: pointer;
    box-shadow: 2px 2px 0px var(--sh-0f172a);
    color: var(--tx-0f172a);
    transition: transform 0.15s ease, background-color 0.15s ease;
  }
  .carousel-nav-btn:hover {
    background: var(--bg-f1f5f9);
    transform: translateY(-50%) scale(1.05);
  }
  .carousel-nav-btn.prev {
    left: -12px;
  }
  .carousel-nav-btn.next {
    right: -12px;
  }

  .layout, .pay-layout {
    display: grid;
    grid-template-columns: minmax(0, 1fr) minmax(260px, 340px);
    gap: 24px;
    align-items: start;
    width: 100%;
    min-width: 0;
  }
  .picker { display: flex; flex-direction: column; gap: 20px; min-width: 0; max-width: 100%; }
  .picker > section { min-width: 0; max-width: 100%; }
  .scale-grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(190px, 1fr)); gap: 10px; margin-bottom: 12px; }
  .scale-btn {
    flex: 0 0 240px;
    min-width: 220px;
    text-align: left;
    background: var(--bg-ffffff);
    border: 2px solid var(--ln-0f172a);
    border-radius: 2px;
    padding: 10px 12px;
    color: var(--tx-0f172a);
    box-shadow: 3px 3px 0px var(--sh-0f172a);
    display: flex;
    flex-direction: column;
    gap: 4px;
    cursor: pointer;
    transition: transform 0.15s ease, box-shadow 0.15s ease;
  }
  .scale-btn:hover:not(.on) {
    transform: translateY(-1px);
    box-shadow: 4px 4px 0px var(--sh-0f172a);
  }
  .scale-btn:focus-visible,
  .giro:focus-visible,
  .pill-btn:focus-visible,
  .btn-icon-counter:focus-visible,
  .card.compact:focus-visible,
  .plan-head .btn-outline:focus-visible {
    outline: 2px solid var(--acc-b);
    outline-offset: 2px;
  }
  .scale-btn.on {
    background: var(--bg-0f172a);
    color: var(--solid-ink);
    box-shadow: 3px 3px 0px var(--sh-0f172a);
  }
  .scale-head { display: flex; justify-content: space-between; align-items: flex-start; gap: 8px; }
  .scale-head strong { font-size: 13px; font-weight: 800; min-width: 0; flex: 1 1 auto; overflow-wrap: break-word; }
  .scale-price { font-size: 12px; font-weight: 800; font-family: var(--font-mono, monospace); color: var(--tx-0284c7); white-space: nowrap; flex: none; }
  .scale-btn.on .scale-price { color: var(--solid-accent); }
  .scale-summary { font-size: 12px; color: var(--tx-64748b); line-height: 1.35; overflow-wrap: break-word; }
  .scale-btn.on .scale-summary { color: var(--solid-ink-2); }
  .scale-specs {
    margin-top: 4px;
    padding-top: 6px;
    border-top: 1px dashed var(--ln-cbd5e1);
    display: flex;
    justify-content: space-between;
    flex-wrap: wrap;
    gap: 4px 10px;
    font-size: 12px;
    font-weight: 600;
    color: var(--tx-334155);
  }
  .scale-specs span { min-width: 0; }
  .scale-btn.on .scale-specs {
    border-top-color: rgba(255, 255, 255, 0.2);
    color: var(--solid-ink-3);
  }

  .capacity-box-wrapper {
    margin-top: 14px;
    background: var(--bg-f8fafc);
    border: 2px solid var(--ln-0f172a);
    border-radius: 2px;
    padding: 12px 14px;
    display: flex;
    flex-direction: column;
    gap: 10px;
    box-shadow: 3px 3px 0px var(--sh-0f172a);
  }
  .capacity-box-header {
    display: flex;
    align-items: center;
    gap: 10px;
  }
  .capacity-box-icon {
    width: 28px;
    height: 28px;
    background: var(--bg-e2e8f0);
    border: 1.5px solid var(--ln-0f172a);
    border-radius: 2px;
    display: flex;
    align-items: center;
    justify-content: center;
    color: var(--tx-0f172a);
    flex: none;
  }
  .capacity-box-header > div { min-width: 0; }
  .capacity-box-header strong {
    font-size: 13.5px;
    font-weight: 800;
    color: var(--tx-0f172a);
    display: block;
    overflow-wrap: break-word;
  }
  .capacity-box-header .muted-note {
    font-size: 12px;
    color: var(--tx-64748b);
    margin: 1px 0 0;
    overflow-wrap: break-word;
  }

  .capacity-adjusters {
    display: grid;
    grid-template-columns: 1fr;
    gap: 10px;
  }
  .adjuster-box {
    display: flex;
    justify-content: space-between;
    align-items: center;
    background: var(--bg-ffffff);
    border: 2px solid var(--ln-0f172a);
    padding: 8px 12px;
    border-radius: 2px;
    gap: 8px;
  }
  .adjuster-info { display: flex; flex-direction: column; gap: 2px; min-width: 0; flex: 1; }
  .adjuster-info strong { font-size: 13px; font-weight: 800; color: var(--tx-0f172a); overflow-wrap: break-word; }
  .adjuster-info span { font-size: 12px; color: var(--tx-64748b); line-height: 1.35; overflow-wrap: break-word; }
  .counter-ctrl {
    display: flex;
    align-items: center;
    gap: 6px;
    flex: none;
  }
  .btn-icon-counter {
    width: 36px;
    height: 36px;
    color: var(--tx-0f172a);
    border: 2px solid var(--ln-0f172a);
    background: var(--bg-ffffff);
    display: flex;
    align-items: center;
    justify-content: center;
    cursor: pointer;
    border-radius: 2px;
    font-weight: bold;
    box-shadow: 1.5px 1.5px 0px var(--sh-0f172a);
    transition: transform 0.1s ease;
  }
  .btn-icon-counter:hover:not(:disabled) {
    transform: translateY(-1px);
    box-shadow: 2.5px 2.5px 0px var(--sh-0f172a);
  }
  .btn-icon-counter:disabled {
    opacity: 0.35;
    cursor: not-allowed;
    box-shadow: none;
  }
  .counter-val {
    font-size: 14px;
    font-weight: 800;
    font-family: var(--font-mono, monospace);
    min-width: 18px;
    text-align: center;
  }

  .section-title-row {
    display: flex;
    justify-content: space-between;
    align-items: center;
    gap: 12px;
    margin-bottom: 12px;
    flex-wrap: wrap;
  }
  .filter-pills {
    display: flex;
    gap: 6px;
    flex-wrap: wrap;
  }
  .pill-btn {
    padding: 5px 10px;
    border: 1.5px solid var(--ln-0f172a);
    border-radius: 2px;
    font-size: 11.5px;
    font-weight: 700;
    background: var(--bg-ffffff);
    color: var(--tx-0f172a);
    box-shadow: 1.5px 1.5px 0px var(--sh-0f172a);
    cursor: pointer;
    transition: all 0.1s ease;
    display: inline-flex;
    align-items: center;
  }
  .pill-btn.active {
    background: var(--bg-0f172a);
    color: var(--solid-ink);
  }
  .pill-negocio.active {
    background: var(--acc-b);
    border-color: var(--ln-0f172a);
    color: #ffffff;
  }
  .pill-consumidor.active {
    background: var(--acc-g);
    border-color: var(--ln-0f172a);
    color: #ffffff;
  }

  .modules-container-section {
    display: flex;
    flex-direction: column;
    gap: 20px;
  }
  .modules-group {
    background: var(--bg-f8fafc);
    border: 2px solid var(--ln-0f172a);
    border-radius: 4px;
    padding: 16px;
    box-shadow: 4px 4px 0px var(--sh-0f172a);
    display: flex;
    flex-direction: column;
    gap: 14px;
  }
  .modules-group.group-negocio {
    border-left: 6px solid var(--acc-b);
    background: var(--bg-rgba-240-249-255-0-7);
  }
  .modules-group.group-consumidor {
    border-left: 6px solid var(--acc-g);
    background: var(--bg-rgba-236-253-245-0-7);
  }
  .group-header {
    display: flex;
    justify-content: space-between;
    align-items: center;
    gap: 12px;
    padding-bottom: 12px;
    border-bottom: 2px dashed var(--ln-cbd5e1);
    flex-wrap: wrap;
  }
  .group-header-left {
    display: flex;
    align-items: center;
    gap: 10px;
    min-width: 0;
    flex: 1 1 200px;
  }
  .group-header-left > div { min-width: 0; }
  .group-icon-badge {
    width: 32px;
    height: 32px;
    border-radius: 2px;
    border: 1.5px solid var(--ln-0f172a);
    display: flex;
    align-items: center;
    justify-content: center;
    flex: none;
    box-shadow: 2px 2px 0px var(--sh-0f172a);
  }
  .group-icon-badge.negocio {
    background: var(--acc-b);
    color: #ffffff;
  }
  .group-icon-badge.consumidor {
    background: var(--acc-g);
    color: #ffffff;
  }
  .group-header h3 {
    margin: 0;
    font-size: 15px;
    font-weight: 800;
    color: var(--tx-0f172a);
    letter-spacing: -0.2px;
    text-transform: none;
  }
  .group-sub {
    font-size: 12px;
    color: var(--tx-64748b);
    margin: 2px 0 0;
    line-height: 1.35;
    overflow-wrap: break-word;
  }
  .group-counter {
    font-size: 11px;
    font-weight: 800;
    padding: 3px 8px;
    border-radius: 2px;
    border: 1.5px solid var(--ln-0f172a);
    font-family: var(--font-mono, monospace);
    box-shadow: 1.5px 1.5px 0px var(--sh-0f172a);
    white-space: nowrap;
  }
  .group-counter.negocio {
    background: var(--bg-e0f2fe);
    color: var(--tx-0369a1);
  }
  .group-counter.consumidor {
    background: var(--bg-dcfce7);
    color: var(--tx-15803d);
  }

  .giros, .cards, .tpls { display: grid; gap: 10px; min-width: 0; }
  .giros, .tpls { grid-template-columns: 1fr; }
  .cards, .cards.compact-grid {
    display: grid !important;
    grid-template-columns: 1fr !important;
    gap: 10px !important;
  }
  
  .giro {
    flex: 0 0 240px;
    min-width: 220px;
    text-align: left;
    background: var(--bg-ffffff);
    border: 2px solid var(--ln-0f172a);
    border-radius: 2px;
    padding: 10px 12px;
    color: var(--tx-0f172a);
    box-shadow: 3px 3px 0px var(--sh-0f172a);
    transition: transform 0.15s ease, box-shadow 0.15s ease, background 0.15s ease;
    display: flex;
    align-items: flex-start;
    gap: 10px;
    cursor: pointer;
  }
  .giro:hover {
    transform: translateY(-1px);
    box-shadow: 4px 4px 0px var(--sh-0f172a);
  }
  .giro-icon {
    width: 32px;
    height: 32px;
    border-radius: 2px;
    display: flex;
    align-items: center;
    justify-content: center;
    flex: none;
    background: var(--bg-f1f5f9);
    color: var(--tx-0f172a);
    border: 1.5px solid var(--ln-0f172a);
  }
  .giro.on .giro-icon {
    background: var(--solid-tint);
    border-color: var(--ln-ffffff);
    color: var(--solid-ink);
  }
  .giro-body {
    display: flex;
    flex-direction: column;
    gap: 3px;
    min-width: 0;
  }
  .giro-body strong {
    font-size: 13px;
    font-weight: 800;
    overflow-wrap: break-word;
  }
  .giro-body span {
    font-size: 12px;
    color: var(--tx-475569);
    line-height: 1.35;
    overflow-wrap: break-word;
  }
  
  .card, .tpl {
    text-align: left;
    background: var(--bg-ffffff);
    border: 2px solid var(--ln-0f172a);
    border-radius: 2px;
    padding: 12px;
    color: var(--tx-0f172a);
    box-shadow: 3px 3px 0px var(--sh-0f172a);
    transition: transform 0.15s ease, box-shadow 0.15s ease, background 0.15s ease;
  }
  .card:hover:not(.on), .tpl:hover {
    transform: translateY(-1px);
    box-shadow: 4px 4px 0px var(--sh-0f172a);
  }
  .tpl { display: flex; flex-direction: column; gap: 4px; }
  .tpl span, .deps, .card .card-desc { font-size: 12px; color: var(--tx-475569); line-height: 1.4; overflow-wrap: break-word; }
  
  .giro.on {
    background: var(--bg-0f172a);
    border-color: var(--ln-0f172a);
    color: var(--solid-ink);
    box-shadow: 3px 3px 0px var(--sh-0f172a);
  }
  .giro.on .giro-body strong { color: var(--solid-ink); }
  .giro.on .giro-body span { color: var(--solid-ink-2); }
  
  /* Negocio Selection: Deep Vibrant Blue */
  .card.on.on-negocio {
    background: #0f2b48 !important;
    border-color: var(--acc-b) !important;
    color: #ffffff !important;
    --press-c: var(--acc-b);
  }
  .card.on.on-negocio strong { color: #ffffff !important; }
  .card.on.on-negocio .card-desc { color: #f1f5f9 !important; background: transparent !important; }
  .card.on.on-negocio .deps { color: #93c5fd !important; }
  .card.on.on-negocio .price { color: #38bdf8 !important; }
  .card.on.on-negocio .side-pill { color: #7dd3fc !important; background: rgba(2, 132, 199, 0.3) !important; }

  /* Consumidor Selection: Emerald Vibrant Green */
  .card.on.on-consumidor {
    background: #063c28 !important;
    border-color: var(--acc-g) !important;
    color: #ffffff !important;
    --press-c: var(--acc-g);
  }
  .card.on.on-consumidor strong { color: #ffffff !important; }
  .card.on.on-consumidor .card-desc { color: #f1f5f9 !important; background: transparent !important; }
  .card.on.on-consumidor .deps { color: #86efac !important; }
  .card.on.on-consumidor .price { color: #34d399 !important; }
  .card.on.on-consumidor .side-pill { color: #a7f3d0 !important; background: rgba(5, 150, 105, 0.3) !important; }
  
  .card.compact {
    display: flex;
    flex-direction: column;
    gap: 6px;
    min-height: 95px;
    cursor: pointer;
    user-select: none;
  }
  .card-top { display: flex; justify-content: space-between; gap: 6px; align-items: flex-start; }
  .card-title-group { display: flex; flex-direction: column; gap: 2px; min-width: 0; flex: 1; }
  .card-title-group strong, .giro strong, .tpl strong { font-size: 13.5px; font-weight: 800; overflow-wrap: break-word; }
  .card-right-group { display: flex; align-items: center; gap: 6px; flex: none; }
  
  .side-pill {
    font-size: 9.5px;
    font-weight: 800;
    text-transform: uppercase;
    color: var(--tx-0284c7);
    letter-spacing: 0.03em;
    padding: 2px 6px;
    border-radius: 2px;
    display: inline-block;
    width: fit-content;
    background: var(--bg-f0f9ff);
  }
  .side-pill.consumidor {
    color: var(--tx-059669);
    background: var(--bg-ecfdf5);
  }
  
  .btn-detail-eye {
    display: flex;
    align-items: center;
    justify-content: center;
    width: 24px;
    height: 24px;
    border: 1.5px solid var(--ln-0f172a);
    border-radius: 2px;
    background: var(--bg-ffffff);
    color: var(--tx-0f172a);
    box-shadow: 1.5px 1.5px 0px var(--sh-0f172a);
    cursor: pointer;
    transition: transform 0.1s ease;
  }
  .btn-detail-eye:hover {
    transform: translateY(-1px);
    background: var(--bg-f8fafc);
  }
  .card.on .btn-detail-eye {
    border-color: var(--ln-ffffff);
    background: rgba(255, 255, 255, 0.2);
    color: #ffffff;
    box-shadow: 1.5px 1.5px 0px rgba(0, 0, 0, 0.4);
  }
  .card.on .btn-detail-eye:hover {
    background: rgba(255, 255, 255, 0.35);
  }

  .price { margin-top: auto; font-size: 14.5px; font-weight: 800; font-family: var(--font-mono, monospace); color: var(--tx-0284c7); }
  .price small { font-family: var(--font-sans); font-weight: 600; color: var(--tx-64748b); font-size: 11px; }
  .card.on .price small { color: #cbd5e1; }
  .included { margin-top: 12px; font-size: 13px; color: var(--tx-334155); line-height: 1.4; padding: 10px 14px; background: var(--bg-f1f5f9); border-left: 3px solid var(--ln-0f172a); }

  /* Modal Details & Preview */
  .modal-backdrop {
    position: fixed;
    inset: 0;
    background: rgba(15, 23, 42, 0.65);
    backdrop-filter: blur(4px);
    display: flex;
    align-items: center;
    justify-content: center;
    padding: 16px;
    z-index: 1000;
  }
  .modal-card {
    background: var(--bg-ffffff);
    border: 2px solid var(--ln-0f172a);
    border-radius: 4px;
    box-shadow: 8px 8px 0px var(--sh-0f172a);
    max-width: 580px;
    width: 100%;
    max-height: 90vh;
    display: flex;
    flex-direction: column;
    overflow: hidden;
    animation: modalPop 0.15s ease-out;
  }
  @keyframes modalPop {
    from { opacity: 0; transform: scale(0.96); }
    to { opacity: 1; transform: scale(1); }
  }
  .modal-head {
    display: flex;
    justify-content: space-between;
    align-items: flex-start;
    padding: 18px 20px 14px;
    border-bottom: 2px solid var(--ln-0f172a);
    background: var(--bg-f8fafc);
    gap: 12px;
  }
  .modal-title-wrap { display: flex; flex-direction: column; gap: 4px; }
  .modal-title-wrap h2 { font-size: 20px; font-weight: 800; margin: 0; color: var(--tx-0f172a); }
  .modal-price { font-size: 15px; font-weight: 800; font-family: var(--font-mono, monospace); color: var(--tx-0284c7); }
  
  .btn-close {
    width: 32px;
    height: 32px;
    border: 2px solid var(--ln-0f172a);
    background: var(--bg-ffffff);
    border-radius: 2px;
    display: flex;
    align-items: center;
    justify-content: center;
    cursor: pointer;
    box-shadow: 2px 2px 0px var(--sh-0f172a);
    flex: none;
  }
  .btn-close:hover { background: var(--bg-fee2e2); }
  
  .modal-body {
    padding: 20px;
    overflow-y: auto;
    display: flex;
    flex-direction: column;
    gap: 16px;
  }
  .detail-section h3 {
    font-size: 13px;
    font-weight: 800;
    text-transform: uppercase;
    letter-spacing: 0.05em;
    color: var(--tx-475569);
    margin: 0 0 8px;
  }
  .modal-desc { font-size: 14px; line-height: 1.5; color: var(--tx-1e293b); }
  .includes-box {
    margin-top: 10px;
    background: var(--bg-f1f5f9);
    border-left: 3px solid var(--ln-0f172a);
    padding: 10px 12px;
    font-size: 12.5px;
    color: var(--tx-334155);
    line-height: 1.4;
  }
  .benefits-list {
    list-style: none;
    display: flex;
    flex-direction: column;
    gap: 8px;
    margin: 0;
    padding: 0;
  }
  .benefits-list li {
    display: flex !important;
    flex-direction: row !important;
    justify-content: flex-start !important;
    align-items: center !important;
    gap: 10px !important;
    font-size: 13.5px !important;
    color: var(--tx-1e293b) !important;
    border: none !important;
    padding: 3px 0 !important;
    width: 100% !important;
  }
  .benefits-list li span {
    text-align: left !important;
    line-height: 1.4 !important;
    flex: 1 1 auto !important;
  }
  :global(.check-icon) {
    color: var(--tx-059669) !important;
    flex: 0 0 16px !important;
    width: 16px !important;
    height: 16px !important;
  }
  
  .highlight-box {
    border: 2px solid var(--ln-0f172a);
    border-radius: 2px;
    padding: 12px 14px;
    background: var(--bg-f0fdf4);
  }
  .highlight-box.negocio {
    background: var(--bg-f0f9ff);
    border-color: var(--acc-b);
  }
  .highlight-box.consumidor {
    background: var(--bg-ecfdf5);
    border-color: var(--acc-g);
  }
  .highlight-title {
    display: flex;
    align-items: center;
    gap: 6px;
    margin-bottom: 6px;
    font-size: 13px;
    color: var(--tx-0f172a);
  }
  .highlight-box p { font-size: 12.5px; line-height: 1.45; color: var(--tx-334155); margin: 0; }
  .deps-notice {
    font-size: 12px;
    color: var(--tx-b45309);
    background: var(--bg-fffbeb);
    border: 1px dashed #f59e0b;
    padding: 10px 12px;
    border-radius: 2px;
  }

  .modal-foot {
    display: flex;
    justify-content: flex-end;
    gap: 10px;
    padding: 14px 20px;
    border-top: 2px solid var(--ln-0f172a);
    background: var(--bg-f8fafc);
  }
  .btn-negocio { background: var(--acc-b); border-color: var(--acc-b); }
  .btn-negocio:hover { background: var(--acc-b2); }
  .btn-consumidor { background: var(--acc-g); border-color: var(--acc-g); }
  .btn-consumidor:hover { background: var(--acc-g2); }
  
  .custom {
    margin-top: 14px;
    display: flex;
    flex-direction: column;
    gap: 8px;
    max-width: 540px;
    background: var(--bg-f8fafc);
    border: 2px solid var(--ln-0f172a);
    padding: 16px;
    border-radius: 2px;
  }
  .custom label, .pay-card label { font-size: 11.5px; font-weight: 700; color: var(--tx-0f172a); margin-top: 6px; text-transform: uppercase; letter-spacing: 0.04em; }
  .custom input, .custom textarea, .pay-card input {
    border: 2px solid var(--ln-0f172a);
    border-radius: 2px;
    padding: 10px 12px;
    font-size: 13.5px;
    background: var(--bg-ffffff);
    box-shadow: none;
  }
  .custom textarea { min-height: 64px; resize: vertical; }
  
  .quote, .pay-card, .summary, .done {
    background: var(--bg-ffffff);
    border: 2px solid var(--ln-0f172a);
    border-radius: 2px;
    padding: 20px;
    box-shadow: 6px 6px 0px var(--sh-0f172a);
  }
  .quote { position: sticky; top: 88px; } /* debajo del menú fijo de 64 px */
  .quote ul { max-height: 320px; overflow: auto; margin: 12px 0; }
  
  .period { display: grid; grid-template-columns: 1fr 1fr; gap: 8px; }
  .period button {
    border: 2px solid var(--ln-0f172a);
    padding: 10px;
    font-weight: 800;
    font-size: 13px;
    border-radius: 2px;
    background: var(--bg-ffffff);
    box-shadow: 2px 2px 0px var(--sh-0f172a);
  }
  .period button.on {
    background: var(--bg-0f172a);
    color: var(--solid-ink);
  }
  .period-note { margin: 10px 0 14px; }
  .plan-label { font-size: 14px; font-weight: 800; margin-bottom: 10px; color: var(--tx-0f172a); }
  
  ul { list-style: none; display: flex; flex-direction: column; }
  li, .row {
    display: flex;
    justify-content: space-between;
    gap: 12px;
    padding: 10px 0;
    border-bottom: 1px dashed var(--ln-cbd5e1);
    font-size: 13.5px;
  }
  li > div, .row > span:first-child { min-width: 0; }
  li .money, .row .money { flex: none; }
  .empty-quote-notice {
    background: var(--bg-f8fafc);
    border: 1px dashed var(--ln-cbd5e1);
    padding: 12px;
    border-radius: 2px;
    margin: 6px 0;
  }
  .empty-quote-notice strong { font-size: 13px; color: var(--tx-0f172a); margin-bottom: 3px; }
  .empty-quote-notice small { color: var(--tx-64748b); font-size: 12px; line-height: 1.35; }
  li div { display: flex; flex-direction: column; gap: 2px; }
  small { color: var(--tx-64748b); font-size: 11.5px; }
  .discount { color: var(--tx-047857); font-weight: 700; }
  .due {
    display: flex;
    justify-content: space-between;
    align-items: baseline;
    margin-top: 16px;
    padding-top: 14px;
    border-top: 2px solid var(--ln-0f172a);
    font-size: 14px;
    font-weight: 700;
  }
  .due strong { font-size: 26px; font-family: var(--font-mono, monospace); letter-spacing: -0.5px; color: var(--tx-0f172a); }
  
  .btn-solid {
    background: var(--bg-0f172a);
    color: var(--solid-ink);
    border: 2px solid var(--ln-0f172a);
    border-radius: 2px;
    padding: 12px 18px;
    font-weight: 800;
    font-size: 14px;
    box-shadow: 3px 3px 0px var(--sh-0f172a);
    cursor: pointer;
  }
  .btn-solid:hover:not(:disabled) {
    transform: translate(-1px, -1px);
    box-shadow: 4px 4px 0px var(--sh-0f172a);
  }
  .btn-solid:disabled {
    opacity: 0.45;
    cursor: not-allowed;
    box-shadow: none;
    transform: none !important;
  }
  .btn-outline {
    background: var(--bg-ffffff);
    color: var(--tx-0f172a);
    border: 2px solid var(--ln-0f172a);
    border-radius: 2px;
    padding: 10px 16px;
    font-weight: 700;
    font-size: 13.5px;
    box-shadow: 2px 2px 0px var(--sh-0f172a);
    cursor: pointer;
  }
  .btn-outline:hover {
    background: var(--bg-f8fafc);
  }
  
  .continue { width: 100%; margin-top: 14px; padding: 13px; font-size: 15px; }
  .pay-error { color: var(--tx-ef4444); font-size: 13px; margin-top: 8px; font-weight: 600; }
  
  .field-group {
    display: flex;
    flex-direction: column;
    gap: 4px;
    width: 100%;
    margin-bottom: 8px;
  }
  .field-group label {
    font-size: 11.5px;
    font-weight: 800;
    color: var(--tx-0f172a);
    text-transform: uppercase;
    letter-spacing: 0.04em;
    margin: 0;
    display: block;
  }
  .field-group input {
    width: 100%;
    box-sizing: border-box;
    border: 2px solid var(--ln-0f172a);
    border-radius: 2px;
    padding: 10px 12px;
    font-size: 13.5px;
    background: var(--bg-ffffff);
    font-family: inherit;
  }
  .field-group input:focus {
    outline: none;
    border-color: var(--acc-b);
    box-shadow: 0 0 0 2px var(--acc-b-ring);
  }
  
  .btn-clear-cart {
    width: 100%;
    margin-top: 8px;
    padding: 10px 14px;
    border: 2px solid var(--ln-0f172a);
    border-radius: 2px;
    background: var(--bg-ffffff);
    color: var(--tx-dc2626);
    font-size: 13px;
    font-weight: 700;
    display: flex;
    align-items: center;
    justify-content: center;
    gap: 8px;
    cursor: pointer;
    box-shadow: 2px 2px 0px var(--sh-0f172a);
    transition: all 0.15s ease;
  }
  .btn-clear-cart:hover {
    background: var(--bg-fef2f2);
    transform: translateY(-1px);
    box-shadow: 3px 3px 0px var(--sh-0f172a);
  }

  .confirm-modal {
    max-width: 440px !important;
    padding: 22px !important;
  }
  .confirm-head {
    display: flex;
    align-items: flex-start;
    gap: 14px;
    border-bottom: none !important;
    padding-bottom: 0 !important;
    margin-bottom: 16px;
  }
  .confirm-icon-wrap {
    width: 42px;
    height: 42px;
    background: var(--bg-fee2e2);
    color: var(--tx-dc2626);
    border: 2px solid var(--ln-0f172a);
    border-radius: 2px;
    display: flex;
    align-items: center;
    justify-content: center;
    flex: none;
    box-shadow: 2px 2px 0px var(--sh-0f172a);
  }
  .confirm-text-wrap {
    display: flex;
    flex-direction: column;
    gap: 4px;
  }
  .confirm-text-wrap h2 {
    font-size: 17px;
    font-weight: 800;
    margin: 0;
    color: var(--tx-0f172a);
    letter-spacing: -0.3px;
  }
  .confirm-text-wrap p {
    margin: 0;
    font-size: 12.5px;
    line-height: 1.4;
    color: var(--tx-64748b);
  }
  .confirm-foot {
    display: flex;
    justify-content: flex-end;
    gap: 10px;
    margin-top: 8px;
    border-top: 1px dashed var(--ln-cbd5e1);
    padding-top: 14px;
  }
  .btn-danger {
    background: #dc2626 !important;
    color: #ffffff !important;
    border-color: var(--ln-0f172a) !important;
  }
  .btn-danger:hover {
    background: #b91c1c !important;
  }
  
  .fake-card {
    margin: 12px 0 8px;
    background: var(--bg-0f172a);
    color: var(--solid-ink);
    border: 2px solid var(--ln-0f172a);
    border-radius: 4px;
    padding: 18px;
    display: flex;
    flex-direction: column;
    gap: 12px;
    min-height: 118px;
    box-shadow: 4px 4px 0px var(--sh-rgba-15-23-42-0-3);
  }
  .fake-card span { font-size: 11px; letter-spacing: 0.08em; text-transform: uppercase; color: var(--tx-94a3b8); font-weight: 600; }
  .fake-card strong { font-size: 18px; letter-spacing: 0.08em; font-family: var(--font-mono, monospace); }
  .row2 { display: grid; grid-template-columns: 1fr 1fr; gap: 12px; }
  
  .done { max-width: 920px; padding: 32px; }
  .done h2 { font-size: 26px; margin-top: 14px; font-weight: 800; letter-spacing: -0.5px; }
  .block-title { margin-top: 28px; }
  .ref { margin: 10px 0; font-size: 14px; }
  .empty-line { font-size: 13.5px; color: var(--tx-64748b); padding: 12px; background: var(--bg-f8fafc); border: 1px dashed var(--ln-cbd5e1); border-radius: 2px; }
  .summary-acts { display: flex; gap: 12px; margin-top: 24px; }
  .equiv { margin-top: 4px; }

  @media (min-width: 641px) {
    .giros, .tpls { grid-template-columns: repeat(2, minmax(0, 1fr)); }
    .cards, .cards.compact-grid { grid-template-columns: repeat(2, minmax(0, 1fr)) !important; }
    .capacity-adjusters { grid-template-columns: repeat(2, minmax(0, 1fr)); }
  }

  @media (min-width: 1280px) {
    .giros, .tpls { grid-template-columns: repeat(3, minmax(0, 1fr)); }
  }

  @media (max-width: 1024px) {
    .btn-icon-counter {
      width: 44px;
      height: 44px;
    }
    .counter-val {
      font-size: 18px;
      min-width: 28px;
      justify-self: center;
    }
    .adjuster-box {
      flex-direction: column;
      align-items: stretch;
      gap: 10px;
    }
    .counter-ctrl {
      display: grid;
      grid-template-columns: 44px minmax(0, 1fr) 44px;
      align-items: center;
      width: 100%;
      gap: 8px;
    }
    .btn-detail-eye {
      width: 44px;
      height: 44px;
    }
    .period button {
      min-height: 44px;
    }
    .card-top {
      flex-wrap: wrap;
    }
    .section-title-row {
      flex-direction: column;
      align-items: stretch;
    }
    .filter-pills {
      width: 100%;
      display: grid;
      grid-template-columns: repeat(3, minmax(0, 1fr));
      gap: 8px;
    }
    .pill-btn {
      justify-content: center;
      min-height: 44px;
      padding: 8px 10px;
      white-space: normal;
      text-align: center;
      line-height: 1.25;
      font-size: 12.5px;
    }
  }

  @media (max-width: 1100px) {
    .plan { padding: 18px 16px 40px; }
    .layout, .pay-layout {
      grid-template-columns: minmax(0, 1fr);
      gap: 20px;
    }
    .plan-head {
      align-items: flex-start;
      margin-bottom: 20px;
      padding-bottom: 18px;
    }
    .quote {
      position: static;
      margin-top: 8px;
      box-shadow: 4px 4px 0px var(--sh-0f172a);
    }
    .summary-acts {
      flex-direction: column;
      gap: 10px;
    }
    .summary-acts button {
      width: 100%;
    }
  }

  @media (max-width: 768px) {
    .plan { padding: 16px 16px 40px; }
    .modal-card {
      max-width: 100%;
      border-radius: 4px;
      box-shadow: 4px 4px 0px var(--sh-0f172a);
    }
    .key-display-row {
      flex-direction: column;
      align-items: stretch;
      gap: 8px;
    }
    .btn-copy-key {
      justify-content: center;
      width: 100%;
    }
  }

  @media (max-width: 640px) {
    .plan-head {
      flex-direction: column;
      align-items: stretch;
      gap: 12px;
    }
    .plan-head .btn-outline {
      width: 100%;
      text-align: center;
      padding: 12px;
      min-height: 44px;
    }
    .brand {
      align-items: center;
      gap: 10px;
    }
    .logo {
      width: 36px;
      height: 36px;
      padding: 5px;
    }
    .brand h1 {
      font-size: 19px;
      line-height: 1.2;
    }
    .brand p {
      font-size: 12px;
    }
    .section-step-header {
      gap: 10px;
    }
    .step-badge {
      width: 24px;
      height: 24px;
      font-size: 13px;
    }
    .section-step-text h2 {
      font-size: 16px;
    }
    .section-step-text .group-note {
      font-size: 13px;
    }
    .carousel-nav-btn {
      display: none;
    }
    .carousel-track {
      gap: 10px;
      padding: 4px 2px 12px;
    }
    .scale-btn,
    .giro {
      flex: 0 0 200px;
      min-width: 190px;
      padding: 12px;
    }
    .filter-pills {
      grid-template-columns: 1fr;
    }
    .capacity-box-wrapper {
      padding: 12px;
    }
    .capacity-adjusters {
      grid-template-columns: 1fr;
    }
    .adjuster-box {
      flex-direction: column;
      align-items: stretch;
      gap: 10px;
      padding: 12px;
    }
    .counter-ctrl {
      display: grid;
      grid-template-columns: 44px minmax(0, 1fr) 44px;
      align-items: center;
      width: 100%;
    }
    .counter-ctrl .btn-icon-counter {
      width: 44px;
      height: 44px;
    }
    .counter-val {
      font-size: 20px;
      justify-self: center;
    }
    .custom {
      max-width: none;
    }
    .custom input, .custom textarea, .pay-card input {
      font-size: 16px;
      min-height: 44px;
    }
    .cards, .cards.compact-grid {
      grid-template-columns: 1fr !important;
      gap: 8px !important;
    }
    .card.compact {
      padding: 10px 12px;
      min-height: auto;
    }
    .modules-group {
      padding: 12px;
      gap: 10px;
    }
    .group-header {
      display: flex;
      flex-direction: column;
      align-items: flex-start;
      gap: 8px;
      padding-bottom: 8px;
    }
    .group-header-left {
      display: flex;
      flex-direction: row;
      align-items: flex-start;
      gap: 8px;
      width: 100%;
    }
    .group-icon-badge {
      width: 28px;
      height: 28px;
      flex-shrink: 0;
      margin-top: 2px;
    }
    .group-header h3 {
      font-size: 14px;
      line-height: 1.25;
      margin: 0;
    }
    .group-sub {
      font-size: 11.5px;
      line-height: 1.3;
      margin-top: 2px;
    }
    .group-counter {
      align-self: flex-start;
      font-size: 10.5px;
      margin-top: 2px;
    }
    .quote {
      padding: 14px;
    }
    .due strong {
      font-size: 22px;
    }
    .btn-solid.continue, .btn-clear-cart {
      padding: 12px;
      font-size: 14px;
    }
    .modal-backdrop {
      padding: 10px;
      align-items: flex-end;
    }
    .modal-card {
      width: 100%;
      max-height: 88vh;
      border-radius: 6px 6px 0 0;
      box-shadow: 0 -4px 16px var(--sh-rgba-15-23-42-0-25);
    }
    .modal-head {
      padding: 12px 14px;
    }
    .modal-title-wrap h2 {
      font-size: 16px;
    }
    .modal-body {
      padding: 14px;
      gap: 12px;
    }
    .modal-foot {
      padding: 12px 14px;
      flex-direction: column-reverse;
      gap: 8px;
    }
    .modal-foot button {
      width: 100%;
      text-align: center;
      padding: 11px;
    }
    .confirm-modal {
      border-radius: 4px !important;
      align-self: center;
    }
    .confirm-foot {
      flex-direction: column-reverse;
      gap: 8px;
    }
    .confirm-foot button {
      width: 100%;
    }
    .row2 {
      grid-template-columns: 1fr;
      gap: 8px;
    }
    .done {
      padding: 18px 12px;
    }
    .done h2 {
      font-size: 20px;
    }
    .app-activation-box {
      padding: 14px;
      margin: 14px 0 20px;
    }
    .key-code-pill {
      width: 100%;
      justify-content: space-between;
      box-sizing: border-box;
    }
    .key-string {
      font-size: 16px;
    }
    .tpls {
      grid-template-columns: 1fr;
    }
  }

  /* Tarjeta de clave de activación móvil */
  .app-activation-box {
    background: var(--bg-f8fafc);
    border: 2px solid var(--ln-0f172a);
    border-radius: 8px;
    padding: 18px 20px;
    margin: 20px 0 26px;
    display: flex;
    flex-direction: column;
    gap: 14px;
    box-shadow: 3px 3px 0px var(--sh-0f172a);
    text-align: left;
  }

  .activation-header {
    display: flex;
    align-items: center;
    gap: 12px;
  }

  .activation-badge-ico {
    position: relative;
    width: 44px;
    height: 44px;
    background: var(--bg-fef08a);
    border: 2px solid var(--ln-0f172a);
    border-radius: 8px;
    display: flex;
    align-items: center;
    justify-content: center;
    color: var(--tx-854d0e);
    flex-shrink: 0;
  }

  .key-sub-ico {
    position: absolute;
    bottom: -3px;
    right: -3px;
    background: var(--bg-0f172a);
    color: var(--solid-ink);
    border-radius: 50%;
    padding: 2px;
  }

  .activation-titles h3 {
    margin: 0;
    font-size: 16px;
    font-weight: 800;
    color: var(--tx-0f172a);
  }

  .activation-titles p {
    margin: 2px 0 0;
    font-size: 12px;
    color: var(--tx-475569);
  }

  .key-display-row {
    display: flex;
    align-items: center;
    gap: 10px;
    flex-wrap: wrap;
  }

  .key-code-pill {
    background: var(--bg-ffffff);
    border: 2px solid var(--ln-0f172a);
    border-radius: 6px;
    padding: 8px 14px;
    display: flex;
    align-items: center;
    gap: 10px;
  }

  .key-label {
    font-size: 10px;
    font-weight: 800;
    color: var(--tx-64748b);
    letter-spacing: 0.5px;
  }

  .key-string {
    font-family: var(--font-mono, monospace);
    font-size: 18px;
    font-weight: 900;
    color: var(--tx-0f172a);
    letter-spacing: 1px;
  }

  .btn-copy-key {
    display: flex;
    align-items: center;
    gap: 6px;
    padding: 10px 16px;
    background: var(--bg-0f172a);
    color: var(--solid-ink);
    border: 2px solid var(--ln-0f172a);
    border-radius: 6px;
    font-size: 12px;
    font-weight: 800;
    cursor: pointer;
    box-shadow: 2px 2px 0px var(--sh-0f172a);
    transition: transform 0.1s ease;
  }

  .btn-copy-key:hover {
    transform: translateY(-1px);
  }

  .activation-features-list {
    display: flex;
    flex-direction: column;
    gap: 6px;
    padding-top: 6px;
    border-top: 1px dashed var(--ln-cbd5e1);
  }

  .feat-item {
    display: flex;
    align-items: center;
    gap: 8px;
    font-size: 12px;
    color: var(--tx-334155);
  }
  .key-pending { font-size: 13px; line-height: 1.4; }

  /* Paso 3 en celular y tablet: lista corta, sin el hueco del encabezado. */
  @media (max-width: 1024px) {
    .modules-group { gap: 8px; padding: 12px; }
    .group-header {
      justify-content: flex-start;
      align-items: flex-start;
      gap: 6px;
      padding-bottom: 8px;
    }
    .group-header-left {
      flex: 0 1 auto;
      width: 100%;
      align-items: flex-start;
    }
    .group-sub { margin: 2px 0 0; }
    .group-counter { align-self: flex-start; margin-top: 0; }
    .cards, .cards.compact-grid { gap: 6px !important; }
    .card.compact {
      min-height: 0;
      gap: 2px;
      padding: 8px 10px;
      box-shadow: 2px 2px 0 var(--sh-0f172a);
    }
    .card.compact .side-pill,
    .card.compact .card-desc { display: none; }
    .card-top {
      flex-wrap: nowrap;
      align-items: center;
      gap: 8px;
    }
    .card-title-group { gap: 0; }
    .card-title-group strong { font-size: 14px; line-height: 1.25; }
    .card.compact .price { font-size: 13px; white-space: nowrap; }
    .btn-detail-eye { width: 36px; height: 36px; }
    .card.compact .deps { margin-top: 2px; }
  }

  .cart-dock { display: none; }

  @media (max-width: 1100px) {
    .picker { padding-bottom: 92px; }
    .cart-dock {
      display: flex;
      align-items: center;
      justify-content: space-between;
      gap: 12px;
      position: fixed;
      z-index: 30;
      left: 12px;
      right: 12px;
      bottom: max(12px, env(safe-area-inset-bottom));
      padding: 12px 12px 12px 14px;
      background: var(--bg-0f172a);
      color: var(--solid-ink);
      border: 2px solid var(--ln-0f172a);
      border-radius: 8px;
      box-shadow: 4px 4px 0 var(--sh-rgba-15-23-42-0-35);
      transform: translateY(0);
      opacity: 1;
      transition: transform 0.28s ease, opacity 0.28s ease;
    }
    .cart-dock.away {
      transform: translateY(140%);
      opacity: 0;
      pointer-events: none;
    }
    .cart-dock-copy { display: flex; flex-direction: column; min-width: 0; gap: 1px; }
    .cart-dock-label {
      display: inline-flex;
      align-items: center;
      gap: 6px;
      font-size: 12px;
      color: var(--solid-ink-2);
    }
    .cart-dock-copy strong { font-size: 20px; letter-spacing: -0.03em; line-height: 1.1; }
    .cart-dock-when { font-size: 11px; color: var(--tx-94a3b8); }
    .cart-dock-go {
      flex: none;
      min-height: 44px;
      padding: 10px 16px;
      border: 0;
      border-radius: 6px;
      background: var(--bg-f8fafc);
      color: var(--tx-0f172a);
      font: inherit;
      font-weight: 800;
      cursor: pointer;
    }
    .cart-dock-go:disabled { opacity: 0.45; cursor: not-allowed; }
  }

  @media (max-width: 1100px) and (prefers-reduced-motion: reduce) {
    .cart-dock { transition: none; }
  }

  /* Botón "presionado" (estilo neo-brutalista): cada botón tiene una sombra dura y, al pasar el cursor,
     presionarlo o quedar elegido, se hunde justo esa distancia sobre su sombra. Va al final y con !important para
     reemplazar los efectos de elevación que tenía cada botón por separado. */
  /* Incluye las tarjetas de módulo, que son <div role="button">. */
  :is(button, [role='button']) { --press: 4px; }
  .btn-icon-counter, .btn-detail-eye, .pill-btn, .btn-close { --press: 2px; }
  :is(button:not(:disabled), [role='button']:not([aria-disabled='true'])) {
    box-shadow: var(--press) var(--press) 0 var(--press-c, var(--sh-0f172a)) !important;
    transition: translate 120ms ease, box-shadow 120ms ease, background-color 150ms, color 150ms, border-color 150ms !important;
  }
  /* Lo elegido (escala, giro, módulo, periodo, filtro) se queda hundido. */
  :is(button:not(:disabled), [role='button']:not([aria-disabled='true'])):is(:hover, :active, [aria-pressed='true'], .active) {
    transform: none !important;
    translate: var(--press) var(--press);
    box-shadow: none !important;
  }
  /* Las flechas del carrusel se centran con transform: se conserva al hundirlas. */
  .carousel-nav-btn:not(:disabled):hover,
  .carousel-nav-btn:not(:disabled):active { transform: translateY(-50%) !important; }
  @media (prefers-reduced-motion: reduce) {
    :is(button, [role='button']) { transition: none !important; }
  }
</style>
