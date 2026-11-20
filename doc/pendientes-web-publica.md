# Pendientes de la web pública (omniserv-web)

Lo que falta llenar o decidir antes de publicar el sitio. Marca cada punto con `[x]` al terminarlo.

_Creado: 19 de noviembre de 2026._

## 1. Datos de la empresa (obligatorio)

Archivo: `omniserv-web/src/lib/legal.ts`, constante `EMPRESA`. Al llenarla se actualizan las tres páginas legales.

- [ ] `razonSocial`: razón social del responsable (hoy dice `[Razón social del responsable]`).
- [ ] `domicilio`: domicilio fiscal completo.
- [ ] `correo`: correo de contacto para privacidad, derechos ARCO y cancelaciones.
- [ ] `ciudadJurisdiccion`: ciudad y estado de los tribunales para controversias.
- [ ] Cambiar `ACTUALIZADO` a la fecha en que se publiquen los textos.

## 2. Revisión legal

Los textos son un borrador basado en lo que el sitio y la API guardan hoy. Debe revisarlos un abogado.

- [ ] **Aviso de privacidad** (`/privacidad`): datos recabados, finalidades, terceros (Mercado Pago, hospedaje, correo) y derechos ARCO con plazo de 20 días hábiles.
- [ ] **Términos de uso** (`/terminos`). Hay que decidir:
  - [ ] Política de cancelación. La propuesta: se puede cancelar cuando sea, el servicio sigue hasta el fin del periodo pagado y no hay reembolsos proporcionales.
  - [ ] Límite de responsabilidad. La propuesta: lo pagado en los últimos 3 meses.
  - [ ] Si se aceptan los términos con la frase actual del formulario de pago ("Al pagar aceptas…") o con una casilla obligatoria.
- [ ] **Política de cookies** (`/cookies`): confirmar que la lista de lo que se guarda sigue siendo cierta.

## 3. Hosting en producción

- [x] (Hecho el 20/11/2026 con `scripts/rutas.mjs` al compilar: copia `index.html` en cada ruta y `404.html`.) El servidor debe responder con `index.html` en `/terminos`, `/privacidad`, `/cookies` y en cualquier ruta desconocida (fallback de SPA). Así esas rutas y la 404 funcionan. Hoy el repo no tiene configuración de hosting; en desarrollo ya funciona con Vite.
- [x] Opcional: que las rutas desconocidas respondan con estado HTTP 404 real.

## 4. Si el sitio cambia

- [ ] Si se agrega analítica, píxeles o cualquier rastreo, hay que pedir consentimiento antes de activarlo. Además hay que convertir `AvisoCookies.svelte` en un aviso con aceptar y rechazar, y actualizar `/cookies` y `/privacidad`.
- [ ] Opcional: alojar las tipografías en el propio sitio para que Google Fonts deje de recibir la IP de los visitantes. Si se hace, hay que quitar ese punto de `/cookies`.

## 5. Otros pendientes del rediseño

- [x] `omniserv-pos/src/lib/offerings.ts` es una copia y conserva los nombres viejos de los módulos ("Escaparate y Catálogo Web", etc.): hay que igualarlos con `omniserv-web`.
- [x] La miniatura de la plantilla "Apartados para recoger" salía en blanco (regenerada el 19/11/2026). Dentro de la plantilla, la imagen del primer producto sigue rota.
- [x] El aviso de cookies toma el tema al cargar: si se cambia el tema con el aviso abierto, se queda con el anterior hasta cerrarlo (menor).

## 6. Plantillas de sitio web (panadería, florería, taller)

- [ ] Las fotos de `omniserv-web/public/plantillas/fotos/` son de Wikimedia Commons (CC BY / CC BY-SA). Son de ejemplo: el crédito está en el pie de cada plantilla y debe quedarse mientras se usen. Para producción conviene cambiarlas por fotos propias.
- [ ] Nombres (Miga, Tallo, Ceniza), colonias, horarios y precios son de ejemplo. Cuando un negocio active la plantilla deben salir de sus datos (panel o API).
- [x] Los formularios de encargo, pedido y cotización son de demostración: muestran la confirmación sin enviar nada. Hay que conectarlos a los módulos Pedido para recoger, Apartado y Cotizador cuando existan en la API.
- [x] `omniserv-pos` tiene su propia copia de `TiendaCliente.svelte` (y de `studioLook.ts`) y no recibió el rediseño.

