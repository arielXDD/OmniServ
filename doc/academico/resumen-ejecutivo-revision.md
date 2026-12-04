# 📋 Resumen Ejecutivo del Proyecto OmniServ para Revisión

---

## 1. ¿Qué es OmniServ?
**OmniServ** es una plataforma integral **SaaS Multitenant** de Punto de Venta (**POS**), Gestión de Servicios, Agenda de Citas, Control de Inventario y Facturación/Caja, diseñada bajo una arquitectura **Offline-First**.

Permite a negocios de servicios y comercio (clínicas, estéticas, talleres, retail, consultorios) operar de manera continua tanto en la nube como en terminales locales y móviles **sin interrupciones ante caídas de internet**, garantizando máxima seguridad, privacidad de datos y trazabilidad fiscal y operativa.

---

## 2. Componentes y Arquitectura del Sistema

El ecosistema está compuesto por 4 capas principales:

```
                          ┌────────────────────────┐
                          │   OmniServ API (Go)    │
                          │   PostgreSQL + RLS     │
                          │   Redis Cache / Auth   │
                          └───────────┬────────────┘
                                      │
            ┌─────────────────────────┼─────────────────────────┐
            │                         │                         │
            ▼                         ▼                         ▼
┌───────────────────────┐ ┌───────────────────────┐ ┌───────────────────────┐
│   OmniServ Web        │ │   OmniServ Desktop    │ │   OmniServ Mobile     │
│   (SvelteKit 5)       │ │   (Tauri + Rust)      │ │   (Flutter / Dart)    │
│   Panel Administrativo│ │   POS Rápido Offline  │ │   POS Móvil + Citas   │
└───────────────────────┘ └───────────────────────┘ └───────────────────────┘
```

1. **Backend / API Central (`omniserv-api`)**:
   - Desarrollado en **Go (Golang)** con framework **Echo**.
   - Base de datos **PostgreSQL** con **Row Level Security (RLS)** obligatorio para aislamiento estricto entre clientes (*tenants*).
   - Motor de cálculo de precios, impuestos, anulaciones inmutables y sincronización outbox.

2. **Web Dashboard (`omniserv-web`)**:
   - Desarrollado con **SvelteKit (Svelte 5)** + TailwindCSS.
   - Panel de control para dueños y administradores: gestión de catálogos, sucursales, usuarios, reportes analíticos y configuración general.

3. **Aplicación Móvil (`omniserv-mobile`)**:
   - Desarrollada en **Flutter (Dart)** multiplataforma (Android / iOS).
   - Cobro rápido en mostrador/campo, agenda de citas por estado, gestión de clientes (CRM), ajustes de inventario en vivo, impresión térmica ESC/POS y sincronización offline.

4. **Terminal de Escritorio POS (`src-tauri` / POS Desktop)**:
   - Desarrollada en **Tauri (Rust + Frontend Web)**.
   - Base de datos local SQLite con cola outbox persistente para cobro instantáneo sin conexión a internet.

---

## 3. Lo que se tiene Implementado y Listo (Estado Actual)

### 🛡️ Seguridad, Privacidad y Autenticación (Nivel Empresarial)
* **Aislamiento Multitenant Estricto**:
  - `tenant_id` obligatorio en todas las entidades, derivado únicamente del JWT firmado (no manipulable desde el body/URL).
  - Políticas `FORCE ROW LEVEL SECURITY` en PostgreSQL y ejecución de consultas mediante rol no-superuser (`omniserv_app`).
  - Claves primarias opacas y ordenables temporalmente con **UUIDv7**.
* **Autenticación Robusta**:
  - Access Tokens JWT de corta duración (10 min) firmados con RSA-256 (`kid` rotativo).
  - Refresh Tokens rotativos con detección automática de reuso y revocación de familia de sesiones.
  - Almacenamiento seguro de sesión mediante cookies `HttpOnly`, `SameSite: Lax` y flag `Secure`.
  - **MFA obligatorio (TOTP)** con soporte de tokens de 6 dígitos interactivo en web y móvil.
  - **Enrolamiento seguro de terminales** mediante códigos PIN temporales (*Pairing Codes*) de un solo uso.
  - **Desbloqueo rápido por PIN de cajero** (`bcrypt cost=12`) con pantalla dedicada en móvil.
  - **Certificate Pinning TLS** en Flutter para mitigar ataques Man-in-the-Middle (MITM).
* **Protección de Datos Personales (PII / GDPR / ARCO)**:
  - Cifrado a nivel de columna con **AES-256 (`pgcrypto`)** para teléfonos y correos de clientes.
  - Endpoints implementados para exportación de datos y derecho al olvido / anonimización.
* **Auditoría e Inmutabilidad**:
  - Bitácora de eventos append-only (`audit_logs`) para acciones sensibles (apertura de cajón, anulaciones, login).
  - Ventas inmutables (no se modifican en DB; las correcciones se asientan mediante `sale_voids` con motivo).

### 💼 Módulos de Negocio Funcionales
* **Punto de Venta (POS) & Cobro**:
  - Venta de productos y servicios con cálculo exacto de subtotales, descuentos e impuestos realizado en el servidor.
  - Control de turnos de caja (apertura, registro de efectivo, apertura de cajón auditada y corte de turno).
  - Cola Outbox offline: si se corta el internet, las ventas se guardan localmente y se sincronizan automáticamente con validación de drift de reloj al restaurar conexión.
* **Agenda & Citas**:
  - Reservas con estado (Pendientes, Confirmadas, Completadas, Canceladas), asignación a especialistas/staff y vinculación al historial del cliente.
* **Inventario & Catálogo**:
  - Catálogo versionado con snapshot y ETags.
  - Ajustes de stock inmediatos desde la app móvil (+1, -1, merma, entrada, notas de ajuste).
* **Impresión Térmica**:
  - Generación y previsualización de tickets en formato **ESC/POS** de 58mm y 80mm con opción de reimpresión.

---

## 4. Pruebas y Validación Técnica Realizada

| Componente | Validación | Resultado |
| :--- | :--- | :---: |
| **API Go** | `go build ./cmd/api` & `go test` | ✅ **0 Errores de compilación** |
| **Frontend Web** | `svelte-check --tsconfig ./tsconfig.json` | ✅ **0 Errores / 0 Advertencias** |
| **App Móvil** | Estructura Dart/Flutter + Seguridad | ✅ **Validado con TLS Pinning & PIN Lock** |
| **Base de Datos** | Migraciones SQL 001 a 012 | ✅ **Migraciones consistentes con RLS y PII** |

---

## 5. Puntos Pendientes / Trabajo Futuro (Roadmap de Cierre)
1. **Compilación y Empaquetado Desktop (Tauri)**: Compilar los instaladores `.exe`/`.msi` en un entorno con toolchain Rust configurado.
2. **Cifrado de Base Local Desktop (SQLCipher)**: Cambiar `rusqlite` por `rusqlite-cipher` en la app de escritorio.
3. **Firma Digital de Actualizaciones**: Configurar la llave Ed25519 en Tauri Updater.
4. **Rate Limiter Distribuido con Redis**: Migrar el limitador de requests de memoria en proceso hacia Redis para despliegues con múltiples réplicas en clúster.
