<script lang="ts">
  import type { Role } from '../lib/types';

  // Manual de usuario del POS (D.21). Mismo contenido en la app de Windows y en el navegador;
  // se puede imprimir o guardar en PDF. Los textos repiten los nombres de los botones tal como
  // aparecen en pantalla: si cambia un botón, actualiza aquí también.
  let { role, terminal = false }: { role: Role; terminal?: boolean } = $props();

  const GESTION: Role[] = ['owner', 'admin'];
  const COBRO: Role[] = ['owner', 'admin', 'cajero'];

  type Seccion = {
    id: string;
    titulo: string;
    /** Roles que usan esta parte; sin roles, es para todos. */
    roles?: Role[];
    pasos?: string[];
    notas?: string[];
  };

  const secciones: Seccion[] = [
    {
      id: 'instalar',
      titulo: 'Instalar la caja en Windows',
      pasos: [
        'Abre el instalador «OmniServ POS_…_x64-setup.exe». No pide permisos de administrador.',
        'Si Windows muestra «Windows protegió su PC», toca «Más información» y luego «Ejecutar de todas formas».',
        'Al terminar, abre «OmniServ POS» desde el menú Inicio o el acceso directo del escritorio.',
        'También puedes usar el POS desde el navegador (Chrome o Edge) e instalarlo como app con el botón «Instalar» de la barra de direcciones.',
      ],
    },
    {
      id: 'entrar',
      titulo: 'Iniciar sesión',
      pasos: [
        'Escribe tu correo y tu contraseña y toca «Iniciar sesión».',
        'Si tu cuenta tiene verificación en dos pasos (suele ser obligatoria para dueños y administradores), te pide el código de 6 dígitos de tu app de autenticación (Google Authenticator, Microsoft Authenticator…). La primera vez muestra la clave para darla de alta.',
        'Para salir, toca «Cerrar sesión» abajo a la izquierda.',
      ],
      notas: ['Para iniciar sesión se necesita internet.'],
    },
    {
      id: 'terminal',
      titulo: 'Vincular esta computadora como caja',
      roles: GESTION,
      pasos: [
        'Entra a «Ajustes» y baja a «Dispositivos».',
        'Escribe un nombre (por ejemplo «Caja principal») y toca «Generar pairing». Aparece un código de 8 caracteres que dura 15 minutos.',
        'Sube a «Esta terminal», escribe ese código y toca «Vincular esta terminal».',
        'La sesión se cierra sola: vuelve a entrar. Desde ahí, «Esta terminal» dice «Vinculada».',
      ],
      notas: [
        'Hazlo una vez en cada computadora que cobra. Sin vincular, las ventas hechas sin internet no se pueden enviar.',
        'Para dar de baja una computadora perdida o vendida, toca «Desvincular» en «Dispositivos».',
      ],
    },
    {
      id: 'caja',
      titulo: 'Abrir y cerrar la caja',
      roles: COBRO,
      pasos: [
        'Al empezar el día toca «Abrir turno» y escribe el efectivo con el que arrancas (fondo inicial).',
        'Durante el día, «Cajón» abre el cajón de dinero y queda registrado.',
        'Al terminar toca «Cerrar turno», cuenta el efectivo real y escríbelo en «Efectivo en caja». El sistema lo compara con lo esperado.',
      ],
      notas: ['Sin turno abierto no se puede cobrar: la pantalla de cobro muestra «Caja cerrada».'],
    },
    {
      id: 'cobrar',
      titulo: 'Cobrar una venta',
      roles: COBRO,
      pasos: [
        'Entra a «Cobrar». Busca en «Buscar servicio o producto» o toca el producto en la cuadrícula.',
        'En el ticket de la derecha cambia la cantidad con + y −, o quita la línea con el bote.',
        'Si hay descuento, escríbelo en «Desc.%» de esa línea. No puede pasar el tope que puso el dueño.',
        'Elige el cliente (o deja «Mostrador») y toca «Efectivo», «Tarjeta» o «Transferencia».',
        'Al cobrar aparece el ticket; toca «Imprimir» si lo necesitas.',
      ],
      notas: ['El total de pantalla es una vista previa: el servidor recalcula precios e IVA al cobrar.'],
    },
    {
      id: 'transferencia',
      titulo: 'Cobro por transferencia con QR',
      roles: COBRO,
      pasos: [
        'Toca «Transferencia». Aparece el total y un código QR con la CLABE y el nombre del titular.',
        'El cliente escanea el QR con la cámara de su teléfono, o le dictas la CLABE; «Copiar CLABE» la copia.',
        'Si el negocio tiene varias cuentas, elige arriba cuál mostrar.',
        'Cuando veas el depósito en tu banco, toca «Ya recibí la transferencia». Si el cliente no paga, toca «Cancelar».',
      ],
      notas: ['Registra la venta solo cuando el depósito ya esté en tu cuenta.'],
    },
    {
      id: 'cuentas',
      titulo: 'Agregar o editar cuentas para transferencia',
      roles: GESTION,
      pasos: [
        'Entra a «Ajustes» → «Cobro por transferencia».',
        'Toca «+ Agregar cuenta» y escribe la CLABE (18 números) y, si quieres, el nombre del titular. Al completar la CLABE aparece su QR para revisarlo.',
        'Para cambiar una cuenta, edita sus datos; para borrarla, toca «Quitar cuenta».',
        'Toca «Guardar ajustes». Las cuentas aparecen en esta caja y en los teléfonos del negocio.',
      ],
      notas: ['Puedes tener hasta 10 cuentas.'],
    },
    {
      id: 'sin-internet',
      titulo: 'Si se va el internet',
      roles: COBRO,
      pasos: [
        'Con la sesión ya abierta, sigue cobrando: la venta se guarda en esta computadora y avisa «venta guardada en esta terminal».',
        'En «Cobrar» aparece el botón «Sync (n pendientes)».',
        'Cuando vuelva el internet, toca ese botón: dice «Sincronizadas n de n» y el botón desaparece.',
      ],
      notas: [
        'Necesitas la computadora vinculada (ver «Vincular esta computadora como caja»).',
        'No cierres sesión ni cierres la app mientras no haya internet: para volver a entrar se necesita conexión.',
        'Si el servidor rechaza una venta (por ejemplo, un descuento mayor al permitido), no se guarda: corrige el ticket y cobra de nuevo.',
      ],
    },
    {
      id: 'agenda',
      titulo: 'Agenda y citas',
      pasos: [
        'En «Agenda», «Nueva cita» pide cliente, servicio, profesional y hora de inicio; toca «Confirmar cita».',
        'En «Programadas», cada cita tiene «Confirmar», «Completar» y «Cancelar».',
      ],
    },
    {
      id: 'gestion',
      titulo: 'Clientes, inventario y reportes',
      roles: GESTION,
      pasos: [
        '«Clientes»: alta con nombre, teléfono y correo; «Editar» y «Historial» de compras y citas.',
        '«Inventario»: «Nuevo ítem de catálogo» agrega productos o servicios; +1 y −1 ajustan existencias; «Nuevo Proveedor» y «Nueva Orden de Compra» para reabastecer. Al marcar la orden como recibida, entra al stock.',
        '«Reportes»: ventas del día con «Ticket» para reimprimir y «Anular» (pide un motivo).',
        '«Hoy»: ventas, caja, citas y productos con poco stock de un vistazo.',
      ],
    },
    {
      id: 'ajustes',
      titulo: 'Usuarios y ajustes del negocio',
      roles: GESTION,
      pasos: [
        'En «Ajustes» → «Negocio» cambias nombre, RFC, razón social, zona horaria, moneda y el tope de descuento.',
        'En «Usuarios» das de alta empleados con nombre, correo, contraseña (8 caracteres o más) y rol: Cajero cobra; Administrador gestiona; Técnico y Solo agenda trabajan con citas.',
        '«PIN de la app» es el PIN con el que cada empleado entra en los teléfonos del negocio.',
      ],
    },
    {
      id: 'funciones',
      titulo: 'Agregar o quitar funciones (Más funciones)',
      roles: GESTION,
      pasos: [
        'Entra a «Más funciones». Arriba ves cuánto pagas al mes y abajo, en «En tu membresía», cada función con su precio.',
        'Para agregar una, márcala en «Agrega más funciones». Abajo aparece cuánto pasará a costar tu membresía; toca «Agregar a mi membresía».',
        'La función se activa cuando se confirma el pago; mientras tanto dice «Pendiente de pago». Puedes cancelar la solicitud.',
        'Para quitar una, toca «Quitar» y confirma: la sección deja de verse y la membresía baja ese precio.',
      ],
      notas: [
        'Solo el dueño puede agregar o quitar funciones; el administrador las ve.',
        'Quitar una función no borra sus datos: si la vuelves a agregar, siguen ahí.',
        'Los precios son mensuales y sin IVA.',
      ],
    },
    {
      id: 'problemas',
      titulo: 'Problemas comunes',
      notas: [
        '«Sin conexión: para iniciar sesión necesitas internet»: revisa el wifi o el cable y vuelve a intentar.',
        '«Abre un turno de caja primero»: toca «Abrir turno».',
        '«Sincronizadas 0 de n» con un error de dispositivo: la computadora no está vinculada o fue desvinculada. Vuelve a vincularla en «Ajustes».',
        'El ticket no imprime: revisa que la impresora esté encendida y elegida como predeterminada en Windows.',
        'Olvidaste la contraseña: pide al dueño que te dé una nueva en «Usuarios».',
      ],
    },
  ];

  const nombres: Record<Role, string> = {
    owner: 'Dueño',
    admin: 'Administrador',
    cajero: 'Cajero',
    tecnico: 'Técnico',
    solo_agenda: 'Solo agenda',
  };

  let todo = $state(false);
  const visibles = $derived(secciones.filter((s) => todo || !s.roles || s.roles.includes(role)));
  const paraQuien = (s: Seccion) =>
    !s.roles ? '' : s.roles.length === 2 ? 'Dueño y administrador' : s.roles.map((r) => nombres[r]).join(', ');
