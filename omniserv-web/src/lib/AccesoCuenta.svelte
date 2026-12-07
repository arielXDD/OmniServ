<script lang="ts">
  // Acceso a "Mi cuenta" (cuenta del sitio, distinta de la cuenta del negocio):
  //   - Entrar: correo + contraseña.
  //   - Crear cuenta: nombre, correo y contraseña; se confirma el correo con un código de 6 dígitos.
  //   - Olvidé mi contraseña: correo + contraseña nueva; se confirma con un código.
  // Las cuentas creadas antes (solo con código) usan "Olvidé mi contraseña" para ponerle una.
  import { tick } from 'svelte';
  import { sesion, type Profile } from './sesion.svelte';

  let {
    modoInicial = 'entrar',
    textoEntrar = 'Entrar',
    onEntrar,
  }: {
    modoInicial?: 'entrar' | 'registro';
    textoEntrar?: string;
    onEntrar?: (p: Profile) => void;
  } = $props();

  let modo = $state<'entrar' | 'registro' | 'olvido' | 'codigo'>('entrar');
  // Solo el modo con el que abre; después lo cambia la persona.
  $effect.pre(() => { if (modoInicial === 'registro') modo = 'registro'; });
  let email = $state('');
  let nombre = $state('');
  let clave = $state('');
  let clave2 = $state('');
  let codigo = $state('');
  let devCode = $state('');
  let error = $state('');
  let aviso = $state('');
  let busy = $state(false);
  let codeInput = $state<HTMLInputElement | null>(null);

  async function cuenta<T>(path: string, body: unknown): Promise<{ status: number; data: T }> {
    const res = await fetch('/api/v1/cuenta' + path, {
      method: 'POST',
      credentials: 'same-origin',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(body),
    });
    let data: any = null;
    try { data = await res.json(); } catch { /* sin cuerpo */ }
    if (!res.ok) throw new Error(data?.message || 'No se pudo completar. Intenta de nuevo.');
    return { status: res.status, data };
  }

  function entro(p: Profile) {
    sesion.profile = p;
    sesion.checked = true;
    clave = clave2 = codigo = devCode = '';
    onEntrar?.(p);
  }

  function cambiar(m: typeof modo) {
    modo = m;
    error = '';
    aviso = '';
    codigo = '';
  }

  async function entrar(e: Event) {
    e.preventDefault();
    if (busy) return;
    error = '';
    busy = true;
    try {
      const r = await cuenta<Profile>('/login', { email: email.trim(), password: clave });
      entro(r.data);
    } catch (err) {
      error = err instanceof Error ? err.message : 'No se pudo entrar.';
    } finally {
      busy = false;
    }
  }

  // Registro y "olvidé mi contraseña": la contraseña viaja con la petición del código y se
  // aplica al confirmar el código (así se comprueba que el correo es suyo).
  async function pedirCodigo(e?: Event) {
    e?.preventDefault();
    if (busy) return;
    error = '';
    if (clave.length < 8) { error = 'La contraseña debe tener al menos 8 caracteres.'; return; }
    if (clave !== clave2) { error = 'Las dos contraseñas no coinciden.'; return; }
    busy = true;
    try {
      const r = await cuenta<{ dev_code?: string }>('/codigo', { email: email.trim(), name: nombre.trim(), password: clave });
      devCode = r.data?.dev_code ?? '';
      aviso = `Te enviamos un código a ${email.trim()} para confirmar tu correo. Vence en 10 minutos.`;
      modo = 'codigo';
      await tick();
      codeInput?.focus();
    } catch (err) {
      error = err instanceof Error ? err.message : 'No se pudo enviar el código.';
    } finally {
      busy = false;
    }
  }

  async function confirmar(e: Event) {
    e.preventDefault();
    if (busy) return;
    error = '';
    busy = true;
    try {
      const r = await cuenta<Profile>('/entrar', { email: email.trim(), code: codigo.trim() });
      entro(r.data);
    } catch (err) {
      error = err instanceof Error ? err.message : 'El código no es válido.';
      codigo = '';
    } finally {
      busy = false;
    }
  }
</script>

