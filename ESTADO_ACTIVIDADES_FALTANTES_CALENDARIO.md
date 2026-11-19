# Auditoría y Estado Real de Actividades: OmniServ

> **Referencia:** `Calendario_Actividades_Faltantes_Omni.pdf`  
> **Fecha de Análisis y Corte:** 29 de octubre de 2026  
> **Espacio del Proyecto:** Sistema Multitenant de Gestión y POS para PyMEs (`omni`)  
> **Metodología:** Scrumban (Límite WIP: máx. 2 tareas/dev)

---

## 1. Resumen Ejecutivo de la Auditoría

El documento `Calendario_Actividades_Faltantes_Omni.pdf` reflejaba un panorama desactualizado donde **8 actividades técnicas figuraban como "vencidas"** y **13 como programadas sin asignar**.

Tras auditar exhaustivamente el código fuente (`omniserv-api`, `omniserv-web`, `omniserv-mobile`, `omniserv-servicios` y `doc/`), se concluye que:
1. **El desarrollo de software está notablemente más avanzado de lo que reporta el PDF:**
   - La persistencia local cifrada SQLite/SQLCipher (`M4-01`) y el motor Outbox con idempotencia (`M4-02`) **ya están 100% implementados** en Flutter y Go.
   - Los módulos móviles de Agenda (`M3-01`), CRM (`M3-02`) y Venta Rápida (`M3-03`) cuentan con pantallas y lógica completas (`agenda_screen.dart`, `clientes_screen.dart`, `cobrar_screen.dart`).
   - Se desarrollaron módulos de alto valor agregado no contemplados en el cronograma original: pasarela de pago **Mercado Pago**, aprovisionamiento automático de tenants (`migración 020`), cotizador **Arma tu Plan** y **8 plantillas interactivas** con personalización en vivo.
2. **La brecha real no es técnica de programación, sino documental y de integración con hardware/nube:**
   - Los **hitos de gestión académica (H4, H5, H6, H7)** carecen de sus actas formales correspondientes.
   - Falta la integración directa física Bluetooth/LAN para las impresoras térmicas ESC/POS (`M7-01`) y la ejecución formal de las pruebas de resiliencia y corte de red (`M8-01`, `M8-02`).

---

## 2. Matriz Comparativa: Las 24 Actividades del PDF vs. Realidad en Código

