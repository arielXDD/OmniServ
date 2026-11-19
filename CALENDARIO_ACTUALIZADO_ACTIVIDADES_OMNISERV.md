# Calendario Maestro Actualizado de Actividades: OmniServ

> **Proyecto:** Sistema Multitenant de Gestión y POS para PyMEs (`omni`)  
> **Fecha de Actualización y Corte:** 29 de octubre de 2026  
> **Metodología de Trabajo:** Scrumban (Límite WIP: máx. 2 tareas activas por desarrollador)  
> **Equipo Responsable:** Ariel Guevara, José Manuel Villa, Julián David Sierra  
> **Fecha de Cierre y Presentación Final:** 05 de diciembre de 2026  

---

## 1. Resumen Ejecutivo del Estado del Proyecto

| Indicador | Valor Actualizado | Comentario |
| :--- | :--- | :--- |
| **Total de Actividades Registradas** | **37 actividades** | Incluye las 24 del cronograma base + 13 módulos/mejoras reales ya implementadas. |
| **Actividades 100% Completadas** | **23 actividades** (62.2%) | Módulos core de backend, base de datos cifrada, outbox, POS y plantillas. |
| **Actividades en Curso (Semana Actual)** | **4 actividades** (10.8%) | Enlace API público, pruebas de hardware ESC/POS y actas documentales. |
| **Actividades Pendientes / Programadas** | **10 actividades** (27.0%) | QA multiplataforma, resiliencia, release readiness y expediente final. |
| **Condición del Cronograma Técnico** | **SANO Y ADELANTADO** | Las tareas técnicas vencidas en el PDF original ya han sido regularizadas en código. |
| **Condición Documental / Académica** | **REQUIERE REGULARIZACIÓN** | Se deben formalizar las actas H4, H5 y H6 para cerrar la línea base académica. |

---

## 2. BLOQUE I: ACTIVIDADES COMPLETADAS (23 ACTIVIDADES)

*Actividades desarrolladas, probadas y disponibles en el repositorio.*

### A. Núcleo, Arquitectura y Sincronización Offline

#### 01. `ARQ-01` — Arquitectura Multitenant Aislada y Monolito Modular en Go
- **Responsable:** Ariel Guevara
- **Fecha de Conclusión:** 25 de septiembre de 2026
- **Alcance Entregado:** Backend en Go (framework Echo), aislamiento multitenant estricto mediante Row-Level Security (RLS) en PostgreSQL/SQLite, identificadores UUIDv7 ordenables y control de roles RBAC.
- **Evidencia en Repositorio:** `omniserv-api/internal/platform/`, `omniserv-api/internal/modules/tenant/`, `migrations/`.

#### 02. `M4-01` — Persistencia Local Cifrada SQLite / SQLCipher
- **Responsable:** Ariel Guevara
- **Fecha de Conclusión:** 18 de octubre de 2026
- **Alcance Entregado:** Persistencia local offline en el dispositivo móvil con Drift y cifrado de base de datos SQLCipher (AES-256). Llave aleatoria de 32 bytes resguardada en el Keystore/Keychain mediante `SecureStore`.
- **Evidencia en Repositorio:** `omniserv-mobile/lib/core/db/encrypted_db.dart`, `omniserv-mobile/lib/core/db/local_db.dart`.

#### 03. `M4-02` — Local Outbox Engine y Sincronización Idempotente
- **Responsable:** Ariel Guevara / Julián David Sierra
- **Fecha de Conclusión:** 24 de octubre de 2026
- **Alcance Entregado:** Cola transaccional Outbox móvil. Cada acción genera un `event_id` UUIDv7 con digest SHA-256 del payload. El endpoint `/sync/push` de la API procesa eventos en lote y garantiza deduplicación e idempotencia total.
- **Evidencia en Repositorio:** `omniserv-mobile/lib/core/sync/outbox.dart`, `omniserv-mobile/lib/core/sync/device_sync.dart`, `omniserv-api/internal/modules/sync/`.

---

### B. Aplicación Móvil Nativa Flutter (`omniserv-mobile`)

