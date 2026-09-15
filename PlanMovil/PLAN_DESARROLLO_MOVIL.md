# 📱 Plan de Proceso de Desarrollo Móvil — OmniServ

Documento rector del ciclo de vida, metodología ágil, justificación de arquitectura y selección de framework tecnológico para la aplicación móvil **OmniServ Mobile**.

---

## 1. Metodología de Desarrollo: Scrumban (Scrum + Kanban)

Para el desarrollo de la aplicación móvil de OmniServ se adopta **Scrumban**, una metodología híbrida que combina la estructura y cadencia de **Scrum** (sprints cortos de 2 semanas, ceremonias ágiles, entregables funcionales) con la flexibilidad y control de flujo de **Kanban** (tablero visual WIP limitado, entrega continua, respuesta rápida a requerimientos de campo).

### 1.1 Fases del Proceso Móvil

```
┌─────────────────┐     ┌─────────────────┐     ┌─────────────────┐     ┌─────────────────┐     ┌─────────────────┐
│ 1. Descubrimiento│ ──> │ 2. Prototipado  │ ──> │ 3. Construcción │ ──> │ 4. QA & Testing │ ──> │ 5. Despliegue & │
│  y Requisitos   │     │    UX/UI Mobile │     │   Iterativa     │     │    Seguridad    │     │   Distribución  │
└─────────────────┘     └─────────────────┘     └─────────────────┘     └─────────────────┘     └─────────────────┘
```

1. **Fase 1: Descubrimiento y Contrato de API (Sprints 0-1)**:
   - Levantamiento de casos de uso móvil (Cobro rápido POS, Gestión de Agenda, Monitoreo de KPIs, CRM y Ajuste de Stock).
   - Definición del contrato de datos REST/JSON y protocolo de sincronización Offline (Outbox).
2. **Fase 2: Arquitectura y Diseño Visual (Sprint 1)**:
   - Creación del Design System móvil (OmniColors, tipografías Plus Jakarta Sans y JetBrains Mono, botones sin radio, estética de alta densidad).
   - Estructuración de capas de software (Clean State Pattern con Provider + Service Layer).
3. **Fase 3: Construcción Modular e Integración Continua (Sprints 2-4)**:
   - Desarrollo de pantallas principales: `HoyScreen` (Dashboard), `CobrarScreen` (POS Mostrador), `AgendaScreen` (Citas), `MasScreen` (Submódulos de Clientes, Inventario, Proveedores y Reportes).
   - Implementación de la cola de eventos local (`Outbox`) para continuidad operativa offline.
4. **Fase 4: Pruebas, Rendimiento y Seguridad (Sprint 5)**:
   - Pruebas en dispositivos físicos reales (Android y tablets de punto de venta).
   - Pruebas de pérdida y recuperación de red (simulación de cortes WiFi/4G).
   - Validación de seguridad: almacenamiento seguro de tokens, desafío MFA TOTP y aislamiento de multitenancy.
5. **Fase 5: Despliegue y Mantenimiento**:
   - Generación de artefactos optimizados (APK / AAB / IPA).
   - Integración con el pipeline de CI/CD para compilación y versionado semántico.

---

## 2. Justificación de la Arquitectura Móvil

La arquitectura de **OmniServ Mobile** está diseñada bajo el principio **Offline-First**, desacoplada en 4 capas bien delimitadas para maximizar la mantenibilidad, velocidad y estabilidad:

```
┌─────────────────────────────────────────────────────────────┐
│ 1. CAPA DE PRESENTACIÓN (UI & Widgets)                      │
│    • Screens: Shell, Hoy, Cobrar (POS), Agenda, Sub-screens │
│    • Widgets modulares y diseño adaptativo                  │
├─────────────────────────────────────────────────────────────┤
│ 2. CAPA DE ESTADO GLOBAL (State Management)                 │
│    • AppState (ChangeNotifier + Provider)                   │
│    • Carrito, Turno activo, Catálogo, Citas, Notificaciones │
├─────────────────────────────────────────────────────────────┤
│ 3. CAPA DE SERVICIOS Y PERSISTENCIA LOCAL (Service Layer)   │
│    • ApiClient (HTTP REST, interceptores JWT, refresh auto)  │
│    • LocalOutboxEngine (SharedPreferences / SQLite)         │
├─────────────────────────────────────────────────────────────┤
│ 4. CAPA DE DOMINIO Y MODELOS (Domain / Models)              │
│    • User, Tenant, Shift, Sale, Appointment, Customer, Item │
└─────────────────────────────────────────────────────────────┘
```

### ¿Por qué esta arquitectura?

1. **Continuidad Operativa (Offline-First Real)**:
   - El punto de venta en mostrador no puede detenerse si se interrumpe la conexión inalámbrica.
   - La arquitectura intercepta fallos de red y encola las transacciones en el motor local `Outbox`, retornando confirmación inmediata al cajero y sincronizando en lote (`POST /sync/batch`) al restablecerse el enlace.
2. **Fuente Única de Verdad (Single Source of Truth)**:
   - El estado global gestionado por `AppState` desacopla completamente las vistas de la lógica de red. Si el stock cambia tras un cobro o sincronización, toda la UI se actualiza reactivamente sin necesidad de recargas manuales.
3. **Mantenibilidad y Escalabilidad**:
   - Cada submódulo (Citas, Inventario, CRM, Auditoría) opera como una extensión modular independiente, permitiendo activar u ocultar secciones según los permisos y módulos contratados por el tenant (`tenants.modules`).

---

## 3. Justificación del Framework Móvil: Flutter (Dart)