## 7. Rediseño de las plantillas existentes (19/11/2026)

- [ ] Las fotos nuevas de `public/plantillas/fotos/` (salon-*, ferre-*, mayoreo-*, taller-*, comida-*) son de Wikimedia Commons; cada plantilla lleva su crédito en el pie. Para producción conviene cambiarlas por fotos propias de cada negocio.
- [ ] Los negocios de ejemplo (Barbería Nogal, Salón Ámbar, Distribuidora Norte, Ferretería La Paloma, Taller Robles, Taquería El Comal) y sus precios, horarios y existencias son inventados.
- [x] Inventario móvil y las 10 apps del negocio rehechas pantalla por pantalla (20/11/2026).
- [x] Las apps del negocio conservan su editor propio a la izquierda; las demás plantillas usan el panel flotante "Personalizar". Unificarlo si se quiere una sola experiencia.
- [x] Quien ya personalizó una plantilla conserva sus colores viejos en el navegador hasta que pulse "Restablecer".

## 8. Editor de sitios por bloques (`?editor=…`, tarjeta "Sitio a tu medida")

- [x] Hoy guarda en el navegador (localStorage, unos 5 MB). Para que un negocio publique su sitio hay que guardar la página (JSON) en la API por negocio y servirla en su dominio. Las imágenes subidas deben ir a un almacenamiento de archivos, no dentro del JSON.
- [x] Falta "Publicar": generar la página pública a partir del JSON con el mismo `BlockView.svelte`.
- [x] Los formularios del editor son de demostración: hay que conectarlos a los módulos (pedido, cotización, contacto).
- [ ] Ideas siguientes: más bloques (mapa, menú de navegación, pie editable, precios con pestañas), varias páginas por sitio y estilos por bloque (colores propios).

## 9. Editor en todas las plantillas de sitio y panel "App" (20/11/2026)

- [ ] Portal del cliente y Recepción de vehículos son pantallas de app (cuenta del cliente y mostrador del taller), no sitios: siguen con el panel "Personalizar" y no tienen versión por bloques.
- [~] El panel "App" (ícono, arranque, tema, letra grande, vibración, pestañas) se guarda en el navegador. En la app de Flutter ya existen "Letra más grande" y "Vibrar al tocar" (Ajustes → Apariencia). Falta el modo oscuro: la app usa 269 colores fijos (`OmniColors`) en 19 pantallas; hay que pasarlos a colores del tema y revisarlo en un teléfono. Para la app real de Flutter hay que llevar estos ajustes a la configuración del negocio (ícono y nombre se definen al compilar; tema, letra y vibración pueden ir en ajustes).
- [x] Las 10 apps del negocio usan su propio editor lateral; aún no tienen el panel "App".

## 10. Hecho el 20/11/2026 (resumen)

- Sitios del negocio en la API (migración 022, módulo `sites`): guardar borrador, publicar y despublicar, imágenes en el servidor (WebP/JPEG/PNG, máx. 2 MB, tipo detectado por contenido) y solicitudes de clientes con límite por IP. El JSON se valida: solo enlaces `#`, `/`, `http(s)`, `mailto:`, `tel:`; imágenes de la biblioteca o subidas; video solo de YouTube o Vimeo.
- Web: botón "Publicar" en el editor (inicio de sesión del dueño o administrador, con código de verificación si lo usa; el token solo vive en memoria), sitio público en `/?sitio=<slug>` y formularios conectados (contacto, pedido, apartado, cotización, reserva).
- POS: sección "Sitio web" con el estado del sitio y las solicitudes (marcar atendida o descartada).
- Apps del negocio con el panel "Personalizar" común y panel "App" en las de teléfono.

## 11. Lo que sigue pendiente y por qué

- Secciones 1 y 2 (datos de la empresa y revisión legal): necesitan datos y decisiones del dueño y de un abogado.
- Fotos y datos reales (secciones 6 y 7): son de cada negocio.
- Sección 4 (consentimiento si hay analítica): solo aplica si se agrega analítica; alojar las fuentes en el sitio es opcional.
- Portal del cliente y Recepción de vehículos sin versión por bloques: son pantallas de app (cuenta y mostrador), no páginas públicas.
- Modo oscuro en Flutter: ver la sección 9.
- Para producción: el sitio público usa `/api/v1` del mismo dominio; el servidor web debe enviar `/api` a la API (como ya pasa con "Arma tu plan").