#### 04. `M3-01` — Agenda y Gestión de Citas Móvil
- **Responsable:** José Manuel Villa / Ariel Guevara
- **Fecha de Conclusión:** 20 de octubre de 2026
- **Alcance Entregado:** Pantalla de citas con visualización diaria/semanal, filtrado por estado (pendiente, confirmada, completada, cancelada), modal para agendar cita con asignación de especialista y servicio.
- **Evidencia en Repositorio:** `omniserv-mobile/lib/modules/agenda/agenda_screen.dart` (402 líneas).

#### 05. `M3-02` — Módulo CRM y Fichas de Cliente en Móvil
- **Responsable:** José Manuel Villa
- **Fecha de Conclusión:** 22 de octubre de 2026
- **Alcance Entregado:** Buscador en tiempo real de clientes, consulta de historial de compras, cálculo de ticket promedio y frecuencia, junto con formulario de alta rápida de clientes.
- **Evidencia en Repositorio:** `omniserv-mobile/lib/modules/crm/clientes_screen.dart` (401 líneas).

#### 06. `M3-03` — Venta Rápida y Turno de Caja Móvil
- **Responsable:** Ariel Guevara
- **Fecha de Conclusión:** 24 de octubre de 2026
- **Alcance Entregado:** Punto de venta móvil touch con catálogo local, cálculo de IVA, descuentos, cobro en efectivo/tarjeta/transferencia, cálculo de cambio y generación de comprobante de venta.
- **Evidencia en Repositorio:** `omniserv-mobile/lib/modules/pos/cobrar_screen.dart` (587 líneas).

#### 07. `MOB-04` — Activación de Terminal Móvil por Licencia / PIN
- **Responsable:** Ariel Guevara
- **Fecha de Conclusión:** 25 de septiembre de 2026
- **Alcance Entregado:** Flujo de desbloqueo de la terminal móvil mediante clave única de activación (`OMNI-XXXX-XXXX`), validación de licencias de módulos y bloqueo por PIN de empleado.
- **Evidencia en Repositorio:** `omniserv-mobile/lib/core/license/`, `omniserv-mobile/lib/modules/activation/`.

---

### C. Sistema Web POS y Gestión Administrativa (`omniserv-web`)

#### 08. `M5-01` — Módulo Web de Punto de Venta (POS) y Turnos de Caja
- **Responsable:** Ariel Guevara
- **Fecha de Conclusión:** 26 de octubre de 2026
- **Alcance Entregado:** Apertura y cierre de turnos de caja (`cash_shifts`), control de saldo inicial/final, arqueo de caja, tickets inmutables y reversión mediante eventos de anulación sin borrado físico.
- **Evidencia en Repositorio:** `omniserv-web/src/views/Pos.svelte`, `omniserv-web/src/views/Inicio.svelte`.

#### 09. `M5-04` — Control de Inventario y Existencias
- **Responsable:** Ariel Guevara
- **Fecha de Conclusión:** 27 de octubre de 2026
- **Alcance Entregado:** Catálogo de productos, existencias por sucursal, alertas de stock mínimo, registro de movimientos (entrada, salida, ajuste) y deducción automática tras cada cobro de ticket.
- **Evidencia en Repositorio:** `omniserv-web/src/views/Inventario.svelte`, `omniserv-api/internal/modules/inventory/`.

#### 10. `M6-01` — Panel Administrativo y Configuración de Negocio
- **Responsable:** José Manuel Villa / Ariel Guevara
- **Fecha de Conclusión:** 27 de octubre de 2026
- **Alcance Entregado:** Módulo de administración de sucursales, creación de usuarios, asignación de roles, gestión de dispositivos vinculados y configuración de datos fiscales.
- **Evidencia en Repositorio:** `omniserv-web/src/views/Config.svelte`.

#### 11. `M6-02` — Dashboard y Analítica de Negocio
- **Responsable:** Ariel Guevara
- **Fecha de Conclusión:** 27 de octubre de 2026
- **Alcance Entregado:** Panel de métricas con ventas acumuladas del día/mes, ticket promedio, desglose por forma de pago, auditoría de turnos e historial completo de tickets.
- **Evidencia en Repositorio:** `omniserv-web/src/views/Reportes.svelte`, `omniserv-api/internal/modules/reports/`.