| Cód. | Actividad / Entregable | Estado en PDF | Estado Real en Código | Observaciones y Evidencia en Repositorio |
| :--- | :--- | :--- | :--- | :--- |
| **H4** | Registro de Decisiones de Arquitectura y Dependencias | 🔴 Vencida (-30d) | 🟡 **85% Hecho (Falta formalizar)** | Stack Go + Postgres + Flutter + SQLite + JWT documentado en `doc/`. Falta compilar en acta ADR formal. |
| **H5** | Seguimiento UI/UX y Semáforo de Avance | 🔴 Vencida (-23d) | 🔴 **Pendiente Documental** | La UI está implementada en Svelte/Flutter, pero la carpeta `UX/` está vacía; falta reporte formal de Design System. |
| **M3-01** | Implementar agenda y citas en PWA / Móvil | 🔴 Vencida (-18d) | 🟢 **COMPLETADO (100%)** | Implementado en `omniserv-mobile` (`agenda_screen.dart`, 402 líneas) y en web (`AgendarCliente.svelte` y `Citas.svelte`). |
| **M3-02** | Implementar CRM móvil | 🔴 Vencida (-18d) | 🟢 **COMPLETADO (100%)** | Implementado en `omniserv-mobile` (`clientes_screen.dart`, 401 líneas) con historial, visitas y métricas por cliente. |
| **H6** | Informe Planeado vs. Real (Corte 1) | 🔴 Vencida (-16d) | 🔴 **Pendiente Documental** | Requiere redactar el informe comparativo académico con métricas de esfuerzo y desviaciones. |
| **M3-03** | Implementar venta rápida desde PWA / Móvil | 🔴 Vencida (-11d) | 🟢 **COMPLETADO (100%)** | Implementado en `omniserv-mobile` (`cobrar_screen.dart`, 587 líneas) y web (`Pos.svelte`) con cobro multiforma y caja. |
| **M4-01** | Implementar persistencia local SQLite/SQLCipher | 🔴 Vencida (-11d) | 🟢 **COMPLETADO (100%)** | Implementado con Drift + SQLCipher en `omniserv-mobile/lib/core/db/` (`encrypted_db.dart` y `local_db.dart`). |
| **M4-02** | Construir Local Outbox Engine y sincronización idempotente | 🔴 Vencida (-4d) | 🟢 **COMPLETADO (100%)** | Cola transaccional Outbox, UUIDv7, hash SHA-256 e idempotencia en `sync/outbox.dart` y Go API `/sync/push`. |
| **M5-01** | Completar módulo POS y caja | 🔵 En ventana actual | 🟢 **COMPLETADO (95%)** | Turnos de caja (`cash_shifts`), arqueo, venta e historial inmutable en `omniserv-api/internal/modules/pos/` y `Pos.svelte`. |
| **M5-02** | Completar módulo de citas y reservas | 🔵 En ventana actual | 🟡 **80% (Falta enlace API)** | Backend Go (`modules/appointments`) y vistas listas. Falta conectar `AgendarCliente.svelte` al endpoint real. |
| **H7** | Desarrollo Intensivo y Bitácora Scrumban | 🔵 En ventana actual | 🟡 **Código listo / Falta bitácora** | El software está desarrollado; falta formalizar la bitácora de tarjetas y límites WIP en ClickUp/PDF. |
| **M5-03** | Completar CRM e historial de clientes | ⚪ Programada (02/11) | 🟢 **Adelantado (90%)** | Backend `crm/`, `Clientes.svelte` y `PortalCliente.svelte` listos con monedero y tickets. Falta exportar a Excel. |
| **M5-04** | Completar control de inventario | ⚪ Programada (02/11) | 🟢 **Adelantado (90%)** | Backend `inventory/`, `Inventario.svelte` y `GestorInventarioMovil.svelte` con escaneo de código de barras. |
| **H8** | Integración Nube/API y Control de Cambios | ⚪ Programada (03/11) | 🟡 **Parcial** | Endpoints y sincronización listos; falta acta de reunión de Control de Cambios (CAB). |
| **M6-01** | Construir web administrativa | ⚪ Programada (09/11) | 🟢 **Adelantado (90%)** | `Config.svelte`, `GaleriaPlantillas.svelte` y administración de catálogo de productos/servicios operativos. |
| **M6-02** | Construir dashboards y analítica | ⚪ Programada (16/11) | 🟡 **75% (Adelantado)** | `Reportes.svelte` e `Inicio.svelte` calculan ventas, tickets y promedios. Falta gráficas exportables interactivas. |
| **M7-01** | Integrar POS local, impresión ESC/POS y fallback | ⚪ Programada (16/11) | 🟡 **65% (Parcial)** | Generador de bytes binarios ESC/POS y texto 58mm listo (`ticket_service.dart`). Falta driver Bluetooth BLE directo. |
| **H9** | Pruebas, Resiliencia y Bug Triage | ⚪ Programada (10/11) | ⚪ **Pendiente Programada** | Sesión formal de triage y reporte de cero defectos críticos abiertos. |
| **H10** | Release Readiness y Go/No-Go | ⚪ Programada (17/11) | ⚪ **Pendiente Programada** | Checklist de liberación y votación Go/No-Go para pase a versión final. |
| **M8-01** | Ejecutar pruebas multiplataforma | ⚪ Programada (23/11) | ⚪ **Pendiente Programada** | Batería de pruebas cruzadas simultáneas Web + Móvil + Backend. |
| **M8-02** | Validar sincronización y recuperación de conexión | ⚪ Programada (23/11) | ⚪ **Pendiente Programada** | Simulación de desconexión física de red, acumulación de 50+ ventas y recuperación Outbox. |
| **H11** | Expediente Final y Retrospectiva | ⚪ Programada (24/11) | ⚪ **Pendiente Programada** | Compilación de anexos, lecciones aprendidas y preparación para defensa. |
| **M8-03** | Preparar despliegue y versión demostrable | ⚪ Programada (30/11) | 🟡 **En curso** | Servicios corriendo en local (5173, 5174, 8080). Falta Docker Compose de producción unificado. |
| **CIERRE** | Cierre - Ajustes finales y presentación | ⚪ Programada (02/12) | ⚪ **Pendiente Programada** | Demostración final ante evaluadores. |

