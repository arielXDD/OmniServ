# OmniServ: cómo se entregan las apps y dónde viven los datos

Fecha: 2026-11-22. Tareas relacionadas en `PROCESO_DE_RECONSTRUCCION.md`: sección **D** (distribución), **F2.10**, **F2.13** (respaldos) y **F2.14** (monitoreo).

---

## 1. Entrega de las apps

### Idea central

**Una sola puerta de entrada y una app por plataforma.** El cliente no elige qué descargar ni configura nada. El **código de activación** (M1) decide qué módulos ve.

- **No se generan APKs ni apps por cliente:** una app por plataforma y el código decide los módulos. Las tiendas rechazan apps "clonadas" por plantilla.
- Las **plantillas de sitio** (tienda en línea, citas, menú QR, florería, etc.) **no se instalan**: se publican en la web del negocio.
- Las **plantillas de negocio** (caja, inventario, agenda, giros) usan el POS web o de escritorio y la app móvil. Las tres se activan con el mismo código.

### Recorrido del cliente

1. **Paga en la web.** La pantalla final de `Contratar.svelte` y el correo de bienvenida le dan:
   - su contraseña,
   - su código,
   - un **QR** con el código dentro (`omniserv://activar?codigo=…` + App Links).
2. **"Entrar a mi negocio":** el POS funciona en el navegador sin instalar nada. Esto cubre a la mayoría desde el primer minuto.
3. **Escanea el QR con el celular.**
   - Si tiene la app, se abre y se activa sola.
   - Si no, lo lleva a la tienda y, al abrir la app, el código ya viene puesto.

### Cómo se entra (D.35, 2026-12-07)

**El correo con el que se pagó es la llave del negocio.** Con él se entra desde cualquier lado, sin volver a pagar:

| Dónde | Cómo se entra |
| ----- | ------------- |
| Sitio, "Mi cuenta" | Correo + código de 6 dígitos al correo. Ahí se ven los planes, las descargas y el botón "Entrar a mi negocio". |
| Punto de venta en el navegador (`/negocio/` o el dominio de la app) | **Por defecto, correo + código al correo**; "Entrar con mi contraseña" como alternativa. "Entrar a mi negocio" desde el sitio abre el POS con el correo ya escrito (`#correo=`, que no viaja al servidor). |
| App de Windows (`.exe` por plantilla) | La misma pantalla del POS: correo + código o contraseña. |
| App de Android (APK por plantilla) | "Mi negocio": correo + contraseña, o un código de activación generado en Ajustes del POS. Quien no tiene contraseña la pone en el POS: Ajustes → "Mi contraseña" o "¿Olvidaste tu contraseña?". |

- La **contraseña temporal** que se muestra al pagar sigue existiendo, pero ya no es indispensable: si se pierde, se entra con el código.
- **"¿Olvidaste tu contraseña?"** (en el login) y **Ajustes → "Mi contraseña"** ponen una contraseña nueva con el código; al cambiarla se cierran las sesiones abiertas de esa cuenta.
- La verificación en dos pasos y la terminal vinculada se comprueban igual con código o con contraseña.
- Reglas del código: vence en 10 minutos, sirve una vez, se borra al quinto intento fallido y solo se guarda su HMAC (migración 027). Límites: 5 códigos por correo por hora y 10 intentos por correo cada 15 minutos.
- **Pagar pide sesión (D.38):** en "Arma tu plan", "Continuar al pago" pide primero entrar a "Mi cuenta" (correo + código). El pago se hace con el correo de esa sesión (`POST /api/v1/cuenta/pagar`); `/billing/checkout` sin sesión responde 401.
- **Código de activación + PIN (D.37):** el código `OMNI-…` que se muestra al pagar activa una computadora en el POS del navegador, la PWA o el `.exe` ("Tengo un código de activación"). Cada activación ocupa un lugar (tantos como usuarios del plan). Después la pantalla muestra "¿Quién eres?" y cada persona entra con su PIN de 4 dígitos; el dueño crea el suyo la primera vez y pone el de los empleados en Ajustes → Usuarios. Cinco PIN equivocados bloquean esa computadora 5 minutos. "Olvidar la activación de esta computadora" la desactiva (migración 028).
- **Servidor y compañeros:** aplicar las migraciones 026, 027 y 028.
- **Sin SMTP:** en desarrollo (y en la laptop de la presentación) el código aparece en pantalla como "Modo de prueba". En producción sin SMTP las rutas responden 503: antes de tener clientes reales hay que configurar el correo (`SMTP_*`).

### Canales, en orden de prioridad