---

### D. Módulos Comerciales y Galería de Plantillas Interactivas

#### 12. `EXTRA-01` — Pasarela de Pagos Mercado Pago y Facturación de Suscripción
- **Responsable:** Ariel Guevara
- **Fecha de Conclusión:** 28 de octubre de 2026
- **Alcance Entregado:** Creación de preferencias de pago con `MP_ACCESS_TOKEN`, endpoint `POST /billing/checkout`, webhook IPN con validación de firma criptográfica y checkout en frontend.
- **Evidencia en Repositorio:** `omniserv-api/internal/modules/billing/`, `omniserv-web/src/views/Contratar.svelte`.

#### 13. `EXTRA-02` — Aprovisionamiento Automático de Tenants
- **Responsable:** Ariel Guevara
- **Fecha de Conclusión:** 28 de octubre de 2026
- **Alcance Entregado:** Migración `020_billing_subscriptions.sql` que crea automáticamente el tenant, cuenta de dueño, ajustes iniciales y claves de activación de terminal al confirmarse el pago.
- **Evidencia en Repositorio:** `omniserv-api/migrations/020_billing_subscriptions.sql`.

#### 14. `EXTRA-03` — Cotizador Interactivo "Arma tu Plan"
- **Responsable:** José Manuel Villa / Ariel Guevara
- **Fecha de Conclusión:** 28 de octubre de 2026
- **Alcance Entregado:** Cotizador en 3 pasos con 27 módulos seleccionables, carrusel horizontal, separación negocio/cliente, selección de paquetes dúo en cascada y validación de total mayor a $0.00.
- **Evidencia en Repositorio:** `omniserv-web/src/views/ArmaTuPlan.svelte`, `omniserv-servicios/src/views/ArmaTuPlan.svelte`.

#### 15. `TPL-01` — Plantilla Tienda Online E-commerce
- **Responsable:** José Manuel Villa
- **Fecha de Conclusión:** 28 de octubre de 2026
- **Alcance Entregado:** Catálogo digital con filtros por categoría, buscador, carrito lateral deslizable, checkout y personalización en vivo de paleta/tipografía.
- **Evidencia en Repositorio:** `omniserv-web/src/views/TiendaCliente.svelte`.

#### 16. `TPL-02` — Plantilla Portal de Citas y Reservas
- **Responsable:** José Manuel Villa
- **Fecha de Conclusión:** 28 de octubre de 2026
- **Alcance Entregado:** Selector de especialista, fecha, horario disponible, generación de folio de cita y personalización visual.
- **Evidencia en Repositorio:** `omniserv-web/src/views/AgendarCliente.svelte`.

#### 17. `TPL-03` — Plantilla Menú Digital QR & Comandas
- **Responsable:** José Manuel Villa
- **Fecha de Conclusión:** 28 de octubre de 2026
- **Alcance Entregado:** Carta virtual de alimentos/bebidas con envío de comanda a cocina y llamado a mesero.
- **Evidencia en Repositorio:** `omniserv-web/src/views/MenuRestaurante.svelte`.

#### 18. `TPL-04` — Plantilla Catálogo Mayorista B2B
- **Responsable:** José Manuel Villa
- **Fecha de Conclusión:** 28 de octubre de 2026
- **Alcance Entregado:** Lista de precios por volumen, fichas técnicas y generador de cotizaciones.
- **Evidencia en Repositorio:** `omniserv-web/src/views/CatalogoB2B.svelte`.

#### 19. `TPL-05` — Plantilla Vitrina y Stock en Vivo
- **Responsable:** José Manuel Villa
- **Fecha de Conclusión:** 28 de octubre de 2026
- **Alcance Entregado:** Consulta pública de existencias en mostrador desglosadas por sucursal y pasillo.
- **Evidencia en Repositorio:** `omniserv-web/src/views/VitrinaStock.svelte`.