<div class="acceso">
  {#if modo === 'entrar'}
    <form onsubmit={entrar}>
      <label for="ac-email">Correo de tu cuenta</label>
      <input id="ac-email" type="email" bind:value={email} autocomplete="email" required maxlength="120" />
      <label for="ac-pass">Contraseña</label>
      <input id="ac-pass" type="password" bind:value={clave} autocomplete="current-password" required maxlength="72" />
      {#if error}<p class="err" role="alert">{error}</p>{/if}
      <button class="btn-solid" type="submit" disabled={busy}>{busy ? 'Entrando…' : textoEntrar}</button>
    </form>
    <div class="links">
      <button type="button" class="link" onclick={() => cambiar('registro')}>¿No tienes cuenta? Créala aquí</button>
      <button type="button" class="link" onclick={() => cambiar('olvido')}>Olvidé mi contraseña</button>
    </div>
  {:else if modo === 'registro' || modo === 'olvido'}
    <form onsubmit={pedirCodigo}>
      {#if modo === 'registro'}
        <label for="ac-name">Tu nombre</label>
        <input id="ac-name" bind:value={nombre} autocomplete="name" required minlength="2" maxlength="80" />
      {/if}
      <label for="ac-email">Correo</label>
      <input id="ac-email" type="email" bind:value={email} autocomplete="email" required maxlength="120" />
      <label for="ac-pass">{modo === 'registro' ? 'Crea una contraseña' : 'Contraseña nueva'}</label>
      <input id="ac-pass" type="password" bind:value={clave} autocomplete="new-password" required minlength="8" maxlength="72" />
      <label for="ac-pass2">Repite la contraseña</label>
      <input id="ac-pass2" type="password" bind:value={clave2} autocomplete="new-password" required minlength="8" maxlength="72" />
      <p class="hint">Al menos 8 caracteres. Te mandamos un código para confirmar tu correo.</p>
      {#if error}<p class="err" role="alert">{error}</p>{/if}
      <button class="btn-solid" type="submit" disabled={busy}>
        {busy ? 'Enviando…' : modo === 'registro' ? 'Crear mi cuenta' : 'Cambiar mi contraseña'}
      </button>
    </form>
    <div class="links">
      <button type="button" class="link" onclick={() => cambiar('entrar')}>Ya tengo cuenta: entrar</button>
    </div>
  {:else}
    <form onsubmit={confirmar}>
      {#if aviso}<p class="ok" role="status">{aviso}</p>{/if}
      {#if devCode}<p class="dev">Modo de prueba (sin correo configurado): tu código es <strong>{devCode}</strong></p>{/if}
      <label for="ac-code">Código de 6 dígitos</label>
      <input id="ac-code" class="code" bind:this={codeInput} bind:value={codigo} inputmode="numeric"
        autocomplete="one-time-code" pattern={'[0-9]{6}'} maxlength="6" required />
      {#if error}<p class="err" role="alert">{error}</p>{/if}
      <button class="btn-solid" type="submit" disabled={busy || codigo.trim().length !== 6}>{busy ? 'Confirmando…' : 'Confirmar y entrar'}</button>
    </form>
    <div class="links">
      <button type="button" class="link" onclick={() => pedirCodigo()} disabled={busy}>Enviar otro código</button>
      <button type="button" class="link" onclick={() => cambiar('entrar')}>Volver</button>
    </div>
  {/if}
</div>

<style>
  .acceso form { display: grid; gap: 6px; margin-top: 14px; }
  .acceso label { font-size: 12px; font-weight: 800; text-transform: uppercase; letter-spacing: 0.05em; color: var(--ink-2); margin-top: 6px; }
  .acceso input { font: inherit; font-size: 15px; padding: 11px 12px; border: 1px solid var(--line-2, var(--line)); border-radius: 10px; background: var(--surface); color: var(--ink); }
  .acceso input:focus-visible { outline: 2px solid var(--accent); outline-offset: 1px; }
  .acceso input.code { font-family: var(--font-mono, monospace); font-size: 24px; letter-spacing: 0.4em; text-align: center; }
  .acceso :global(.btn-solid) { margin-top: 12px; display: inline-flex; align-items: center; justify-content: center; }
  .hint { font-size: 12px; color: var(--ink-3); margin: 2px 0 0; }
  .err { color: #b42318; font-weight: 600; font-size: 13px; margin: 4px 0 0; }
  .ok { color: #067647; font-weight: 600; font-size: 13px; margin: 4px 0 0; }
  .dev { font-size: 13px; padding: 8px 10px; border-radius: 8px; background: var(--hover, #f1f5f9); margin: 4px 0 0; }
  .links { display: flex; flex-wrap: wrap; gap: 4px 16px; margin-top: 12px; }
  .link { background: none; border: 0; padding: 0; font: inherit; font-size: 13px; color: var(--accent); text-decoration: underline; cursor: pointer; }
</style>