---

## 3. Lo que YA SE HIZO (Desbloqueado con éxito)

Las siguientes actividades marcadas como pendientes o atrasadas en el PDF **ya están terminadas a nivel de ingeniería de software**:

1. **Persistencia Cifrada Local SQLite/SQLCipher (`M4-01`)**:
   - `omniserv-mobile/lib/core/db/encrypted_db.dart`: Configuración con `package:sqlite3` y soporte SQLCipher con clave aleatoria de 32 bytes en `flutter_secure_storage`.
   - `omniserv-mobile/lib/core/db/local_db.dart`: Tablas relacionales completas para funcionamiento 100% desconectado.

2. **Motor Local Outbox e Idempotencia (`M4-02`)**:
   - `omniserv-mobile/lib/core/sync/outbox.dart`: Cola de eventos desacoplada con generación de `event_id` (UUIDv7) y digest criptográfico.
   - Backend Go (`omniserv-api/internal/modules/sync/`): Ingesta en lote con descarte de duplicados por clave primaria de evento.

3. **Módulos Móviles Nativos (`M3-01`, `M3-02`, `M3-03`)**:
   - `agenda_screen.dart`: Consulta, filtrado y creación de citas.
   - `clientes_screen.dart`: Búsqueda, métricas de cliente y alta en frío.
   - `cobrar_screen.dart`: Venta rápida en mostrador, arqueo de turno y cobro multiforma.

4. **Punto de Venta Web y Control de Caja (`M5-01`)**:
   - Apertura y cierre de turnos, arqueo ciego, emisión inmutable de comprobantes y catálogo con impuestos.

5. **Aportaciones Extraordinarias de Valor (No previstas en el PDF)**:
   - Integración completa con **Mercado Pago** (`internal/modules/billing/`) para suscripciones y cobro web.
   - Script de base de datos `020_billing_subscriptions.sql` para aprovisionamiento desatendido de tenants al pagar.
   - Cotizador **"Arma tu plan"** con 27 módulos interactivos y cálculo transparente de mensualidades.
   - **8 plantillas interactivas** con personalización de temas cromáticos, tipografía y logotipo en vivo.

---

## 4. Lo que REALMENTE FALTA POR HACER (Plan de Acción Priorizado)

A continuación se detalla lo que resta para completar el proyecto al 100%:

### A. Tareas Técnicas Prioritarias (Código e Infraestructura)

1. **Completar Driver de Impresión Bluetooth ESC/POS Directo (`M7-01`)**:
   - *Situación actual:* El formateador de bytes ESC/POS binario está listo en `ticket_service.dart`, pero la pantalla sólo simula el envío con un SnackBar o copia texto.
   - *Acción requerida:* Conectar el envío real de bytes a la impresora térmica mediante Bluetooth clásico / BLE (usando un plugin como `flutter_pos_printer_platform` o `print_bluetooth_thermal`) o vía socket TCP/IP (puerto 9100).

2. **Conectar Plantillas Públicas con los Endpoints Reales del Backend (`PM-01`, `M5-02`)**:
   - *Situación actual:* Vistas como `AgendarCliente.svelte` y `TiendaCliente.svelte` funcionan de forma interactiva con datos simulados (mock).
   - *Acción requerida:* Exponer endpoints públicos autenticados por tenant (ej. `POST /api/v1/public/:tenant/appointments` y `GET /api/v1/public/:tenant/catalog`) para que los clientes finales guarden reservas e interactúen con la base de datos real sin requerir credenciales de empleado.

3. **Ejecutar Pruebas de Resiliencia y Corte de Red (`M8-01`, `M8-02`, `H9`)**:
   - *Acción requerida:* Realizar una sesión de prueba física:
     1. Poner el teléfono móvil en modo avión.
     2. Registrar 10 ventas y 3 citas en `omniserv-mobile`.
     3. Reactivar WiFi.
     4. Verificar que el Outbox envíe los eventos y que aparezcan reflejados en el panel web (`omniserv-web`) sin duplicados ni errores de sincronización.