#### 20. `TPL-06` — Plantilla Encargo y Pick-Up en Tienda
- **Responsable:** José Manuel Villa
- **Fecha de Conclusión:** 28 de octubre de 2026
- **Alcance Entregado:** Pedidos anticipados con generación de código QR para recolección directa en caja.
- **Evidencia en Repositorio:** `omniserv-web/src/views/EncargoPickUp.svelte`.

#### 21. `TPL-07` — Plantilla Portal de Autogestión de Clientes
- **Responsable:** José Manuel Villa
- **Fecha de Conclusión:** 28 de octubre de 2026
- **Alcance Entregado:** Historial de compras, reimpresión de tickets, autofacturación y consulta de puntos de lealtad.
- **Evidencia en Repositorio:** `omniserv-web/src/views/PortalCliente.svelte`.

#### 22. `TPL-08` — Plantilla Recepción Vehicular de Taller
- **Responsable:** José Manuel Villa
- **Fecha de Conclusión:** 28 de octubre de 2026
- **Alcance Entregado:** Hoja de inspección vehicular interactiva, diagrama de daños y checklist de pertenencias.
- **Evidencia en Repositorio:** `omniserv-web/src/views/RecepcionTaller.svelte`.

#### 23. `TPL-09` — Plantilla Gestor de Inventario Móvil con Escáner
- **Responsable:** Ariel Guevara
- **Fecha de Conclusión:** 28 de octubre de 2026
- **Alcance Entregado:** Interfaz de auditoría física de stock con simulación de escaneo de código de barras y ajuste rápido.
- **Evidencia en Repositorio:** `omniserv-web/src/views/GestorInventarioMovil.svelte`.

---

## 3. BLOQUE II: ACTIVIDADES EN CURSO / SEMANA ACTUAL (4 ACTIVIDADES)

*Ventana de ejecución: 29 de octubre al 04 de noviembre de 2026.*

### 24. `M7-01` — Integración Física de Impresión ESC/POS y Fallback
- **Responsables:** Julián David Sierra / Ariel Guevara
- **Prioridad:** ALTA
- **Inicio:** 29/10/2026 | **Compromiso:** 04/11/2026
- **Alcance Técnico:**
  1. Conectar el generador de bytes ya existente en `ticket_service.dart` con el canal Bluetooth BLE/Classic usando una librería de periféricos (`flutter_pos_printer_platform`).
  2. Implementar socket TCP/IP directo en puerto 9100 para impresoras térmicas de red LAN/Wi-Fi.
  3. Validar el fallback digital (comprobante PDF y copia a portapapeles) ante error de conexión física.
- **Criterio de Aceptación:** Impresión de un ticket de 58mm y 80mm en hardware físico real con corte de papel.

### 25. `M5-02` — Conexión de Plantillas Públicas al Backend Real
- **Responsables:** Ariel Guevara / José Manuel Villa
- **Prioridad:** MEDIA
- **Inicio:** 29/10/2026 | **Compromiso:** 03/11/2026
- **Alcance Técnico:**
  1. Habilitar endpoints públicos de lectura/escritura por slug de negocio: `POST /api/v1/public/:tenant/appointments` y `GET /api/v1/public/:tenant/catalog`.
  2. Conectar `AgendarCliente.svelte` para que las citas agendadas por clientes se registren en la base de datos central de OmniServ y aparezcan en el panel de citas del negocio (`Citas.svelte`).
- **Criterio de Aceptación:** Una cita registrada desde el enlace público aparece de inmediato en la agenda del administrador.

### 26. `H4` — Consolidación del Expediente de Arquitectura y ADRs
- **Responsable:** Ariel Guevara
- **Prioridad:** ALTA (Regularización)
- **Inicio:** 29/10/2026 | **Compromiso:** 02/11/2026
- **Alcance Documental:**
  - Compilar formalmente el registro de decisiones arquitectónicas (ADRs):
    - **ADR-01:** Monolito Go (Echo) con PostgreSQL y Row-Level Security.
    - **ADR-02:** Flutter con Drift + SQLCipher (cifrado AES-256 local para mPOS).
    - **ADR-03:** Local Outbox Engine con UUIDv7 para sincronización offline-first.
    - **ADR-04:** Generación binaria ESC/POS con fallback de comprobante web.
