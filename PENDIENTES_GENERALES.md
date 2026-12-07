# OmniServ: pendientes generales

Última revisión: 6 de diciembre de 2026.

Lista única de lo que falta en todo el proyecto. Junta lo que estaba repartido en `ESTADO_Y_PENDIENTES.md`, `PENDIENTES_MERCADO_PAGO.md`, `ESTADO_ACTIVIDADES_FALTANTES_CALENDARIO.md`, `doc/pendientes-web-publica.md` (estos cuatro se eliminaron y siguen en el historial de git), los pendientes de `doc/academico/resumen-ejecutivo-revision.md` y `doc/academico/CALENDARIO_ACTUALIZADO_ACTIVIDADES_OMNISERV.md`, y las tareas abiertas de `PROCESO_DE_RECONSTRUCCION.md`.

- `PROCESO_DE_RECONSTRUCCION.md` sigue siendo el registro técnico de cada tarea (con su ID) y la bitácora de sesiones. Si algo cambia allí, se actualiza también aquí.
- Los pasos para poner el sistema en línea están en `doc/salida-a-produccion.md`.
- Marca cada punto con `[x]` al terminarlo.

---

## 1. Lo que tienes que hacer tú (compras, cuentas y decisiones)

Sin esto no se puede entregar a clientes. Todo lo demás de la salida a producción ya está preparado.

- [ ] Comprar el dominio (.com o .mx).
- [ ] Contratar un servidor (VPS) de 4 GB de RAM y 2 vCPU.
- [ ] Crear la cuenta de correo transaccional (Resend o Brevo) y verificar el dominio con los registros DNS que te dé.
- [ ] Crear la llave de firma de Android (keystore) y guardarla con respaldo fuera de la computadora. Si se pierde, no se puede actualizar la app. Comando en `doc/salida-a-produccion.md`, paso 6.
- [ ] Credenciales de producción de Mercado Pago (`MP_ACCESS_TOKEN`, `MP_WEBHOOK_SECRET`) y registrar el webhook `https://tudominio.com/api/v1/billing/webhook`.
- [ ] Precios reales de los dominios que se revenden (hoy son provisionales: .com $399/año, .com.mx $449, .mx $749, etc., en `omniserv-api/internal/modules/billing/domaincheck.go`).
- [ ] Datos legales de la empresa en `omniserv-web/src/lib/legal.ts` (`EMPRESA`): razón social, domicilio fiscal, correo de privacidad y cancelaciones, ciudad de jurisdicción y fecha `ACTUALIZADO`.
- [ ] Revisión de un abogado del aviso de privacidad (`/privacidad`), términos (`/terminos`) y cookies (`/cookies`). Decidir:
  - [ ] Política de cancelación (propuesta: cancelar cuando sea, sin reembolso proporcional).
  - [ ] Límite de responsabilidad (propuesta: lo pagado en los últimos 3 meses).
  - [ ] Aceptar los términos con la frase del pago o con una casilla obligatoria.

## 2. Salida a producción (técnico)

- [ ] Seguir `doc/salida-a-produccion.md` de punta a punta en el servidor.
- [ ] Probar Let's Encrypt con el dominio real (F1.5, M6.1) y el certificado bajo demanda de un dominio propio de cliente (D.12).
- [ ] Compilar y publicar el APK firmado en `descargas/` y compilar la web con `VITE_ANDROID_URL=/descargas/omniserv.apk` (D.6, D.8).
- [ ] Probar un pago real de punta a punta (sandbox primero, luego producción): armar plan, pagar, volver, recibir el correo, entrar al POS y activar el teléfono.
- [ ] Comprobar que el dueño creado por el pago puede configurar la verificación en dos pasos en su primer inicio de sesión.
- [ ] Respaldos automáticos: `pg_dump` diario cifrado fuera de la VPS, retención 7/4/12 y restauración probada (F2.13).
- [ ] Monitoreo: aviso si `/health` cae, disco > 80 %, certificado por vencer, respaldo que no corrió (F2.14).
- [ ] Entorno de staging con TLS (M6.1).

## 3. Errores encontrados en las pruebas (QA)

- [ ] QA.4: las 28 reglas `validate:"..."` de la API no se ejecutan. Activarlas una por una revisando que no rechacen peticiones que hoy funcionan.
- [ ] QA.6: el número de ticket es global: salta entre negocios y deja ver cuánto vende cada uno. Hacerlo por negocio (requiere migración).
- [ ] QA.9: la página pública de reservas debe enviar la reserva al equipo, mostrar servicios y personal reales y no prometer un WhatsApp que no envía.
- [x] QA.16: el POS en navegador no sincroniza las ventas hechas sin internet (no envía `payload_hash` ni `client_time` y espera `processed` en vez de `applied`). Resolver junto con F2.11.

## 4. Seguridad (Fase 1 y 2)

