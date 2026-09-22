# Plan: OmniServ como plantilla para inventarios físicos

Lo construido se queda. API, panel web, app móvil, caja, agenda, clientes, inventario, compras y reportes siguen siendo el sistema del negocio. El cambio es de producto: ese sistema pasa a ser una plantilla que se arma por servicios, orientada a mercancía física, y al lado aparece otra plantilla para quien le compra a ese negocio.

Los precios de este documento son una propuesta para discutir. Todavía no hay cobro real.

## Dos lados, una misma plantilla

**Lado del negocio (ya existe).** Quien opera la tienda, el taller o el almacén. Entra al panel y a la app. Elige qué módulos tiene activos. Hoy esos módulos son cuatro interruptores en Ajustes: POS, Agenda, CRM e Inventario (`tenants.modules`).

**Lado del consumidor (nuevo).** Quien compra en ese negocio. Ve un escaparate con el catálogo, las existencias y la forma de encargar o recoger. No entra al panel de caja. Cada giro cambia textos, categorías de ejemplo y qué acciones se muestran, con el mismo esqueleto.

Elegir un giro no crea una app distinta. Precarga módulos, categorías y el escaparate. Después se pueden sumar o quitar servicios, y el precio mensual sube o baja con cada uno.

## La interfaz que sigue

Misma lengua visual del panel: fondo `#faf9f6`, tinta `#0f172a`, Plus Jakarta Sans, montos en JetBrains Mono, botones casi cuadrados, divisores finos, píldoras de estado. Se abre desde el login (“Arma tu plan”), antes de entrar al sistema. El panel operativo no se rediseña.

Tres zonas:

1. **Giro.** Ferretería, refaccionaria, abarrotes, farmacia, boutique, taller con refacciones. Elegir uno marca un paquete y muestra en una línea qué queda incluido.
2. **Servicios.** Tarjetas en dos grupos: “Para tu negocio” y “Para tus clientes”. Cada tarjeta lleva nombre, descripción de dos líneas, qué incluye y precio mensual. Al marcarla se rellena con el mismo estilo del ítem activo del menú. Si depende de otro servicio, ese otro se marca solo y se explica en la tarjeta.
3. **Cotización fija.** Lista de lo elegido, base, extras, IVA 16 % y total mensual. Un interruptor mensual / anual (anual con 15 % de descuento sobre el mensual × 12). El total usa la fuente mono y se actualiza al momento.

La base siempre va incluida: cuenta del negocio, 2 usuarios y 1 sucursal. “Continuar” muestra el resumen del paquete. En esta primera entrega no cobra ni crea el tenant.

Regla de precio, alineada con la caja: el catálogo de servicios vive en un solo archivo. La pantalla solo suma. Cuando exista suscripción de verdad, el servidor recalcula el total; la pantalla no será la fuente del cobro.

## Catálogo propuesto

Montos mensuales en MXN, antes de IVA. La base es $499.

### Para el negocio

| Servicio | Precio | Qué es | Estado |
| --- | ---: | --- | --- |
| Caja y mostrador | 349 | Turnos, cobro, tickets, métodos de pago | Ya está |
| Inventario físico | 299 | Existencias, stock crítico, descuento al vender | Ya está |
| Compras y proveedores | 199 | Proveedores y órdenes que entran al stock | Ya está |
| Agenda | 149 | Citas con personal y estados | Ya está |
| Clientes | 149 | Fichas e historial de compras y citas | Ya está |
| Reportes | 99 | Día, mes, tickets, alertas | Ya está |
| Sucursales y almacenes | 249 | Más de un lugar físico y stock por lugar | Nuevo |
| Conteos físicos | 199 | Conteos cíclicos y diferencias contra el sistema | Nuevo |
| Códigos y etiquetas | 149 | Código de barras, impresión de etiqueta | El código de barras ya existe en el catálogo; falta la operación |
| Lotes y caducidad | 199 | Lote, fecha de caducidad, salida del más próximo a vencer | Nuevo |
| Variantes | 149 | Talla, color u otra presentación con stock propio | Nuevo |
| Listas de precio | 149 | Menudeo, mayoreo y precio por tipo de cliente | Nuevo |
| Traspasos | 149 | Mover mercancía entre almacenes con recepción | Nuevo |
| Alertas de reorden | 99 | Aviso cuando el stock baja del mínimo, con sugerencia de compra | Parcial: ya hay mínimo y semáforo |

