# 📊 Presentación Ejecutiva del Proyecto: OmniServ

**Fecha:** Octubre 2026
**Proyecto:** OmniServ — Plataforma SaaS Multitenant POS & Gestión de Servicios
**Arquitectura:** Offline-First, Go API, PostgreSQL (RLS), Svelte 5 Web y Flutter Móvil

---

## 1. 📈 Avance Porcentual del Proyecto

El estado global de avance se sitúa en un **82%**, con el núcleo de seguridad, auditoría, sincronización offline y las interfaces de usuario (web y móvil) completamente operativas.

```
Progreso Global: [████████████████░░░░] 82%
```

### Desglose por Componente

| Módulo / Capa                     | Tecnologías            | % Avance | Estado y Hitos Alcanzados                                                                                                                                                                                                                      |
| :-------------------------------- | :--------------------- | :------: | :--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Backend / API Central**         | Go (Echo) + PostgreSQL | **85%**  | • Multitenancy estricto con PostgreSQL Row Level Security (RLS).• Cifrado de datos sensibles (PII con AES-256).• Autenticación JWT con rotación, MFA (TOTP) y PIN cajero (bcrypt).• Ventas inmutables, anulaciones auditadas y outbox offline. |
| **Punto de Venta Web (POS)**      | Svelte 5 + Vite + TS   | **90%**  | • Apertura/cierre de turnos de caja y control de efectivo.• Catálogo con versionado, sincronización e impuestos.• Formato de tickets térmicos ESC/POS (58mm y 80mm).                                                                           |
| **Portal Servicios & Plantillas** | Svelte 5 + Vite + TS   | **95%**  | • **8 plantillas interactivas terminadas** (Tienda, Citas, Menú QR, B2B, Vitrina Stock, Pick-Up, Portal Cliente y Recepción Taller).• Cotizador _"Arma tu Plan"_ dinámico por escala y giro.                                                   |
| **Aplicación Móvil**              | Flutter + Dart         | **75%**  | • Desbloqueo rápido por PIN de cajero y enrolamiento con Pairing Code.• Certificate Pinning TLS contra ataques MITM.• Cobro rápido, agenda de citas y ajuste de inventario en mostrador.                                                       |
| **Infraestructura & Despliegue**  | Docker + Caddy/Nginx   | **60%**  | • Entorno contenerizado local funcional.• Pendiente: configuración productiva de SSL, backups cloud y CI/CD.                                                                                                                                   |

---

## 2. 🧩 Elementos Faltantes (Roadmap de Cierre)

Los pendientes clave para la puesta en marcha comercial corresponden a la fase de monetización y aprovisionamiento:

1. **Pasarela de Pagos (Mercado Pago)** — código listo, falta operación:
   - `POST /billing/checkout` recalcula el monto en el servidor y crea la preferencia (`preference_id`, `init_point`) si existe `MP_ACCESS_TOKEN`.
   - `POST /billing/webhook` verifica la firma y confirma el pago. El regreso del navegador también confirma con `POST /billing/confirm`.
   - El cotizador del panel ya no simula la tarjeta: redirige a Checkout Pro. Falta aplicar la migración 020 y poner las llaves reales.
2. **Aprovisionamiento Automático de Tenants** — código listo, falta operación:
   - Al aprobarse el pago se crean el negocio, el dueño, los módulos contratados y el código de activación de la app.
   - El correo de bienvenida sale si `SMTP_HOST` está configurado. Si no, la contraseña temporal y el código se muestran una sola vez en el navegador que pagó.
3. **Conexión de Plantillas Públicas a Endpoints Reales**:
   - Transicionar de mock interactivo a consumo de endpoints públicos autenticados (ej. citas de taller hacia `POST /work-orders`, comanda QR hacia socket de cocina).
4. **Empaquetado y Distribución**:
   - Generación de paquetes firmados en Flutter (APK/AAB para Android, IPA para iOS).
   - Compilación del instalador de escritorio con Tauri en entorno con toolchain Rust configurado.

---

## 3. 🚀 Retos a Considerar para las Futuras Entregas

1. **Consistencia de Sincronización Concurrente (Offline-to-Cloud)**:
   - Resolución de conflictos cuando múltiples terminales offline descuentan inventario del mismo producto al mismo tiempo. El servidor debe actuar como única fuente de verdad aplicando validación de stock y logs de auditoría sin corromper la cola outbox.
2. **Cumplimiento Regulatorio y Facturación Fiscal**:
   - Adaptación del módulo de clientes a esquemas de timbrado fiscal vigentes (como CFDI en México) para garantizar que los tickets digitales generados cumplan requisitos legales.
3. **Mantenibilidad Multiplataforma**:
   - Garantizar paridad en reglas de negocio (cálculo de descuentos, redondeos impositivos y políticas de anulación) entre las tres superficies cliente (Web, Móvil y Desktop) delegando la lógica matemática crítica siempre al backend.

---

## 4. ⚠️ Obstáculos Importantes: Pain Points, Cuellos de Botella y Esfuerzo

### A. Puntos de Dolor (Pain Points)

- **Entornos de Prueba para Webhooks:** La validación de pagos en pasarelas externas requiere exponer localmente servicios protegidos mediante túneles seguros (Ngrok/Cloudflare), lo que ralentiza el ciclo de prueba continuo.
- **Estandarización de Hardware:** Variabilidad en protocolos de impresoras térmicas ESC/POS (Bluetooth vs. USB vs. Red) en equipos móviles de distintas marcas y tamaños de papel (58mm vs. 80mm).

### B. Cuello de Botella de Recursos