- [ ] F2.2: tokens de la app en almacenamiento seguro — falta la prueba en teléfono físico.
- [ ] F2.5: datos personales: cifrar de verdad teléfono y correo de los clientes (con HMAC para buscar) o quitar esa promesa de los documentos.
- [x] F2.6: política de contenido (CSP) en la app de escritorio Tauri.
- [ ] F2.7: mensajes de error genéricos en el resto de los módulos y `FOR UPDATE` en la rotación del refresh token.
- [ ] F2.8: `.dockerignore`, healthcheck que funcione en la imagen distroless y `sslmode` configurable.
- [ ] F2.9: CI con `gosec`, `gitleaks`, `go test -race`, `flutter analyze` y `flutter test`.
- [ ] F2.10: auditoría transaccional y append-only, y alertas de seguridad.
- [x] F2.11: el POS web y de escritorio deben iniciar sesión con un dispositivo enrolado (hoy la sincronización lo exige y no lo mandan).
- [ ] F2.12: impedir reutilizar el mismo código de verificación en dos pasos dentro de su ventana.
- [ ] Cifrar la base local de la app de escritorio (SQLCipher en Tauri).
- [ ] M6.3: repetir la auditoría con pruebas dinámicas (OWASP ZAP, MobSF).

## 5. App móvil

**Activación y base local (M1, M2)** — hechas en código, falta probarlas en un teléfono físico:
- [ ] M1.2: el código de activación se genera solo al confirmarse el pago (falta el disparo automático desde el cobro real).
- [ ] M1.5–M1.7: pantalla de código, descarga con progreso y módulos según la licencia.
- [ ] M2.1, M2.2, M2.4, M2.5: base cifrada, outbox, empleados con PIN y sincronización en segundo plano.
- [ ] M2.7: en modo dueño, ligar cada venta sin red a quien la hizo (hoy se atribuye a quien tenga la sesión al sincronizar).
- [ ] Prueba física de corte de red: modo avión, 10 ventas y 3 citas, volver a conectar y comprobar que llegan sin duplicados (antes M8-01, M8-02 y H9).

**Inventario (M3):**
- [ ] M3.1: escáner de códigos — probarlo en teléfono y usarlo en el conteo.
- [ ] M3.2: conteo cíclico con diferencia contra el sistema.
- [ ] M3.3: ajustes con motivo obligatorio enviados como eventos.
- [ ] M3.4: recepción de órdenes de compra en el teléfono.
- [ ] M3.5: alta rápida de producto con foto.

**Punto de venta móvil (M4):**
- [ ] M4.1: carrito sin internet sobre la base local.
- [ ] M4.2: turno de caja y arqueo sobre la base local.
- [ ] M4.3: impresión Bluetooth ESC/POS real (hoy solo se generan los bytes del ticket de 58 y 80 mm).
- [ ] M4.4: compartir ticket como imagen o PDF.
- [ ] M4.5: límite de descuento en el teléfono y en el servidor.

**Reservas (M5):**
- [ ] M5.1: `POST /public/{slug}/bookings` con captcha, límite de intentos y validación de horario.
- [ ] M5.2 y M5.3: notificaciones push (FCM) sin datos personales al llegar una reserva.
- [ ] M5.4 y M5.5: bandeja de reservas en la app; aceptar, reprogramar o rechazar, también desde la notificación.
- [ ] M5.6: conectar `AgendarCliente.svelte` al endpoint público.
- [ ] M5.7: enlace de un solo uso para que el cliente vea o cancele su reserva.

**Otros:**
- [ ] Modo oscuro en la app: pasar los 269 colores fijos (`OmniColors`) a colores del tema.
- [ ] Llevar los ajustes del panel "App" (tema, letra, vibración) a la configuración del negocio.

## 6. Distribución e instalables

- [ ] D.1: confirmar en Chrome y en Android que el POS web muestra "Instalar".
- [ ] D.3: primer instalador `.exe` compilado; falta probarlo en una PC limpia y compilarlo con la URL de producción.
- [x] D.4: la app de escritorio usa la API real y su sesión no depende de la cookie (probado en el `.exe`).
- [x] D.17: guardar la base SQLite de la app de escritorio en su carpeta de datos, no en el directorio de trabajo.
- [x] D.18: PWA sin internet de las apps por plantilla (manifest, íconos y service worker).
- [x] D.19: el POS web instalado abre sin internet y avisa que para entrar necesita conexión.
- [x] D.20: el POS abre sin internet con la última sesión y los datos guardados, vende a la cola y sincroniza al volver la red (cerrar sesión borra la copia).
- [x] D.21: manual de usuario dentro del POS (Ayuda y manual) y en PDF.
- [x] D.22: QR de transferencia con varias cuentas editables en las apps por plantilla que cobran (Salón, Restaurante, Mostrador).
- [x] D.23: "Más funciones" en el POS de Windows y web (agregar y quitar funciones con su precio).
- [x] D.24: un `.exe` por plantilla como la APK de Android (instalados los cinco). Para clientes, recompilar con el dominio real.
- [x] D.25: sin app "OmniServ POS" general: cada cliente descarga la app de su plantilla (el plan armado a mano, la más cercana) y el POS lleva el nombre del negocio.
- [x] D.26: diseño de las apps por plantilla en la computadora (barra lateral, ventanas centradas, ticket a la vista en Mostrador).
- [ ] D.27: PWA en iPhone y iPad (ícono, etiquetas de Safari y márgenes seguros); falta probarla en un iPhone real.
- [x] D.28: la web de la PC sirve `descargas/` en `/descargas`, como Caddy en producción.
- [ ] D.29: el `.exe` abre directo el negocio (con demostración como opción); falta abrir uno instalado.
- [x] D.30: modo presentación (`demo.ps1 -Presentacion`, con `-Tunel` para el celular por HTTPS).
- [x] D.31: el escaparate pagado se activa al contratar (antes el cliente no podía publicar su sitio).
- [x] D.32: POS legible en el celular (barra superior y ticket abajo).
- [ ] D.33: decidir si el precio del catálogo incluye IVA y unificar cálculo, ticket y tienda (hoy $199 se cobra $230.84).
- [ ] D.34: folio del ticket consecutivo por negocio (hoy es global).
- [ ] D.5: firma de código del instalador de Windows y actualización automática (`tauri-plugin-updater` con su llave).
- [ ] D.7: activación por QR o enlace (`omniserv://activar?codigo=…`) en la pantalla final del pago y en el correo de bienvenida.
- [ ] D.8: página pública de "Descargas" y guía "Primeros pasos" por plan.
- [ ] D.9: iOS (App Store) cuando haya demanda.
- [ ] Google Play: se decidió empezar con el APK. Para Play hacen falta la cuenta de desarrollador (USD 25) y una prueba cerrada.