- **Criterio de Aceptación:** Documento formal PDF/Markdown `doc/ADR_REGISTRO_DECISIONES_ARQUITECTURA.md` finalizado.

### 27. `H5` — Informe de Sistema de Diseño y Semáforo UI/UX
- **Responsable:** José Manuel Villa
- **Prioridad:** NORMAL (Regularización)
- **Inicio:** 29/10/2026 | **Compromiso:** 03/11/2026
- **Alcance Documental:**
  - Documentar en la carpeta `UX/` el Design System aplicado: tipografías, tokens de espaciado, paletas cromáticas, estilo Neo-Brutalist y semáforo de pantallas completadas (100% móvil y web).
- **Criterio de Aceptación:** Archivo `UX/GUIA_DISENO_Y_SEMAFORO_UIUX.md` integrado en el repositorio.

---

## 4. BLOQUE III: ACTIVIDADES PROGRAMADAS Y CIERRE (10 ACTIVIDADES)

*Planificación para el periodo del 05 de noviembre al 05 de diciembre de 2026.*

### A. Semana 8: Control de Cambios y Pruebas Offline (05 al 11 de Noviembre)

#### 28. `H6` — Informe Comparativo Planeado vs. Real (Corte 1)
- **Responsables:** Equipo Completo (A. Guevara, J.M. Villa, J.D. Sierra)
- **Fecha:** 05/11/2026 al 08/11/2026 | **Prioridad:** ALTA
- **Entregable:** Informe formal académico comparando la planificación inicial de ClickUp vs. el avance real obtenido, detallando cómo se compensaron los hitos iniciales con la construcción de la pasarela Mercado Pago y el ecosistema de plantillas.

#### 29. `H8` — Integración Nube/API y Acta de Control de Cambios (CAB)
- **Responsables:** Ariel Guevara / Julián David Sierra
- **Fecha:** 08/11/2026 al 11/11/2026 | **Prioridad:** ALTA
- **Entregable:** Acta formal del Comité de Control de Cambios (CAB) documentando las decisiones de infraestructura, migraciones de base de datos y esquema de versionado semántico de la API.

---

### B. Semana 9: Resiliencia, Pruebas de Desconexión y Triage (12 al 18 de Noviembre)

#### 30. `M8-02` — Validación de Desconexión, Reintentos y Recuperación
- **Responsable:** Julián David Sierra
- **Fecha:** 12/11/2026 al 15/11/2026 | **Prioridad:** ALTA
- **Entregable:** Protocolo de prueba de corte de red: simular 50 ventas en la app móvil sin conexión, reactivar red y certificar que la sincronización con el servidor Go ingeste todos los registros sin generar duplicados.

#### 31. `H9` — Sesión de Bug Triage y Pruebas de Resiliencia
- **Responsable:** Julián David Sierra
- **Fecha:** 15/11/2026 al 18/11/2026 | **Prioridad:** URGENTE
- **Entregable:** Matriz de pruebas de estrés, seguridad y triage de errores con el criterio obligatorio: **0 defectos críticos o altos abiertos**.

---

### C. Semana 10: Pruebas Cruzadas y Sesión Go/No-Go (19 al 25 de Noviembre)

#### 32. `M8-01` — Pruebas Multiplataforma Integradas
- **Responsable:** Equipo Completo
- **Fecha:** 19/11/2026 al 22/11/2026 | **Prioridad:** ALTA
- **Entregable:** Validación de flujos cruzados: cliente compra en plantilla web -> ticket se refleja en panel administrativo -> empleado cobra saldo en app móvil.

#### 33. `H10` — Sesión Formal de Release Readiness y Go/No-Go
- **Responsables:** Equipo Completo
- **Fecha:** 23/11/2026 al 25/11/2026 | **Prioridad:** URGENTE
- **Entregable:** Checklist formal de liberación de versión y acta firmada de decisión Go/No-Go para congelar código de cara a la defensa final.

---