Para el cliente móvil de OmniServ se seleccionó **Flutter** sobre alternativas como React Native, Kotlin Multiplatform, Ionic o desarrollo nativo tradicional (Swift / Kotlin).

### 3.1 Tabla Comparativa de Selección Tecnológica

| Criterio de Decisión | Flutter (Elegido) | React Native | PWA / Ionic | Nativo Puro (Kotlin/Swift) |
|---|---|---|---|---|
| **Rendimiento de Renderizado** | ⭐⭐⭐⭐⭐ (Motor gráfico Skia/Impeller a 60/120 FPS directos) | ⭐⭐⭐⭐ (Bridge JS / TurboModules con overhead) | ⭐⭐ (Lento en listas largas en WebView) | ⭐⭐⭐⭐⭐ (Excelente, pero costo x2) |
| **Consistencia Visual Multiplataforma** | ⭐⭐⭐⭐⭐ (Pixel-perfect garantizado en cualquier pantalla) | ⭐⭐⭐ (Depende de componentes nativos del SO) | ⭐⭐⭐ (Problemas de renderizado en navegadores viejos) | ⭐⭐ (Diseños duplicados difíciles de homologar) |
| **Comportamiento Offline y Almacenamiento** | ⭐⭐⭐⭐⭐ (I/O asíncrono y persistencia sólida sin bloqueos) | ⭐⭐⭐⭐ (Depende de librerías de terceros con desincronización) | ⭐⭐ (Limitaciones severas de storage en iOS Safari) | ⭐⭐⭐⭐⭐ (Excelente) |
| **Velocidad de Desarrollo (Time-to-Market)** | ⭐⭐⭐⭐⭐ (Un solo codebase para Android e iOS con Hot Reload) | ⭐⭐⭐⭐ (Un solo codebase con complejidad de dependencias nativas) | ⭐⭐⭐⭐ (Rápido, pero experiencia de usuario deficiente) | ⭐⭐ (Doble equipo, doble tiempo y costo) |
| **Integración con Periféricos POS (Bluetooth / ESC-POS)** | ⭐⭐⭐⭐⭐ (Acceso directo a streams de bytes y sockets térmicos) | ⭐⭐⭐ (Configuración compleja de puentes nativos) | ⭐ (Imposible imprimir directo sin cuadros de diálogo) | ⭐⭐⭐⭐⭐ (Excelente) |

### 3.2 Razones Principales para Elegir Flutter

1. **Motor de Renderizado Propio sin Puente JavaScript**:
   - A diferencia de React Native, Flutter no depende de un "bridge" entre JavaScript y el hilo nativo. Se compila a código de máquina nativo (AOT), eliminando saltos de frames durante el cobro rápido o el desplazamiento en catálogos de cientos de ítems.
2. **Identidad Visual Idéntica a la Web (Zero UI Drift)**:
   - OmniServ requiere una estética corporativa estricta: tarjetas sin bordes redondeados excesivos, dividers de 1px hairline, tipografía monoespaciada para tickets y alineación milimétrica. Flutter garantiza que la app se vea exactamente igual en un teléfono Android de bajo costo que en una tablet de alta gama.
3. **Manejo Nativo de Tickets Térmicos (ESC/POS)**:
   - Flutter permite renderizar vistas previas en texto plano monospace y convertir texto a comandos binarios ESC/POS para impresoras térmicas Bluetooth/WiFi de 58mm y 80mm de forma inmediata.
4. **Eficiencia en Hardware Modesto**:
   - Las PyMEs suelen utilizar teléfonos comerciales o terminales móviles Android de gama de entrada. Flutter ofrece un consumo de RAM controlado (40-70 MB), evitando cierres inesperados por falta de memoria (`Out of Memory`).

---

## 4. Estándares de Seguridad en el Proceso Móvil

1. **Almacenamiento Seguro de Sesiones**:
   - Access tokens de corta duración (~10 min) gestionados en memoria; credenciales y llaves persistidas con cifrado a nivel de sistema operativo.
2. **Autenticación en Dos Factores (MFA TOTP)**:
   - Soporte nativo para pantallas de desafío de 6 dígitos con sincronización de tiempo.
3. **Vinculación de Dispositivos por PIN (Device Pairing)**:
   - Enrolamiento de terminales móviles mediante código de un solo uso de 8 caracteres, registrando huella del dispositivo (`os_info`, `app_version`, `device_id`) en el audit log del backend.
4. **Principio de Confianza Cero (Zero Trust Client)**:
   - La aplicación móvil nunca calcula precios finales definitivos ni confía en su propio reloj; el servidor recalcula impuestos, valida topes de descuento por tenant y detecta desvíos de reloj (Clock Drift).

---

## 5. Cronograma y Entregables del Proceso Móvil

| Hito / Sprint | Entregable Principal | Criterio de Aceptación |
|---|---|---|
| **Sprint 1: Base & Auth** | Shell, Theme, Conexión API, Login y MFA | Sesión persistida, refresh automático y desafío TOTP completado |
| **Sprint 2: Operación POS** | Catálogo, Carrito, Turnos y Cobro Multi-método | Cobro en Efectivo/Tarjeta/Transferencia con apertura y cierre de caja auditados |
| **Sprint 3: Agenda & Clientes** | Calendario de citas, creación y CRM | Agendamiento en tiempo real y edición de historial de clientes |
| **Sprint 4: Inventario & Outbox** | Semáforo de stock, ajuste ±1 y cola Offline | Registro de ventas sin red y sincronización en lote al restablecerse |
| **Sprint 5: Tickets & Hardening** | Visor térmico ESC/POS y pruebas de carga | Impresión y reimpresión de comprobantes y validación en dispositivos físicos |