## 7. Cobro y panel de la plataforma

- [ ] PA.3: hacer cumplir el número de usuarios y sucursales del plan (hoy solo se registra).
- [ ] PA.4: corte inmediato al quitar módulos o suspender un negocio (hoy tarda hasta 10 min, lo que dura el token).
- [ ] D.12: dominios administrados: cobrarlos con Mercado Pago, registrarlos en un registrador y activarlos desde `/plataforma` (hoy quedan como "Solicitado").
- [ ] Renovación automática: hoy el cobro es un pago único del mes o del año; no hay suscripción que se renueve sola.
- [ ] Reembolsos, pantalla de pago rechazado y conciliación si fallan a la vez el webhook y el regreso del navegador.
- [ ] Reenviar o regenerar la contraseña si el comprador cerró la pantalla y el correo no llegó.
- [ ] `omniserv-servicios/src/views/ArmaTuPlan.svelte` y los `offerings.ts` (web, pos, servicios) todavía tienen la tarjeta de prueba `4242…`. El único flujo conectado al cobro real es `omniserv-web/src/views/Contratar.svelte`: quitar o redirigir los demás.

## 8. Plantillas y sitios web

- [ ] Conectar las plantillas de demostración a datos reales: tienda, menú digital, catálogo B2B, vitrina de stock, pick-up, portal del cliente y recepción de taller. Los sitios publicados con el editor ya guardan y envían formularios; estas plantillas siguen con datos de ejemplo.
- [ ] Si el negocio no contrató un módulo, el portal debe decirlo en lugar de mostrar la plantilla vacía.
- [ ] Aviso al cliente por WhatsApp o SMS cuando el pedido está listo o se acerca la cita.
- [ ] Probar todas las plantillas en teléfonos y tabletas.
- [ ] Fotos: las de `omniserv-web/public/plantillas/fotos/` son de Wikimedia Commons (con crédito en el pie). Cambiarlas por fotos propias antes de vender.
- [ ] Los negocios de ejemplo (Barbería Nogal, Salón Ámbar, Miga, Tallo, Ceniza, etc.) y sus precios y horarios son inventados: deben salir de los datos de cada negocio.
- [ ] Portal del cliente y Recepción de vehículos no tienen versión por bloques en el editor.
- [ ] Editor de sitios: más bloques (mapa, menú, pie editable, precios con pestañas), varias páginas por sitio y estilos por bloque.
- [ ] Si se agrega analítica: pedir consentimiento antes, convertir `AvisoCookies.svelte` en aceptar/rechazar y actualizar `/cookies` y `/privacidad`.
- [ ] Opcional: alojar las tipografías en el propio sitio para no enviar la IP de los visitantes a Google Fonts.

## 9. Piloto con negocios reales (M6)

- [ ] M6.2: piloto con 1 o 2 negocios reales.

## 10. Entregables académicos

Del calendario maestro (cierre previsto el 5 de diciembre de 2026):

- [ ] H4: registro formal de decisiones de arquitectura (ADR): Go con RLS, Flutter con SQLCipher, offline con outbox, ESC/POS con ticket digital.
- [ ] H5: documento de sistema de diseño y semáforo de pantallas en `UX/`.
- [ ] H6: informe planeado vs. real (corte 1).
- [ ] H7 y H8: bitácora Scrumban y acta de control de cambios.
- [ ] H9: sesión de triage de errores y pruebas de resiliencia.
- [ ] H10: sesión de Go/No-Go.
- [ ] H11: expediente final y retrospectiva.
- [ ] CIERRE: ensayo y presentación final con demostración en vivo (POS web, app móvil y cotizador).