### D. Semana 11: Empaquetado, Release y Dossier Académico (26 de Noviembre al 02 de Diciembre)

#### 34. `M8-03` — Preparación de Despliegue de Demostración y Docker
- **Responsable:** Ariel Guevara
- **Fecha:** 26/11/2026 al 29/11/2026 | **Prioridad:** ALTA
- **Entregable:** Archivo `docker-compose.demo.yml` y script `make run-demo` que levante el backend en Go, las dos aplicaciones web y la base de datos con datos de prueba cargados. Compilación de APK de producción para Android.

#### 35. `H11` — Expediente Final de Titulación / Académico y Retrospectiva
- **Responsables:** Equipo Completo
- **Fecha:** 30/11/2026 al 02/12/2026 | **Prioridad:** ALTA
- **Entregable:** Documento maestro consolidado con evidencias H1 a H10, análisis retrospectivo, lecciones aprendidas y anexos de código.

---

### E. Cierre Final: Ensayos y Presentación Oficial (03 al 05 de Diciembre)

#### 36. `AJUSTES` — Colchón de Estabilización y Correcciones Finales
- **Responsable:** Equipo Completo
- **Fecha:** 03/12/2026 al 04/12/2026 | **Prioridad:** MEDIA
- **Entregable:** Correcciones cosméticas menores y congelamiento definitivo de ramas en Git (`main`).

#### 37. `CIERRE` — Demostración en Vivo y Defensa del Proyecto
- **Responsables:** Ariel Guevara, José Manuel Villa, Julián David Sierra
- **Fecha:** 05/12/2026 | **Prioridad:** ALTA
- **Entregable:** Presentación con diapositivas ejecutivas y demostración funcional en vivo (App Móvil + Terminal Web + Pasarela de Pagos + Sincronización Offline).

---

## 5. Matriz de Responsabilidades y Asignación Nominal (Límites WIP Scrumban)

Para garantizar la regla de **máximo 2 tareas activas simultáneas por desarrollador**:

| Desarrollador | Semana 7 (Actual) | Semana 8 | Semana 9 | Semana 10 | Semana 11 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Ariel Guevara** | `H4` (ADRs) + `M5-02` (Endpoints Públicos) | `H8` (CAB) | `M8-02` (Sync Backend) | `M8-01` (QA Web/API) | `M8-03` (Docker / APK) |
| **José Manuel Villa** | `H5` (Guía UI/UX) + `M5-02` (Integración Svelte) | `H6` (Corte 1) | `H9` (Pruebas UI/UX) | `M8-01` (QA Móvil) | `H11` (Dossier Final) |
| **Julián David Sierra** | `M7-01` (Driver ESC/POS) | `H6` (Métricas) | `H9` (Bug Triage) | `H10` (Go/No-Go) | `H11` (Retrospectiva) |

---

## 6. Diagrama de Flujo de la Ruta Crítica hacia el Cierre

```mermaid
flowchart LR
    subgraph S7["Semana 7 (Actual)"]
        H4["H4: ADRs"]
        H5["H5: UI/UX"]
        M701["M7-01: ESC/POS"]
        M502["M5-02: API Citas"]
    end

    subgraph S8["Semana 8"]
        H6["H6: Corte 1"]
        H8["H8: Control Cambios"]
    end

    subgraph S9["Semana 9"]
        M802["M8-02: Prueba Offline"]
        H9["H9: Bug Triage"]
    end

    subgraph S10["Semana 10"]
        M801["M8-01: QA Cruzado"]
        H10["H10: Go/No-Go"]
    end

    subgraph S11["Semana 11 & Cierre"]
        M803["M8-03: Docker/APK"]
        H11["H11: Expediente"]
        CIERRE["CIERRE: Defensa Final (05/Dic)"]
    end

    H4 --> H6
    H5 --> H6
    M701 --> H8
    M502 --> H8
    H6 --> M802
    H8 --> M802
    M802 --> H9
    H9 --> M801
    M801 --> H10
    H10 --> M803
    H10 --> H11
    M803 --> CIERRE
    H11 --> CIERRE
```

