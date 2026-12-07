<script lang="ts">
  // Ajustes → Notificaciones (PWA.7, C10): activar los avisos en este navegador, mandar una
  // prueba y desactivarlos. Si el permiso está negado, se explica cómo volver a darlo.
  import { onMount } from 'svelte';
  import { Bell, BellOff } from 'lucide-svelte';
  import { estadoPush, activarPush, desactivarPush, probarPush, type EstadoPush } from './push';

  let estado = $state<EstadoPush | 'cargando'>('cargando');
  let ocupado = $state(false);
  let msg = $state('');
  let error = $state('');

  onMount(async () => {
    estado = await estadoPush();
  });

  async function hacer(fn: () => Promise<void>) {
    ocupado = true;
    msg = '';
    error = '';
    try {
      await fn();
    } catch (err) {
      error = err instanceof Error ? err.message : 'No se pudo completar';
    } finally {
      ocupado = false;
    }
  }

  const activar = () =>
    hacer(async () => {
      estado = await activarPush();
      if (estado === 'activo') msg = 'Listo: este navegador recibirá los avisos de tu negocio.';
    });
  const desactivar = () => hacer(async () => { estado = await desactivarPush(); });
  const probar = () =>
    hacer(async () => {
      const n = await probarPush();
      msg = n > 0 ? 'Enviamos una notificación de prueba.' : 'No se pudo entregar; vuelve a activar las notificaciones.';
    });
</script>

<h3>Notificaciones</h3>
<p class="muted small">Avisos en este navegador o en la app instalada, aunque esté cerrada: por ejemplo, cuando un cliente te escribe desde tu sitio.</p>
{#if estado === 'cargando'}
  <p class="muted small">Revisando…</p>
{:else if estado === 'no-soportado'}
  <p class="muted small">Este navegador no recibe notificaciones. En iPhone, primero instala la app (Compartir → Agregar a inicio).</p>
{:else if estado === 'negado'}
  <p class="small"><BellOff size={14} /> Las notificaciones están bloqueadas para este sitio. Actívalas en el candado de la barra de direcciones (Permisos → Notificaciones) y vuelve a intentar.</p>
{:else if estado === 'inactivo'}
  <button class="btn-solid" type="button" disabled={ocupado} onclick={activar}><Bell size={15} /> Activar notificaciones</button>
{:else}
  <div class="inline">
    <button class="btn-solid" type="button" disabled={ocupado} onclick={probar}>Enviar prueba</button>
    <button class="btn-outline" type="button" disabled={ocupado} onclick={desactivar}>Desactivar</button>
  </div>
{/if}
{#if msg}<p class="small">{msg}</p>{/if}
{#if error}<p class="error-text">{error}</p>{/if}