</script>

<div class="page">
<div class="manual">
  <div class="intro">
    <div>
      <h3>Manual de usuario</h3>
      <p class="muted">
        Guía de OmniServ POS {terminal ? 'en esta computadora' : 'en el navegador'}. Ves las partes de tu rol
        ({nombres[role]}).
      </p>
    </div>
    <div class="acciones no-print">
      <label class="todo"><input type="checkbox" bind:checked={todo} /> Ver todas las secciones</label>
      <button type="button" class="btn-outline" onclick={() => window.print()}>Imprimir o guardar en PDF</button>
    </div>
  </div>

  <nav class="indice no-print" aria-label="Contenido del manual">
    {#each visibles as s, i (s.id)}
      <a href="#ayuda-{s.id}">{i + 1}. {s.titulo}</a>
    {/each}
  </nav>

  {#each visibles as s, i (s.id)}
    <section id="ayuda-{s.id}">
      <h4>{i + 1}. {s.titulo}</h4>
      {#if paraQuien(s)}<p class="rol">{paraQuien(s)}</p>{/if}
      {#if s.pasos}
        <ol>
          {#each s.pasos as p (p)}<li>{p}</li>{/each}
        </ol>
      {/if}
      {#if s.notas}
        <ul class="notas">
          {#each s.notas as n (n)}<li>{n}</li>{/each}
        </ul>
      {/if}
    </section>
  {/each}
</div>
</div>

<style>
  .manual { max-width: 820px; display: flex; flex-direction: column; gap: 14px; }
  .intro { display: flex; justify-content: space-between; align-items: flex-start; gap: 16px; flex-wrap: wrap; }
  .intro h3 { margin: 0 0 4px; }
  .muted { color: var(--text-muted); margin: 0; }
  .acciones { display: flex; align-items: center; gap: 12px; flex-wrap: wrap; }
  .todo { display: flex; align-items: center; gap: 6px; font-size: 0.9rem; color: var(--text-secondary); }
  .indice { display: grid; grid-template-columns: repeat(auto-fill, minmax(240px, 1fr)); gap: 4px 16px; padding: 12px 14px; border: 1px solid var(--divider-line); border-radius: var(--radius-sm); }
  .indice a { color: var(--text-main); text-decoration: none; font-size: 0.92rem; padding: 3px 0; }
  .indice a:hover { text-decoration: underline; }
  section { border: 1px solid var(--divider-line); border-radius: var(--radius-sm); padding: 14px 18px; scroll-margin-top: 12px; break-inside: avoid; }
  h4 { margin: 0; font-size: 1.05rem; }
  .rol { margin: 4px 0 0; font-size: 0.8rem; color: var(--text-muted); text-transform: uppercase; letter-spacing: 0.04em; }
  ol, ul { margin: 10px 0 0; padding-left: 22px; display: grid; gap: 6px; line-height: 1.45; }
  .notas { color: var(--text-secondary); font-size: 0.93rem; }

  /* Al imprimir: solo el manual, sin la barra lateral ni el encabezado de la app. */
  @media print {
    .no-print { display: none !important; }
    :global(.shell:has(.manual) > aside),
    :global(.shell:has(.manual) main > header) { display: none !important; }
    :global(.shell:has(.manual)),
    :global(.shell:has(.manual) main),
    :global(.page:has(> .manual)) { display: block !important; height: auto !important; overflow: visible !important; padding: 0 !important; }
    section { border-color: #bbb; }
  }
</style>