| Canal | Qué hacer | Por qué |
|---|---|---|
| **Web (POS)** | Instalable (PWA): el botón "Instalar" de Chrome o Edge la deja como app en el escritorio o la tablet | Nada que descargar, se actualiza sola y sirve en cualquier PC o tablet |
| **Android** | Una sola app en Google Play. Empezar con prueba cerrada | En LatAm la mayoría de las PyMEs usa Android. Las cuentas personales nuevas de Play piden una prueba cerrada (unos 12 testers durante 14 días) antes de publicar; confirmarlo al abrir la cuenta |
| **Escritorio (Tauri)** | Solo para la caja que necesita trabajar sin internet o imprimir tickets. Instalador NSIS firmado y auto-actualización (`tauri-plugin-updater`) | Sin firma, Windows SmartScreen asusta al cliente ("aplicación peligrosa"). La alternativa a comprar el certificado es publicar en Microsoft Store |
| **iOS** | Después, cuando haya demanda | Cuesta USD 99 al año y la revisión es más estricta. Una sola app activada por código encaja con sus reglas; una app por cliente no |

### Decisiones que conviene tomar ya

- **`applicationId` de Android:** cambiar `com.omniserv.omniserv_mobile` por uno definitivo (p. ej. `com.omniserv.app`) **antes** de subir la primera versión a Play. Después ya no se puede cambiar.
- **Tauri:** un solo instalador `.exe` (NSIS), en lugar de `targets: "all"`.
- **Hardware recomendado:** publicar una lista corta de impresoras térmicas ESC/POS y lectores de código de barras que se probaron. Los lectores USB funcionan como teclado y no piden drivers. Vender un "kit" quita la mayor fuente de soporte.
- **Onboarding:**
  - una página de "Primeros pasos" por plan,
  - un video de 2 minutos,
  - datos de ejemplo precargados,
  - un botón de WhatsApp de soporte.

### Orden sugerido

1. Web instalable.
2. QR con enlace profundo en el correo de bienvenida.
3. Android en prueba cerrada.
4. Instalador de Windows firmado con auto-actualización.
5. iOS.

---

## 2. Datos de los clientes

### Modelo: híbrido (no todo local)

El servidor guarda la verdad y cada equipo tiene una copia para trabajar sin internet. El código ya está armado así.

```
              VPS (propia)
   Caddy (HTTPS) → API Go → Postgres + Redis
   ← todos los negocios, separados por tenant con RLS →
          ▲                ▲               ▲
       sincroniza       sincroniza       en línea
          │                │               │
   Caja Tauri         App móvil        POS web
   (SQLite local)     (base local)     (sin copia)
```

- **Servidor (VPS):** la base oficial de todos los negocios. Ahí van:
  - cuentas, licencias y pagos,
  - reportes,
  - el sitio web del negocio,
  - el panel `/plataforma`.
- **Equipos (caja Tauri y app móvil):** guardan una copia del catálogo, el inventario y las ventas del día. Si se cae el internet, siguen vendiendo y suben todo al volver.
- **Lo que siempre necesita internet:**
  - activar con código,
  - cobrar la suscripción,
  - reportes de varias sucursales,
  - el sitio web.

### Por qué no todo local

- **Sin respaldo:** si se roba o se daña la PC, el negocio pierde todo.
- **Sin funciones compartidas:** no habría web, reportes desde el celular ni varias cajas compartiendo inventario.
- **Soporte imposible:** habría que dar soporte en cada máquina por separado, y no se podría suspender a quien deja de pagar.

### Servidor: una VPS propia

Se usa lo que ya está en el repo: `docker-compose.prod.yml` + `Caddyfile`. Eso ya trae:

- HTTPS automático con Let's Encrypt,
- Postgres y Redis cerrados a internet,
- la API sin puertos expuestos.

| Etapa | Infra | Costo aprox. |
|---|---|---|
| Arranque (0–200 negocios) | 1 VPS de 4 GB de RAM y 2 vCPU (Hetzner, DigitalOcean, Vultr), en un centro de datos de EE. UU. por latencia a LatAm | USD 6–25/mes |
| Crecimiento | La misma VPS para la API, pero Postgres administrado (Neon, DigitalOcean Managed DB) con restauración a cualquier punto | +USD 15–30/mes |
| Grande | Varias réplicas de la API detrás del proxy y Postgres separado | según uso |

Postgres con RLS aguanta cientos o miles de negocios pequeños, así que no hace falta una base por cliente. Los precios son aproximados; hay que confirmarlos al contratar.

Opción futura: si un cliente grande pide "todo en mi servidor", se le instala el mismo `docker compose` en su equipo como plan premium.

### Obligatorio antes de tener clientes reales

1. **Respaldos (F2.13):**
   - `pg_dump` diario, cifrado y copiado **fuera de la VPS** (Backblaze B2 o Cloudflare R2, centavos al mes).
   - Retención: 7 diarios, 4 semanales y 12 mensuales.
   - **Probar la restauración** en una base limpia al menos una vez: un respaldo que nunca se restauró no cuenta.
2. **Monitoreo (F2.14):** que avise si:
   - `/health` deja de responder (UptimeRobot gratis o similar),
   - el disco pasa del 80 %,
   - el certificado TLS está por vencer,
   - el respaldo no corrió.
3. **Aviso de privacidad:** se guardan datos de los negocios y de sus clientes. En México aplica la LFPDPPP. Ver `PENDIENTES_GENERALES.md`, sección 1.
4. **Exportar datos:** que cada negocio pueda descargar su información en CSV. Da confianza y suele pedirse por ley.