4. **Entorno de Producción y Webhook de Mercado Pago (`PB-01`, `PB-02`)**:
   - *Acción requerida:* Desplegar la API en un servidor con dominio público y certificado SSL (vía Nginx / Cloudflare / Let's Encrypt) para que el Webhook `POST /billing/webhook` de Mercado Pago pueda recibir las notificaciones IPN reales.

5. **Compilación de Release para Móvil (`PB-04`, `M8-03`)**:
   - *Acción requerida:* Generar el archivo `.apk` firmado de Android para instalación directa en dispositivos de demostración.

---

### B. Hitos de Gestión y Entregables Académicos (Documentación Faltante)

Para regularizar la situación administrativa ante evaluadores o docentes, es indispensable formalizar los siguientes documentos:

1. **H4 — Registro Formal de Decisiones de Arquitectura (ADR)**:
   - Compilar en un solo documento formal las justificaciones técnicas ya implementadas:
     - ADR-01: Adopción de Go (Echo) para el API central multitenant con aislamiento RLS.
     - ADR-02: Flutter para terminal móvil con persistencia SQLite + SQLCipher (cifrado AES-256 local).
     - ADR-03: Arquitectura Offline-First mediante cola transaccional Outbox con UUIDv7.
     - ADR-04: Driver ESC/POS con fallback de ticket digital.

2. **H5 — Seguimiento UI/UX y Sistema de Diseño**:
   - Crear el documento en la carpeta `UX/` detallando:
     - Design System (paleta cromática, tipografías Plus Jakarta Sans / JetBrains Mono / Caveat, componentes neo-brutalist).
     - Semáforo de pantallas (móvil y web) y pruebas de usabilidad completadas.

3. **H6 — Informe Planeado vs. Real (Corte 1)**:
   - Redactar el balance justificando que los retrasos teóricos iniciales se compensaron con un avance técnico superior (incorporación de pasarela de pago, cotizador de suscripciones y 8 plantillas completas).

4. **H7 / H8 — Bitácora Scrumban y Registro de Control de Cambios (CAB)**:
   - Documentar el histórico de pull requests / commits y actas de cambios técnicos mayores.

5. **H10 / H11 / CIERRE — Dossier Final y Presentación Demostrable**:
   - Preparar la presentación ejecutiva, guion de demostración en vivo (POS web + App móvil + Cotizador) y retrospectiva del proyecto para la fecha de cierre (05 de diciembre de 2026).

---

## 5. Calendario y Ruta Crítica de Cierre (Noviembre - Diciembre 2026)

```mermaid
flowchart TD
    A["H4, H5, H6: Regularización Documental y ADRs"] --> B["M7-01: Pruebas de Impresión ESC/POS y Hardware"]
    B --> C["M5-02 & PM-01: Conectar AgendarCliente a API Real"]
    C --> D["M8-01 & M8-02: Pruebas de Resiliencia Offline y Outbox"]
    D --> E["H9 & H10: Bug Triage y Go/No-Go Release"]
    E --> F["M8-03 & H11: APK de Release, Docker y Dossier Final"]
    F --> G["CIERRE: Presentación y Defensa del Proyecto (05/Dic/2026)"]
```

| Semana | Fechas | Objetivos Prioritarios | Responsable Sugerido |
| :--- | :--- | :--- | :--- |
| **Semana 7** | 29 Oct - 04 Nov | Regularizar actas H4, H5 y H6. Conectar `AgendarCliente.svelte` al backend. | Ariel Guevara / J.M. Villa |
| **Semana 8** | 05 Nov - 11 Nov | Pruebas de impresión ESC/POS física y validación de Outbox sin red. | Julián David Sierra |
| **Semana 9** | 12 Nov - 18 Nov | Pruebas de resiliencia (H9), triage de errores y estabilización general. | Equipo Completo |
| **Semana 10** | 19 Nov - 25 Nov | Sesión formal Go/No-Go (H10) y compilación de release APK. | Equipo Completo |
| **Semana 11** | 26 Nov - 02 Dic | Dossier final de evidencias (H11) y Docker Compose de demostración. | Equipo Completo |
| **Cierre** | 03 Dic - 05 Dic | Ensayo general y presentación final del proyecto. | Equipo Completo |

