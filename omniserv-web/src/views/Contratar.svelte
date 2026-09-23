<script lang="ts">
  import { Sparkles } from 'lucide-svelte';
  import { money } from '../lib/format';
  import {
    CUSTOM_PLAN_ID,
    offerings,
    verticals,
    offeringById,
    verticalById,
    requirementNames,
    toggleService,
    selectionForVertical,
    buildQuote,
    templatesForPayment,
    simulatePayment,
    paymentWithinLimits,
    clampHolder,
    clampCard,
    clampExp,
    clampCvv,
    TEST_PAYMENT,
    HOLDER_MAX,
    type Billing,
    type OfferingStatus,
    type Template,
  } from '../lib/offerings';

  let { onBack }: { onBack: () => void } = $props();

  type Step = 'build' | 'pay' | 'done';

  let verticalId = $state<string | null>(null);
  let selected = $state<string[]>([]);
  let billing = $state<Billing>('monthly');
  let step = $state<Step>('build');
  let planName = $state('');
  let businessName = $state('');
  let sells = $state('');
  let storefrontNote = $state('');
  let formError = $state('');
  let holder = $state('');
  let cardNumber = $state('');
  let exp = $state('');
  let cvv = $state('');
  let payError = $state('');
  let paying = $state(false);
  let reference = $state('');

  const quote = $derived(buildQuote(selected, verticalId, billing));
  const vertical = $derived(verticalId && verticalId !== CUSTOM_PLAN_ID ? verticalById(verticalId) : undefined);
  const custom = $derived(verticalId === CUSTOM_PLAN_ID);
  const negocio = offerings.filter((item) => item.side === 'negocio');
  const consumidor = offerings.filter((item) => item.side === 'consumidor');
  const pesos = (cents: number) => cents / 100;
  const customBlurb = $derived(
    [[businessName.trim(), sells.trim()].filter(Boolean).join(' · '), storefrontNote.trim()]
      .filter(Boolean)
      .join('. '),
  );
  const planTitle = $derived(
    custom ? (planName.trim() || 'Plan personalizado') : (vertical?.name ?? 'Cuenta del negocio'),
  );
  const unlocked = $derived(
    templatesForPayment(selected, custom ? { name: planName, summary: customBlurb } : null),
  );
  const negocioTemplates = $derived(unlocked.filter((item) => item.side === 'negocio'));
  const consumidorTemplates = $derived(unlocked.filter((item) => item.side === 'consumidor'));
  const cardPreview = $derived(cardNumber || '···· ···· ···· ····');
  const payReady = $derived(paymentWithinLimits({ holder, number: cardNumber, exp, cvv }));

  function keepField(e: Event, next: string) {
    const el = e.currentTarget as HTMLInputElement;
    if (el.value !== next) el.value = next;
  }

  function onHolder(e: Event) {
    holder = clampHolder((e.currentTarget as HTMLInputElement).value);
    keepField(e, holder);
  }

  function onCard(e: Event) {
    cardNumber = clampCard((e.currentTarget as HTMLInputElement).value);
    keepField(e, cardNumber);
  }

  function onExp(e: Event) {
    exp = clampExp((e.currentTarget as HTMLInputElement).value);
    keepField(e, exp);
  }

  function onCvv(e: Event) {
    cvv = clampCvv((e.currentTarget as HTMLInputElement).value);
    keepField(e, cvv);
  }

  function fillTestPayment() {
    holder = TEST_PAYMENT.holder;
    cardNumber = TEST_PAYMENT.number;
    exp = TEST_PAYMENT.exp;
    cvv = TEST_PAYMENT.cvv;
    payError = '';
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
    if (step !== 'build') step = 'build';
    formError = '';
  }

  function goToPay() {
    if (custom && planName.trim().length < 2) {
      formError = 'Ponle un nombre al plan personalizado.';
      return;
    }
    formError = '';
    payError = '';
    step = 'pay';
  }

  async function onPay(e: Event) {
    e.preventDefault();
    if (paying) return;
    const result = simulatePayment({ holder, number: cardNumber, exp, cvv });
    if (!result.ok) {
      payError = result.message;
      return;
    }
    payError = '';
    paying = true;
    await new Promise((resolve) => setTimeout(resolve, 600));
    reference = `TEST-${crypto.randomUUID().slice(0, 8).toUpperCase()}`;
    paying = false;
    step = 'done';
  }

  function editAgain() {
    step = 'build';
    payError = '';
    reference = '';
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
    holder = '';
    cardNumber = '';
    exp = '';
    cvv = '';
    payError = '';
    reference = '';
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

<div class="plan">
  <header class="plan-head">
    <div class="brand">
      <div class="logo"><Sparkles size={16} color="#fff" /></div>
      <div>
        <h1>Arma tu plan</h1>
        <p>Cada servicio que marques se suma al total.</p>
      </div>
    </div>
    <button type="button" class="btn-outline" onclick={onBack}>Volver al acceso</button>
  </header>

  {#if step === 'done'}
    <section class="done">
      <p class="status-pill success">Pago de prueba aprobado</p>
      <h2>{planTitle}</h2>
      {#if custom && (businessName.trim() || sells.trim())}
        <p class="muted">{[businessName.trim(), sells.trim()].filter(Boolean).join(' · ')}</p>
      {/if}
      <p class="ref">Referencia <span class="money">{reference}</span> · {money(pesos(quote.dueCents))}</p>
      <p class="note">Simulación local. No hubo cargo ni alta del negocio. El cobro real, cuando exista, redirige a Mercado Libre.</p>

      <h2 class="block-title">Plantillas de este pago</h2>
      <p class="muted">Entran las plantillas cuyos servicios están cubiertos por lo que acabas de simular.</p>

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
            <span>Cuenta del negocio</span>
            <span class="money">{money(pesos(quote.baseCents))}</span>
          </li>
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

      <form class="pay-card" onsubmit={onPay} oninput={() => (payError = '')}>
        <h2>Pago de prueba</h2>
        <p class="note">No se cobra. Más adelante este paso redirige a Mercado Libre. El titular admite 40 caracteres, la tarjeta 16 dígitos, la vigencia MM/AA y el código 3 dígitos. Para ver un rechazo usa 4000 0000 0000 0002.</p>
        <button type="button" class="btn-outline continue" onclick={fillTestPayment}>Rellenar datos de prueba</button>
        <div class="fake-card" aria-hidden="true">
          <span>Simulación</span>
          <strong class="money">{cardPreview}</strong>
          <span>{holder.trim() || 'Titular'} · {exp.trim() || 'MM/AA'}</span>
        </div>
        <label for="pay-holder">Titular</label>
        <input id="pay-holder" value={holder} oninput={onHolder} autocomplete="off" maxlength={HOLDER_MAX} required />
        <label for="pay-number">Número de prueba</label>
        <input id="pay-number" value={cardNumber} oninput={onCard} inputmode="numeric" autocomplete="off" maxlength="19" required />
        <div class="row2">
          <div>
            <label for="pay-exp">Vigencia</label>
            <input id="pay-exp" value={exp} oninput={onExp} placeholder="MM/AA" autocomplete="off" maxlength="5" required />
          </div>
          <div>
            <label for="pay-cvv">Código</label>
            <input id="pay-cvv" value={cvv} oninput={onCvv} inputmode="numeric" autocomplete="off" maxlength="3" required />
          </div>
        </div>
        {#if payError}<p class="pay-error">{payError}</p>{/if}
        <button class="btn-solid continue" type="submit" disabled={paying || !payReady}>{paying ? 'Simulando el pago…' : 'Simular pago'}</button>
        <button type="button" class="btn-outline continue" onclick={editAgain}>Volver a editar</button>
      </form>
    </div>
  {:else}
    <div class="layout">
      <div class="picker">
        <section>
          <h2>Giro</h2>
          <div class="giros">
            <button
              type="button"
              class="giro"
              class:on={custom}
              aria-pressed={custom}
              onclick={pickCustom}
            >
              <strong>Personalizado</strong>
              <span>Tú le pones nombre y eliges cada servicio.</span>
            </button>
            {#each verticals as item (item.id)}
              <button
                type="button"
                class="giro"
                class:on={verticalId === item.id}
                aria-pressed={verticalId === item.id}
                onclick={() => pickVertical(item.id)}
              >
                <strong>{item.name}</strong>
                <span>{item.blurb}</span>
              </button>
            {/each}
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

        <section>
          <h2>Para tu negocio</h2>
          <div class="cards">
            {#each negocio as item (item.id)}
              {@render card(item.id)}
            {/each}
          </div>
        </section>

        <section>
          <h2>Para tus clientes</h2>
          <p class="muted group-note">Quien compra en el negocio, no quien opera la caja.</p>
          <div class="cards">
            {#each consumidor as item (item.id)}
              {@render card(item.id)}
            {/each}
          </div>
        </section>
      </div>

      <aside class="quote">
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
          <li>
            <div>
              <span>Cuenta del negocio</span>
              <small>2 usuarios y 1 sucursal</small>
            </div>
            <span class="money">{money(pesos(quote.baseCents))}</span>
          </li>
          {#each quote.lines as line (line.id)}
            <li>
              <div>
                <span>{line.name}</span>
                {#if line.inPackage}<small>Del paquete</small>{/if}
              </div>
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
        {#if billing === 'annual'}
          <p class="equiv">Equivale a {money(pesos(quote.annualTotalCents) / 12)} al mes.</p>
        {/if}
        {#if formError}<p class="pay-error">{formError}</p>{/if}
        <button type="button" class="btn-solid continue" onclick={goToPay}>Continuar al pago</button>
      </aside>
    </div>
  {/if}
</div>

{#snippet card(id: string)}
  {@const item = offeringById(id)}
  {@const on = selected.includes(id)}
  {@const deps = requirementNames(id)}
  <button type="button" class="card" class:on aria-pressed={on} onclick={() => toggle(id)}>
    <span class="card-top">
      <strong>{item.name}</strong>
      <span class="status-pill {statusClass(item.status)}">{statusLabel(item.status)}</span>
    </span>
    <span class="summary">{item.summary}</span>
    <span class="includes">{item.includes}</span>
    {#if deps.length}
      <span class="deps">Al marcarlo se activa: {deps.join(', ')}.</span>
    {/if}
    <span class="price money">+{money(pesos(item.monthlyCents))}<small> / mes</small></span>
  </button>
{/snippet}

{#snippet templateCard(item: Template)}
  <article class="tpl">
    <strong>{item.name}</strong>
    <span>{item.summary}</span>
  </article>
{/snippet}

<style>
  .plan {
    max-width: 1240px;
    margin: 0 auto;
    padding: 32px 24px 60px;
    font-family: var(--font-sans, 'Plus Jakarta Sans', sans-serif);
    color: #0f172a;
  }
  .plan-head {
    display: flex;
    align-items: center;
    justify-content: space-between;
    padding-bottom: 24px;
    border-bottom: 2px solid #0f172a;
    margin-bottom: 28px;
    gap: 16px;
    flex-wrap: wrap;
  }
  .brand {
    display: flex;
    align-items: center;
    gap: 14px;
  }
  .logo {
    width: 42px;
    height: 42px;
    background: #0f172a;
    border-radius: 2px;
    border: 2px solid #0f172a;
    box-shadow: 2px 2px 0px #0f172a;
    display: flex;
    align-items: center;
    justify-content: center;
    flex: none;
  }
  h1 { font-size: 24px; font-weight: 800; letter-spacing: -0.5px; }
  h2 { font-size: 17px; font-weight: 800; margin-bottom: 12px; color: #0f172a; letter-spacing: -0.3px; }
  h3 { font-size: 14px; font-weight: 800; margin: 20px 0 10px; text-transform: uppercase; letter-spacing: 0.05em; color: #475569; }
  .brand p, .period-note, .equiv, .note, .group-note { color: #64748b; font-size: 13px; line-height: 1.4; }
  
  .layout, .pay-layout {
    display: grid;
    grid-template-columns: minmax(0, 1fr) 340px;
    gap: 28px;
    align-items: start;
  }
  .picker { display: flex; flex-direction: column; gap: 28px; }
  .giros, .cards, .tpls { display: grid; gap: 14px; }
  .giros, .tpls { grid-template-columns: repeat(auto-fill, minmax(200px, 1fr)); }
  .cards { grid-template-columns: repeat(auto-fill, minmax(280px, 1fr)); }
  
  .giro, .card, .tpl {
    text-align: left;
    background: #ffffff;
    border: 2px solid #0f172a;
    border-radius: 2px;
    padding: 16px;
    color: #0f172a;
    box-shadow: 4px 4px 0px #0f172a;
    transition: transform 0.15s ease, box-shadow 0.15s ease;
  }
  .giro:hover, .card:hover:not(.on), .tpl:hover {
    transform: translateY(-2px);
    box-shadow: 6px 6px 0px #0f172a;
  }
  .giro, .tpl { display: flex; flex-direction: column; gap: 6px; }
  .giro span, .tpl span, .includes, .deps, .card .summary { font-size: 12.5px; color: #475569; line-height: 1.35; }
  
  .giro.on, .card.on {
    background: #0f172a;
    border-color: #0f172a;
    color: #ffffff;
    box-shadow: 4px 4px 0px #0f172a;
  }
  .giro.on strong, .card.on strong { color: #ffffff; }
  .giro.on span, .card.on .summary, .card.on .includes, .card.on .deps { color: #cbd5e1; }
  
  .card { display: flex; flex-direction: column; gap: 8px; min-height: 160px; }
  .card-top { display: flex; justify-content: space-between; gap: 8px; align-items: flex-start; }
  .card-top strong, .giro strong, .tpl strong { font-size: 15px; font-weight: 800; }
  
  .card.on .status-pill {
    background: rgba(255, 255, 255, 0.15);
    color: #ffffff;
    border-color: rgba(255, 255, 255, 0.3);
  }
  .price { margin-top: auto; font-size: 16px; font-weight: 800; font-family: var(--font-mono, monospace); }
  .price small { font-family: var(--font-sans); font-weight: 600; color: #64748b; font-size: 12px; }
  .card.on .price small { color: #94a3b8; }
  .included { margin-top: 12px; font-size: 13px; color: #334155; line-height: 1.4; padding: 10px 14px; background: #f1f5f9; border-left: 3px solid #0f172a; }
  
  .custom {
    margin-top: 14px;
    display: flex;
    flex-direction: column;
    gap: 8px;
    max-width: 540px;
    background: #f8fafc;
    border: 2px solid #0f172a;
    padding: 16px;
    border-radius: 2px;
  }
  .custom label, .pay-card label { font-size: 11.5px; font-weight: 700; color: #0f172a; margin-top: 6px; text-transform: uppercase; letter-spacing: 0.04em; }
  .custom input, .custom textarea, .pay-card input {
    border: 2px solid #0f172a;
    border-radius: 2px;
    padding: 10px 12px;
    font-size: 13.5px;
    background: #fff;
    box-shadow: none;
  }
  .custom textarea { min-height: 64px; resize: vertical; }
  
  .quote, .pay-card, .summary, .done {
    background: #ffffff;
    border: 2px solid #0f172a;
    border-radius: 2px;
    padding: 20px;
    box-shadow: 6px 6px 0px #0f172a;
  }
  .quote { position: sticky; top: 24px; }
  .quote ul { max-height: 320px; overflow: auto; margin: 12px 0; }
  
  .period { display: grid; grid-template-columns: 1fr 1fr; gap: 8px; }
  .period button {
    border: 2px solid #0f172a;
    padding: 10px;
    font-weight: 800;
    font-size: 13px;
    border-radius: 2px;
    background: #fff;
    box-shadow: 2px 2px 0px #0f172a;
  }
  .period button.on {
    background: #0f172a;
    color: #fff;
  }
  .period-note { margin: 10px 0 14px; }
  .plan-label { font-size: 14px; font-weight: 800; margin-bottom: 10px; color: #0f172a; }
  
  ul { list-style: none; display: flex; flex-direction: column; }
  li, .row {
    display: flex;
    justify-content: space-between;
    gap: 12px;
    padding: 10px 0;
    border-bottom: 1px dashed #cbd5e1;
    font-size: 13.5px;
  }
  li div { display: flex; flex-direction: column; gap: 2px; }
  small { color: #64748b; font-size: 11.5px; }
  .discount { color: #047857; font-weight: 700; }
  .due {
    display: flex;
    justify-content: space-between;
    align-items: baseline;
    margin-top: 16px;
    padding-top: 14px;
    border-top: 2px solid #0f172a;
    font-size: 14px;
    font-weight: 700;
  }
  .due strong { font-size: 26px; font-family: var(--font-mono, monospace); letter-spacing: -0.5px; color: #0f172a; }
  
  .btn-solid {
    background: #0f172a;
    color: #fff;
    border: 2px solid #0f172a;
    border-radius: 2px;
    padding: 12px 18px;
    font-weight: 800;
    font-size: 14px;
    box-shadow: 3px 3px 0px #0f172a;
    cursor: pointer;
  }
  .btn-solid:hover:not(:disabled) {
    transform: translate(-1px, -1px);
    box-shadow: 4px 4px 0px #0f172a;
  }
  .btn-outline {
    background: #fff;
    color: #0f172a;
    border: 2px solid #0f172a;
    border-radius: 2px;
    padding: 10px 16px;
    font-weight: 700;
    font-size: 13.5px;
    box-shadow: 2px 2px 0px #0f172a;
    cursor: pointer;
  }
  .btn-outline:hover {
    background: #f8fafc;
  }
  
  .continue { width: 100%; margin-top: 14px; padding: 13px; font-size: 15px; }
  .continue:disabled { opacity: 0.7; cursor: wait; }
  .pay-error { color: #ef4444; font-size: 13px; margin-top: 8px; font-weight: 600; }
  
  .fake-card {
    margin: 12px 0 8px;
    background: #0f172a;
    color: #fff;
    border: 2px solid #0f172a;
    border-radius: 4px;
    padding: 18px;
    display: flex;
    flex-direction: column;
    gap: 12px;
    min-height: 118px;
    box-shadow: 4px 4px 0px rgba(15, 23, 42, 0.3);
  }
  .fake-card span { font-size: 11px; letter-spacing: 0.08em; text-transform: uppercase; color: #94a3b8; font-weight: 600; }
  .fake-card strong { font-size: 18px; letter-spacing: 0.08em; font-family: var(--font-mono, monospace); }
  .row2 { display: grid; grid-template-columns: 1fr 1fr; gap: 12px; }
  
  .done { max-width: 920px; padding: 32px; }
  .done h2 { font-size: 26px; margin-top: 14px; font-weight: 800; letter-spacing: -0.5px; }
  .block-title { margin-top: 28px; }
  .ref { margin: 10px 0; font-size: 14px; }
  .empty-line { font-size: 13.5px; color: #64748b; padding: 12px; background: #f8fafc; border: 1px dashed #cbd5e1; border-radius: 2px; }
  .summary-acts { display: flex; gap: 12px; margin-top: 24px; }
  .equiv { margin-top: 4px; }

  @media (max-width: 980px) {
    .plan { padding: 20px 16px 40px; }
    .layout, .pay-layout, .cards { grid-template-columns: 1fr; }
    .plan-head { align-items: flex-start; }
    .quote { position: static; }
    .summary-acts { flex-direction: column; }
  }
</style>
