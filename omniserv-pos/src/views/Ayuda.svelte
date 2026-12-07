<script lang="ts">
  import type { Role } from '../lib/types';

  // Manual de usuario del POS (D.21; flujo de clave y PIN en D.39). Mismo contenido en la app de Windows y en el navegador;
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
      id: 'contratar',
      titulo: 'Contratar tu plan y recibir tu clave',
      roles: ['owner'],
      pasos: [
        'En el sitio de OmniServ toca «Arma tu plan». Antes de ver los planes entras a tu cuenta del sitio («Mi cuenta») con tu correo y tu contraseña; si no tienes, toca «¿No tienes cuenta? Créala aquí»: nombre, correo y contraseña, y confirmas tu correo con un código de 6 dígitos.',
        'Elige el tamaño y las funciones de tu plan y toca «Continuar al pago».',
        'Crea la cuenta de tu negocio: correo del negocio (puede ser el mismo u otro), tu nombre, el nombre del negocio y una contraseña (dos veces). Paga.',
        'Al terminar ves tu clave de activación (OMNI-XXXX-XXXX-XXXX). Guárdala: con ella arrancas el punto de venta en cada computadora y teléfono.',
      ],
      notas: [
        'Son dos cuentas distintas: la cuenta del sitio («Mi cuenta», donde ves tus planes, descargas y claves) y la cuenta del negocio (con la que entras como dueño al punto de venta).',
        'Si pierdes la clave, entra a «Mi cuenta» y toca «Generar una clave nueva». La anterior deja de servir; los equipos ya activados siguen funcionando.',
        'Cada clave sirve para tantos equipos como permita tu plan.',
      ],
    },
    {
      id: 'instalar',
      titulo: 'Instalar el punto de venta',
      pasos: [
        'En Windows: descarga el instalador de tu plantilla desde «Mi cuenta» o «Descargas» (por ejemplo «OmniServ-mostrador-setup.exe») y ábrelo. No pide permisos de administrador.',
        'Si Windows muestra «Windows protegió su PC», toca «Más información» y luego «Ejecutar de todas formas».',
        'Al terminar, abre la app (por ejemplo «OmniServ Mostrador») desde el menú Inicio o el acceso directo del escritorio.',
        'También puedes usarlo en el navegador (Chrome o Edge) desde «Entrar a mi negocio» en «Mi cuenta», e instalarlo como app con el botón «Instalar» de la barra de direcciones.',
      ],
    },
    {
      id: 'activar',
      titulo: 'Activar esta computadora con tu clave (una sola vez)',
      pasos: [
        'La primera vez, el punto de venta pide tu clave de activación.',
        'Escribe la clave en «Clave de activación», ponle nombre a la caja en «Nombre de esta caja» (por ejemplo «Caja principal») y toca «Activar esta computadora».',
        'Listo: la computadora queda guardada con tu negocio, tu plan y tu personalización. No vuelve a pedir la clave, aunque la cierres o la apagues.',
      ],
      notas: [
        'Para activar se necesita internet.',
        'Si vendes o regalas la computadora, en la pantalla de entrada toca «Olvidar la activación de esta computadora» y, desde otra caja, desvincúlala en «Ajustes» → «Dispositivos».',
      ],
    },
    {
      id: 'entrar',
      titulo: 'Entrar: ¿Quién eres? y tu PIN',
      pasos: [
        'Al abrir aparece «¿Quién va a usarla?» con las personas del negocio. Toca tu nombre.',
        'Escribe tu PIN y toca «Entrar».',
        'El dueño, la primera vez, ve «crear PIN» junto a su nombre: escribe un PIN de 4 a 8 dígitos, repítelo y toca «Guardar PIN y entrar». Ese PIN también sirve en los teléfonos del negocio.',
        'Para salir, toca «Cerrar sesión» abajo a la izquierda; la caja vuelve a «¿Quién va a usarla?».',
      ],
      notas: [
        'Quien diga «sin PIN» todavía no puede entrar en esa caja: el dueño le pone uno en «Ajustes» → «Usuarios» («PIN de la app»).',
        'El dueño también puede entrar con «Entrar con mi contraseña» (correo y contraseña de la cuenta del negocio) o con «Entrar con un código a mi correo», por ejemplo en una computadora que no está activada.',
        'Si la cuenta tiene verificación en dos pasos (suele ser obligatoria para dueños y administradores) y entras con contraseña, te pide el código de 6 dígitos de tu app de autenticación (Google Authenticator, Microsoft Authenticator…).',
      ],
    },
    {
      id: 'terminal',
      titulo: 'Vincular la caja para cobrar sin internet',
      roles: GESTION,
      pasos: [
        'Entra a «Ajustes» y baja a «Esta terminal».',
        'Si dice «Sin vincular», escribe un nombre (por ejemplo «Caja principal») y toca «Vincular esta terminal en un paso».',
        'La sesión se cierra sola: vuelve a entrar. Desde ahí, «Esta terminal» dice «Vinculada».',
      ],
      notas: [
        'Sin vincular, las ventas hechas sin internet no se pueden enviar.',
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
        '«PIN de la app» es el PIN con el que cada persona entra en «¿Quién va a usarla?» de las cajas activadas y en los teléfonos del negocio.',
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
        'La caja vuelve a pedir la clave de activación: alguien tocó «Olvidar la activación». Escribe la clave otra vez; si ya no tiene lugares, genera una nueva en «Mi cuenta» del sitio.',
        'Olvidaste tu PIN: pide al dueño que te ponga uno nuevo en «Usuarios».',
        '«Abre un turno de caja primero»: toca «Abrir turno».',
        '«Sincronizadas 0 de n» con un error de dispositivo: la computadora no está vinculada o fue desvinculada. Vuelve a vincularla en «Ajustes».',
        'El ticket no imprime: revisa que la impresora esté encendida y elegida como predeterminada en Windows.',
        'El dueño olvidó la contraseña del negocio: en «Entrar con mi contraseña» toca «¿Olvidaste tu contraseña?» y pone una nueva con un código a su correo. La de «Mi cuenta» del sitio se cambia con «Olvidé mi contraseña».',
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