### Para el consumidor

| Servicio | Precio | Qué es |
| --- | ---: | --- |
| Escaparate | 349 | Catálogo público del negocio, con precio y existencia |
| Pedido para recoger | 199 | El consumidor arma un pedido y lo recoge en tienda |
| Apartar producto | 149 | Reserva un artículo por un plazo, descontando disponible |
| Cuenta del consumidor | 99 | Historial y repetir un pedido |
| Avisos | 99 | Aviso cuando el pedido está listo o cuando vuelve un artículo |

El escaparate exige Inventario físico. Pedido para recoger y Apartar exigen Escaparate. Apartar también descuenta disponible en el inventario del negocio, para que la caja no venda de más.

### Paquetes de giro

El paquete aplica 10 % sobre la suma de sus servicios. La base no entra en ese descuento. Se pueden agregar servicios sueltos al precio de lista.

- **Mostrador.** Base + Caja + Inventario + Reportes. Para quien solo vende en el local.
- **Ferretería / refaccionaria.** Mostrador + Compras + Códigos y etiquetas + Escaparate + Pedido para recoger.
- **Abarrotes / farmacia.** Mostrador + Compras + Lotes y caducidad + Conteos + Alertas de reorden.
- **Boutique.** Mostrador + Variantes + Listas de precio + Escaparate.
- **Taller con refacciones.** Mostrador + Agenda + Clientes + Compras + Códigos.

## Qué más conviene agregar, y en qué orden

1. **El configurador.** Es la pieza que se puede enseñar ya: giros, tarjetas con descripción y total que crece. No toca la caja ni el móvil.
2. **Escaparate del consumidor.** Misma mercancía del catálogo, vista pública por negocio, precio y “hay / queda poco / agotado”. Sin login del consumidor en el primer corte.
3. **Pedido para recoger.** El pedido cae en el panel del negocio como una venta pendiente. Al entregarlo se cobra en la caja que ya existe y se descuenta el stock.
4. **Almacenes y conteos.** El salto real hacia inventario físico: stock por lugar, conteo, diferencia y ajuste con motivo. Hoy el stock es un número por artículo.
5. **Lotes, caducidad y variantes.** Según el giro. Farmacia y abarrotes necesitan lote; boutique y refaccionaria necesitan variante. No hace falta construir los dos a la vez.
6. **Suscripción de verdad.** El paquete elegido escribe `tenants.modules` y un plan. El servidor guarda el precio. Hasta entonces Ajustes sigue pudiendo prender y apagar módulos a mano, como ahora.

Piezas que pueden esperar: facturación CFDI, pagos con tarjeta del consumidor, app propia del consumidor, multi-sucursal con traspasos, mayoreo. Entran cuando un giro concreto las pida. El offline, el recálculo de tickets en el servidor y el aislamiento por negocio se conservan en todo lo nuevo.

## Primera entrega, cuando se apruebe el plan

Solo el configurador en la web, con el diseño actual.

- `omniserv-web/src/lib/offerings.ts`: giros, servicios, precios, dependencias y el cálculo del total (base, servicios, descuento de paquete, IVA, mensual o anual).
- `omniserv-web/src/views/Contratar.svelte`: la pantalla de tres zonas.
- Enlace en la tarjeta de login. Entrar al sistema sigue igual.
- Pruebas del cálculo: dependencia que enciende otro servicio, quitar un servicio que otros necesitan, paquete más un extra, cambio a anual.

No se modifica la API, el móvil, las migraciones ni los módulos que ya operan.

## Después del configurador

- Semilla por giro: al crear un negocio, categorías y módulos salen del paquete. El demo actual de salón permanece.
- Escaparate en una ruta pública `/t/:slug`, leyendo el catálogo del tenant sin exponer costos ni datos de otros negocios.
- Pedidos del consumidor como un estado nuevo junto a la caja, cobrados con el flujo de venta que ya existe.
- Suscripción: el total lo confirma el servidor y el resultado queda en `plan` y `modules` del tenant.