```
┌─────────────────────────────────┐
│ Frontend Plantillas / UI (100%) │──┐
└─────────────────────────────────┘  │
                                     ├──> ⚠️ CUELLO DE BOTELLA: ──> [ Liberación a Producción ]
┌─────────────────────────────────┐  │    Integración Pagos &       y Cobro Real
│ Seguridad & RLS Backend (90%)   │──┘    Alta de Tenants
└─────────────────────────────────┘
```

- **Dependencia Crítica:** El checkout, el webhook y el alta del negocio ya están en el código. Para cobrar de verdad faltan la migración 020, `MP_ACCESS_TOKEN`, `MP_WEBHOOK_SECRET` y una URL pública (localhost no recibe el aviso de Mercado Pago).

### C. Gráfico de Esfuerzo (Invertido vs. Restante)

```
Seguridad, RLS y Criptografía [████████████████████] 100% Invertido
Diseño UI/UX y 8 Plantillas   [████████████████████] 100% Invertido
Sincronización Offline/Outbox [██████████████████░░]  90% Invertido
Integración Pasarela Pagos    [██████████████░░░░░░]  70% (falta migración 020, llaves y dominio del webhook)
Infraestructura Cloud y CI/CD [████████████░░░░░░░░]  60% (40% Restante)
```

---

## 5. 💡 Asignación de Lean Startup: Visión, Canvas, Hipótesis y PMV Acotado

OmniServ alinea su proceso de validación al circuito **Crear — Medir — Aprender (Eric Ries)** y al **Business Model Canvas de 9 bloques (Osterwalder & Pigneur)**, documentados formalmente en [`doc/VISION_HIPOTESIS_Y_PMV.md`](doc/VISION_HIPOTESIS_Y_PMV.md) y [`canvas/BUSINESS_MODEL_CANVAS_OMNISERV.md`](canvas/BUSINESS_MODEL_CANVAS_OMNISERV.md) ([`CANVA.jpg`](canvas/CANVA.jpg) / [`BUSINNESS MODEL CANVA.pptx`](canvas/BUSINNESS%20MODEL%20CANVA.pptx)):

```
          ┌──────────────────────────────────────────┐
          │   1. CREAR (Build — PMV Acotado)         │
          │   Nicho Piloto: Estéticas / Barberías    │
          │   (Agenda + POS Offline + Enlace Citas)  │
          └────────────────────┬─────────────────────┘
                               │
                               ▼
          ┌──────────────────────────────────────────┐
          │   2. MEDIR (Measure — C-M-A)             │
          │   Piloto M6.2 + Experimento A/B Cotizador│
          │   (Funnel real, retención D7, CPA/LTV)   │
          └────────────────────┬─────────────────────┘
                               │
                               ▼
          ┌──────────────────────────────────────────┐
          │   3. APRENDER (Learn — Pivote/Perseverar)│
          │   Validar H1 (Valor) y H2 (Crecimiento)  │
          │   antes de conectar las otras plantillas │
          └──────────────────────────────────────────┘
```

### 1. Problema Acotado con Datos Reales e Hipótesis de Salto de Fe

- **Contexto verificado (INEGI Censos Económicos / ENAPROCE):** Las microempresas representan **95.4%–95.5%** de las unidades económicas en México, pero solo **22.3%** utiliza equipo de cómputo y **23.5%** cuenta con uso de internet para operar; en el sector servicios (42.1% de establecimientos), predomina el uso de libreta, WhatsApp y Excel. *(En curso: captura de 8–12 entrevistas estructuradas locales en matriz sin sesgos).*
- **Hipótesis de Valor (H1):** Estéticas, barberías y talleres (1–3 cajas) sustituirán el registro manual si logran agendar y cobrar sin conexión a internet y sincronizar automáticamente al reconectar (validable con retención de uso al día 7 en el piloto `M6.2`).
- **Hipótesis de Crecimiento (H2):** La demostración directa con el cotizador transparente (`Arma tu Plan`) convierte prospectos a planes de \$249–\$499 MXN/mes y el enlace público de citas genera reconocimiento orgánico hacia negocios cercanos (CPA recuperable en ≤ 3 meses).

### 2. PMV Acotado a 1 Nicho Piloto vs. Catálogo/Arquitectura Secundaria

- **Núcleo PMV de Validación:** Para evitar sobre-ingeniería antes de validar demanda, el primer experimento se acota a **1 solo nicho piloto** (*Estéticas/Barberías* — fase `M5`), usando exclusivamente **Agenda + Venta rápida offline (`Outbox`) + Enlace público de citas + Cotizador/Checkout**.
- **Catálogo Visual (*Prototipo de Humo*):** Las demás plantillas de [`omniserv-servicios`](file:///c:/Users/Ariel/Documents/OmniServ/omniserv-servicios) (Menú QR, B2B, Vitrina Stock, Pick-Up, Portal CFDI, Recepción Taller) permanecen con datos simulados (`PM-01`) como escaparate para detectar demanda por vertical antes de construir su integración backend.
- **Arquitectura Secundaria:** Componentes como Tauri Desktop, MFA obligatorio o drivers Bluetooth ESC/POS responden a estándares de ingeniería y seguridad de la asignatura, pero no bloquean la ejecución del piloto experimental `M6.2`.

### 3. Validación Empírica Pendiente (Próximo Paso Crítico)

- Aunque la ingeniería base está al **82%**, la validación Lean Startup requiere ejecutar formalmente el **piloto con 1–2 negocios reales (`M6.2`)** y el **experimento A/B en el cotizador**, midiendo **embudo real, retención por cohorte (Semana 1 vs. Semana 2) y CPA/LTV** sin métricas vanidad.
