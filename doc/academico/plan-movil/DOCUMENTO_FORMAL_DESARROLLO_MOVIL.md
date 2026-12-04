# DOCUMENTO FORMAL DE INGENIERÍA DE SOFTWARE
# PLAN INTEGRAL DE DESARROLLO DE LA APLICACIÓN MÓVIL OMNISERV

---

**Proyecto:** OmniServ Mobile — Sistema POS Móvil y Gestión Operativa Multi-Tenant  
**Nombre de la Aplicación:** OmniServ POS & Mobile Ops  
**Equipo de Desarrollo:** OmniDev Core Team  
**Integrantes y Roles:**
- **Ariel Miranda** — *Líder de Proyecto & Arquitecto de Software Móvil*
- **Ingeniero de Software Frontend/Móvil** — *Especialista Flutter / UI-UX*
- **Ingeniero Backend & Base de Datos** — *Especialista Go / PostgreSQL RLS*
- **Especialista QA & DevOps** — *Automatización de Pruebas y CI/CD*

**Fecha:** Septiembre 2026  
**Versión:** 1.0.0  
**Metodología:** Scrumban (Scrum + Kanban)  
**Formato Normativo:** APA 7.ª Edición  

---

## 1. Planteamiento del Problema

### 1.1 Contexto y Diagnóstico
En el sector contemporáneo de servicios, gastronomía (restaurantes, cafeterías) y comercio minorista (*retail*), la agilidad en la atención al cliente, la continuidad operativa y la confiabilidad del registro de transacciones son factores críticos para la rentabilidad y satisfacción del usuario. Tradicionalmente, los negocios han dependido de sistemas de Punto de Venta (*POS - Point of Sale*) basados en computadoras de escritorio fijas, terminales dedicadas con licenciamiento privativo de alto costo, o soluciones web puras dependientes en un 100% de una conexión estable a Internet.

### 1.2 Problemática Identificada
A través del análisis operativo y pruebas de campo en micro, pequeñas y medianas empresas, se identificaron las siguientes deficiencias estructurales:

1. **Vulnerabilidad a Caídas de Conectividad (Dependencia Online):** Las fallas recurrentes en el suministro de internet o la inestabilidad de las redes Wi-Fi locales provocan el bloqueo total de la facturación y toma de comandas, ocasionando colas de espera, pérdida directa de ingresos y frustración en el consumidor.
2. **Falta de Movilidad y Lentitud en Punto de Venta:** Los camareros y dependientes se ven forzados a desplazarse continuamente hacia una estación fija para capturar pedidos o emitir cobros, incrementando los tiempos de servicio en un 40% respecto a la atención a pie de mesa o en mostrador dinámico.
3. **Desincronización de Inventarios y Multi-Sucursal:** Negocios con múltiples puntos de venta o almacenes sufren sobreventa (*stockouts*) y discrepancias de existencias debido a la latencia de sincronización entre terminales.
4. **Complejidad y Desconexión con Periféricos:** Dificultad para integrar de manera nativa e instantánea hardware comercial de bajo costo, tales como impresoras térmicas de tickets (ESC/POS) vía Bluetooth/USB/Red, cajones de dinero y lectores de códigos de barras.
5. **Riesgos de Seguridad e Integridad en Entornos Multi-Tenant:** En aplicaciones compartidas en la nube, la falta de aislamiento estricto de datos entre empresas clientes (*tenants*) y el cálculo de precios editable desde el cliente móvil representan un riesgo crítico de fraude e inseguridad.

---

## 2. Objetivo General y Específicos

### 2.1 Objetivo General
Diseñar, desarrollar e implementar una aplicación móvil multiplataforma de alta fidelidad y rendimiento para el sistema **OmniServ**, que opere como un Punto de Venta móvil inteligente (*mPOS*) y centro de gestión de operaciones, dotada de capacidades *Offline-First* con sincronización bidireccional automática, integración directa con impresoras térmicas ESC/POS y aislamiento de datos *Multi-Tenant* respaldado por un backend seguro en Go y PostgreSQL.

### 2.2 Objetivos Específicos
1. Implementar una arquitectura móvil *Offline-First* con motor local de cola de salida (*Local Outbox Queue*) que garantice la operatividad ininterrumpida de ventas, facturación y comandas aún en ausencia total de conexión a red.
2. Construir una interfaz de usuario optimizada con una tasa de renderizado constante de 60 a 120 fotogramas por segundo (FPS) utilizando Flutter, reduciendo el tiempo de captura y cobro de pedidos a menos de 15 segundos.
3. Integrar un subsistema modular de impresión de tickets térmicos con compatibilidad universal para el estándar binario ESC/POS mediante interfaces Bluetooth BLE/Classic, USB OTG y TCP/IP.
4. Garantizar la seguridad transaccional mediante autenticación JWT con rotación de tokens, almacenamiento seguro de credenciales locales y el principio de recálculo y validación *Zero-Trust* en el servidor.
5. Establecer un ciclo de vida de desarrollo ágil basado en la metodología *Scrumban*, con un plan exhaustivo de pruebas automatizadas y despliegue continuo (CI/CD).

---

## 3. Definición de Requerimientos

### 3.1 Requerimientos Funcionales (RF)

| ID | Nombre | Descripción Detallada | Prioridad |
| :--- | :--- | :--- | :--- |
| **RF-01** | **Autenticación y Selección de Tenant** | Inicio de sesión seguro con correo y contraseña. Soporte de JWT, decodificación del identificador de empresa (`tenant_id`), selección de sucursal asignada y cierre de sesión con invalidación de token. | Alta (Crítica) |
| **RF-02** | **Catálogo y Consulta de Productos** | Exploración de catálogo categorizado, búsqueda predictiva en tiempo real por nombre/SKU, visualización de precios, impuestos, variantes y existencias disponibles en memoria local. | Alta |
| **RF-03** | **Gestión de Carrito y Venta Rápida** | Adición instantánea de productos al carrito, ajuste dinámico de cantidades, cálculo de subtotales, descuentos aplicables e impuestos desglosados en tiempo real. | Alta (Crítica) |
| **RF-04** | **Motor de Cobro y Métodos de Pago** | Procesamiento de ventas soportando múltiples formas de pago (Efectivo, Tarjeta de Crédito/Débito, Transferencia, Pago Mixto), cálculo automático de cambio en efectivo. | Alta (Crítica) |
| **RF-05** | **Operación Offline y Sincronización Outbox** | Capacidad de registrar órdenes y ventas sin conexión. Las transacciones se almacenan localmente en una cola FIFO con UUIDv7 y se sincronizan automáticamente al recuperar la red. | Alta (Crítica) |
| **RF-06** | **Emisión e Impresión de Tickets (ESC/POS)** | Generación programática de bytes ESC/POS para impresión inmediata de tickets de venta, comandas de cocina y precuentas vía Bluetooth, USB o Red Ethernet/Wi-Fi. | Alta |
| **RF-07** | **Control de Caja y Turnos (Arqueo X / Z)** | Apertura de turno con fondo inicial, registro de entradas/salidas de efectivo, cálculo de balance esperado y emisión de corte de caja X (parcial) y Z (cierre final). | Media-Alta |
| **RF-08** | **Gestión de Clientes** | Búsqueda, registro y asignación rápida de clientes a la venta para efectos de facturación, historial y programas de fidelización. | Media |
| **RF-09** | **Monitoreo de Dashboard y Métricas** | Visualización en tiempo real de ventas acumuladas del día, ticket promedio, productos más vendidos y estado de conectividad/sincronización. | Media |
| **RF-10** | **Historial y Reimpresión de Transacciones** | Consulta de ventas pasadas filtradas por fecha o estado, detalle de ítems cobrados y opción de reimpresión de comprobantes. | Media |
| **RF-11** | **Gestión de Comandas y Mesas (Hostelería)** | Vista de distribución de mesas, apertura de cuentas, adición de pedidos por rondas y envío diferenciado a estaciones de cocina/barra. | Media-Alta |
| **RF-12** | **Manejo de Roles y Permisos en UI** | Adaptación dinámica de las opciones visuales según el rol del usuario (Cajero, Mesero, Administrador de Sucursal). | Alta |

### 3.2 Requerimientos No Funcionales (RNF)

| ID | Categoría | Criterio de Aceptación / Especificación |
| :--- | :--- | :--- |
| **RNF-01** | **Rendimiento y Fluidez** | La interfaz gráfica debe mantener una tasa mínima de 60 FPS sin caídas de cuadros (*jank*). La respuesta al interactuar con el carrito debe ser menor a 50 ms. |
| **RNF-02** | **Consumo de Memoria y Recursos** | La huella de memoria RAM de la aplicación no debe exceder los 80 MB en reposo ni los 150 MB en picos de alta carga transaccional. |
| **RNF-03** | **Disponibilidad y Resiliencia** | Tolerancia absoluta a fallos de red. El 100% de las operaciones locales de venta deben completarse en modo desconectado sin pérdida de datos. |
| **RNF-04** | **Seguridad en Reposo y Tránsito** | Comunicación obligatoria mediante HTTPS / TLS 1.3 con certificados válidos. Almacenamiento seguro de tokens y claves mediante Android Keystore / iOS Keychain (*EncryptedSharedPreferences*). |
| **RNF-05** | **Principio Zero-Trust Backend** | El cliente móvil no fija precios finales ni totales en la base de datos central. El backend en Go recalcula y valida exhaustivamente todos los montos e impuestos antes de persistir la venta. |
| **RNF-06** | **Compatibilidad Multiplataforma** | Soporte garantizado para sistemas operativos Android 8.0 (API nivel 26) o superior, e iOS 14.0 o superior, manteniendo paridad visual y funcional del 100%. |
| **RNF-07** | **Tiempo de Sincronización** | El procesamiento de la cola de transacciones locales pendientes (*Outbox*) debe completarse en menos de 3 segundos una vez reestablecido el enlace a Internet para lotes de hasta 50 ventas. |
| **RNF-08** | **Usabilidad e Ergonomía** | Diseño táctil optimizado para pantallas de 5.5 a 11 pulgadas (smartphones y tablets), con zonas de toque (*touch targets*) de al menos 48x48 dp conforme a los estándares de Material Design 3. |

---

## 4. Plan del Proceso de Desarrollo Móvil (Metodología Ágil)

### 4.1 Selección Metodológica: *Scrumban*
Para el desarrollo de **OmniServ Mobile**, se ha seleccionado el marco ágil híbrido **Scrumban** (combinación sinérgica de *Scrum* y *Kanban*). Esta elección responde a la naturaleza dual del proyecto:
1. **Estructura por Sprints (Scrum):** Permite planificar iteraciones de 2 semanas enfocadas en objetivos estratégicos (Módulos de Autenticación, POS, Offline Engine, Impresión ESC/POS).
2. **Flujo Continuo y Límites WIP (Kanban):** Permite gestionar eficazmente la incertidumbre en la integración con hardware periférico (impresoras Bluetooth/USB) y la resolución ágil de bugs con límites de trabajo en progreso (*Work In Progress - WIP*).

```
   ┌────────────────────────────────────────────────────────────────────────┐
   │                       CICLO ÁGIL SCRUMBAN OMNISERV                      │
   └────────────────────────────────────────────────────────────────────────┘
        │
        ▼
   [ Product Backlog ] ──► [ Sprint Planning (2 semanas) ]
                                   │
                                   ▼
              ┌───────────────────────────────────────────────┐
              │           TABLERO KANBAN DE EJECUCIÓN         │
              │  [To Do] ──► [In Dev (WIP: 3)] ──► [In QA]     │
              │                      │               │        │
              │                      ▼               ▼        │
              │              [Device Test] ──► [Done (Merged)]│
              └───────────────────────────────────────────────┘
                                   │
                                   ▼
        [ Sprint Review & Demo ] ──► [ Sprint Retrospective & CI/CD Release ]
```

### 4.2 Fases, Actividades y Entregables

| Fase / Etapa | Actividades Principales | Entregables Formales |
| :--- | :--- | :--- |
| **Fase 1: Descubrimiento & Diseño** *(Semanas 1-2)* | - Levantamiento de requerimientos y casos de uso.<br>- Diseño del sistema de diseño (Design Tokens, Temas Claro/Oscuro en Figma).<br>- Definición de contratos de API REST (OpenAPI 3.0). | - Especificación de Requerimientos (SRS).<br>- Prototipo navegable en Figma.<br>- Contratos JSON / Endpoints validados. |
| **Fase 2: Arquitectura Base & Auth** *(Semanas 3-4)* | - Configuración del entorno Flutter, Dart SDK y Lints.<br>- Implementación de la capa de servicios HTTP y almacenamiento seguro.<br>- Flujo de autenticación JWT y decodificación de tenant. | - Proyecto base Flutter configurado con CI/CD.<br>- Módulo funcional de Login y validación de tokens. |
| **Fase 3: Core POS & State Management** *(Semanas 5-6)* | - Implementación de `AppState` centralizado con `Provider`.<br>- Vistas de Catálogo, Búsqueda, Filtrado y Carrito de Compras.<br>- Módulo de Checkout con selección de múltiples medios de pago. | - Módulo POS de Venta Rápida operativo en memoria.<br>- Pruebas unitarias de cálculo de carrito. |
| **Fase 4: Motor Offline & Outbox Engine** *(Semanas 7-8)* | - Implementación de almacenamiento local de persistencia (SQLite/SharedPreferences).<br>- Desarrollo de `LocalOutboxEngine` con UUIDv7.<br>- Mecanismo de sincronización en segundo plano y resolución de conflictos. | - Módulo de ventas operando en modo 100% offline.<br>- Suite de pruebas de resiliencia y reconexión. |
| **Fase 5: Impresión ESC/POS & Periféricos** *(Semanas 9-10)* | - Integración de drivers de impresión térmica Bluetooth/USB/Red.<br>- Generador de tickets en formato binario ESC/POS.<br>- Pruebas de compatibilidad con hardware físico (impresoras de 58mm y 80mm). | - Submódulo de emisión e impresión de tickets certificado.<br>- Arqueo de caja X y Z integrado. |
| **Fase 6: Pruebas Globales, QA & Lanzamiento** *(Semanas 11-12)* | - Pruebas de integración E2E en dispositivos Android e iOS.<br>- Auditoría de seguridad y análisis estático con `flutter analyze`.<br>- Generación de ejecutables Release (APK, AAB, IPA) y documentación técnica. | - Paquetes ejecutables Release optimizados.<br>- Manual de usuario y reporte de pruebas de calidad. |

---

## 5. Justificación de la Arquitectura de Software

### 5.1 Arquitectura Seleccionada: *Clean State Layered Architecture (Offline-First)*
La arquitectura de OmniServ Mobile se fundamenta en una separación estricta de responsabilidades dividida en **4 Capas Principales**, integrando el patrón de diseño reactivo unidireccional (*Unidirectional Data Flow*) y el principio *Offline-First*:

1. **Capa de Presentación (*Presentation Layer - UI & Widgets*):**  
   Compuesta exclusivamente por Widgets declarativos (`StatelessWidget` y `StatefulWidget` reactivos). Esta capa no contiene lógica de negocio ni cálculos financieros; delega todas las acciones al gestor de estado.
2. **Capa de Estado Global (*State Management Layer - AppState / Provider*):**  
   Implementada mediante `ChangeNotifier` de la librería `Provider`. Centraliza la fuente de la verdad (*Single Source of Truth*) para el catálogo, el carrito, el estado de conectividad y la sesión del usuario. Notifica a la UI únicamente cuando existen mutaciones reales de estado.
3. **Capa de Servicios y Persistencia (*Service & Data Layer*):**  
   Contiene el cliente de red `ApiClient` (comunicación HTTP REST con el backend Go) y el motor `LocalOutboxEngine` (gestión de la cola local de transacciones pendientes). Abstrae el origen de los datos para que el resto de la aplicación sea agnóstica a si la información proviene de la memoria local o de la nube.
4. **Capa de Dominio y Modelos (*Domain Models Layer*):**  
   Estructuras de datos inmutables en Dart con serialización JSON segura (`Product`, `Sale`, `SaleItem`, `User`, `TenantConfig`).

```
   ┌────────────────────────────────────────────────────────────────────────┐
   │               ARQUITECTURA POR CAPAS - OMNISERV MOBILE                 │
   └────────────────────────────────────────────────────────────────────────┘

    ┌──────────────────────────────────────────────────────────────────────┐
    │ 1. PRESENTATION LAYER (Flutter Declarative UI / Screens & Widgets)   │
    │    [LoginScreen] [PosScreen] [CheckoutModal] [SettingsScreen]        │
    └──────────────────────────────────┬───────────────────────────────────┘
                                       │ Escucha / Dispara Eventos
                                       ▼
    ┌──────────────────────────────────────────────────────────────────────┐
    │ 2. STATE MANAGEMENT LAYER (ChangeNotifier - AppState Provider)       │
    │    • Gestor de Carrito  • Catálogo en Memoria  • Estado de Conexión  │
    └───────────────────┬──────────────────────────────┬───────────────────┘
                        │                              │
        (Si hay Red)    │                              │ (Si no hay Red / Fallback)
        ▼               ▼                              ▼
    ┌───────────────────────────┐              ┌───────────────────────────┐
    │ 3.1 Network Service Layer │              │ 3.2 Local Persistence     │
    │     [ApiClient (HTTP)]    │              │     [LocalOutboxEngine]   │
    │     • Auth JWT Bearer     │              │     • Cola FIFO (UUIDv7)  │
    │     • Endpoints REST Go   │              │     • Secure Storage      │
    └─────────────┬─────────────┘              └─────────────┬─────────────┘
                  │                                          │
                  │ Sincronización Automática                │
                  └──────────────────◄───────────────────────┘
                                     │
                                     ▼
    ┌──────────────────────────────────────────────────────────────────────┐
    │ 4. DOMAIN & HARDWARE LAYER                                           │
    │    • Domain Models (Product, Sale, Tenant)                           │
    │    • ESC/POS Byte Generator (Bluetooth BLE / USB OTG / LAN)          │
    └──────────────────────────────────────────────────────────────────────┘
```

### 5.2 Justificación de Decisiones Arquitectónicas
- **Garantía de Continuidad de Negocio:** La arquitectura *Offline-First* asegura que el cajero o mesero nunca experimente bloqueos de pantalla por pérdida de señal.
- **Mantenibilidad y Escalabilidad:** El desacoplamiento entre UI y lógica de servicios permite modificar la capa de red o el motor de base de datos sin alterar las pantallas de la aplicación.
- **Seguridad Zero-Trust:** El cálculo local en `AppState` sirve exclusivamente para previsualización inmediata en UI; la persistencia final en base de datos central es validada y recalculada por el backend en Go.

---

## 6. Diagrama de Arquitectura e Interacción de Componentes

### 6.1 Diagrama de Componentes del Sistema

```mermaid
graph TD
    subgraph Client_App ["OmniServ Mobile App (Flutter)"]
        UI["Capa de Presentación (UI Widgets)"]
        State["Gestor de Estado (AppState - Provider)"]
        Outbox["Local Outbox Engine (FIFO Queue)"]
        LocalDB[("Almacenamiento Local (Secure Storage)")]
        ESC["Driver de Impresión (ESC/POS Generator)"]
        HttpService["Servicio de Red (ApiClient)"]
    end

    subgraph Backend_Cloud ["Backend Cloud (Go Engine)"]
        Gateway["REST API Gateway (Gin/Chi Router)"]
        AuthMid["Middleware JWT & Tenant Extraction"]
        PosEngine["POS Domain Engine (Zero-Trust Calc)"]
        Postgres[("PostgreSQL Multi-Tenant DB (RLS)")]
    end

    subgraph Peripherals ["Periféricos Físicos"]
        Printer["Impresora Térmica (Bluetooth / USB / Red)"]
    end

    UI -->|Acciones de Usuario| State
    State -->|Notifica Cambios| UI
    State -->|Genera Venta| Outbox
    Outbox -->|Persiste Transacción| LocalDB
    State -->|Genera Formato| ESC
    ESC -->|Envía Bytes RAW| Printer
    Outbox -->|Si Online: Sincroniza| HttpService
    HttpService -->|HTTPS / TLS 1.3| Gateway
    Gateway --> AuthMid
    AuthMid --> PosEngine
    PosEngine -->|SET LOCAL app.tenant_id| Postgres
```

### 6.2 Flujo de Interacción: Proceso de Venta y Sincronización
1. **Captura:** El usuario agrega productos al carrito en `PosScreen`.
2. **Cálculo UI:** `AppState` computa el subtotal local para retroalimentación instantánea.
3. **Checkout:** Se confirma el pago y se emite la orden con un identificador único temporal **UUIDv7**.
4. **Impresión Local:** `ESC/POS Generator` envía los comandos binarios a la impresora térmica vía Bluetooth/USB sin esperar respuesta del servidor.
5. **Enrutamiento de Datos:**
   - *Escenario Conectado:* `ApiClient` despacha la venta vía HTTP POST a `/api/v1/pos/sales`. El backend valida el inventario, recalcula precios y responde con código HTTP 201 Created.
   - *Escenario Desconectado:* La venta entra inmediatamente en la cola `LocalOutboxEngine`. Al reanudarse la conectividad, un *Worker* asíncrono vacía la cola en orden FIFO garantizando la consistencia eventual.

---

## 7. Propuesta y Justificación de Patrones de Diseño

| Patrón de Diseño | Tipo | Aplicación en OmniServ Mobile | Justificación Técnica |
| :--- | :--- | :--- | :--- |
| **Repository Pattern** | Estructural | Abstracción de acceso a datos para productos, clientes y ventas. | Oculta la complejidad del almacenamiento heterogéneo (Memoria Local vs API Remota), ofreciendo una interfaz unificada a la capa de estado. |
| **State / ChangeNotifier** | Comportamiento | Gestión reactiva de estado global en `AppState`. | Permite la propagación eficiente de eventos y redibujado selectivo de Widgets (*rebuilds* granulares), evitando el acoplamiento directo entre vistas. |
| **Outbox Pattern** | Arquitectural | Motor de cola local de transacciones pendientes de sincronización. | Resuelve el problema de la pérdida de transacciones en operaciones desconectadas mediante garantías de entrega *At-Least-Once*. |
| **Adapter / Factory Method** | Creacional / Estructural | Conexión con impresoras térmicas (Bluetooth BLE, Classic, USB OTG, TCP/IP). | Estandariza la comunicación con periféricos de múltiples fabricantes bajo una interfaz común `PrinterDeviceAdapter`. |
| **Observer Pattern** | Comportamiento | Monitoreo del estado de conectividad (*Network Connectivity Listener*). | Permite reaccionar automáticamente ante cambios de red (Offline $\leftrightarrow$ Online) disparando la sincronización de fondo sin intervención del usuario. |
| **Singleton / Service Locator** | Creacional | Instancias globales de `ApiClient`, `StorageService` y `SecurityContext`. | Optimiza el uso de recursos evitando la instanciación redundante de clientes HTTP, conexiones de almacenamiento y sockets de red. |

---

## 8. Justificación de los Frameworks de Desarrollo Móvil

### 8.1 Evaluación Comparativa Multicriterio

Para seleccionar el framework de desarrollo móvil óptimo para OmniServ, se realizó una evaluación técnica comparando las cuatro opciones más consolidadas de la industria:

| Criterio de Evaluación | Flutter (Google) | React Native (Meta) | PWA / Ionic | Swift / Kotlin (Nativo) |
| :--- | :---: | :---: | :---: | :---: |
| **Rendimiento de Renderizado** | **Excelente (AOT / 60-120 FPS)** | Bueno (JSI / Hermes) | Regular (DOM Web) | **Excelente (Nativo Puro)** |
| **Consistencia UI Multiplataforma** | **100% Idéntica (Motor Propio)** | Variable (Widgets Nativos) | Variable (CSS) | 0% (Doble Desarrollo) |
| **Acceso a Hardware (Bytes ESC/POS)** | **Directo (N-Channels / Sockets)** | Requiere Bridges Complejos | Muy Limitado (Sandbox Web) | **Directo y Nativo** |
| **Consumo de Memoria RAM** | **Bajo (45 - 75 MB)** | Moderado (80 - 130 MB) | Alto (120 - 200 MB) | **Mínimo (35 - 60 MB)** |
| **Costo y Tiempo de Desarrollo** | **Bajo (Única Base de Código)** | Bajo (Única Base de Código)| Muy Bajo | Muy Alto (Doble Equipo) |
| **Estabilidad de Ecosistema** | **Muy Alta (Google SDK)** | Alta | Alta | Máxima |

### 8.2 Justificación Técnica de la Elección de Flutter (Dart)
La elección de **Flutter** se fundamenta en las siguientes ventajas competitivas críticas para un sistema POS:
1. **Motor Gráfico Autónomo (Impeller / Skia):** A diferencia de React Native o PWA, Flutter no utiliza puentes (*bridges*) JavaScript ni el DOM web. Dibuja cada píxel directamente en el lienzo del dispositivo mediante código máquina compilado por adelantado (*Ahead-Of-Time - AOT*), eliminando el *lag* visual en catálogos extensos.
2. **Control Binario de Periféricos:** Soporta la transmisión ininterrumpida de secuencias de bytes binarios directos a través de sockets TCP y canales serie Bluetooth, indispensable para el protocolo **ESC/POS** de impresoras térmicas.
3. **Eficiencia en Hardware Económico:** Funciona con fluidez en dispositivos móviles de gama de entrada (Android Go / 2GB RAM), habituales en terminales de bajo costo para puntos de venta.
4. **Unificación de Código:** Permite mantener una única base de código fuente tanto para teléfonos móviles, tablets como versiones de escritorio si el negocio lo requiere en el futuro.

---

## 9. Esquema y Plan de Pruebas de Calidad

### 9.1 Matriz de Niveles de Prueba

| Nivel de Prueba | Alcance y Objetivo | Herramientas Utilizadas | Criterio de Aceptación |
| :--- | :--- | :--- | :--- |
| **Pruebas Unitarias (*Unit Tests*)** | Validar la lógica de negocio pura: cálculo de totales, impuestos, validaciones de formularios y serialización JSON de modelos. | `flutter_test`, `test` | Cobertura mínima de código > 80% en lógica de cálculo y modelos. 100% de tests aprobados. |
| **Pruebas de Widgets (*Widget Tests*)** | Verificar el comportamiento de la interfaz de usuario de forma aislada: interacción con botones, renderizado condicional de roles y mensajes de error. | `flutter_test` (WidgetTester) | Validación de renderizado correcto en temas claro y oscuro, sin excepciones de desbordamiento de píxeles (*overflows*). |
| **Pruebas de Integración (*E2E*)** | Evaluar el flujo completo de usuario: Login $\rightarrow$ Selección de Producto $\rightarrow$ Cobro $\rightarrow$ Impresión $\rightarrow$ Cierre de Turno. | `integration_test`, Emuladores Android / iOS | Flujo transaccional completado en menos de 5 segundos sin bloqueos ni fugas de memoria. |
| **Pruebas de Resiliencia Offline** | Validar la captura de ventas en modo avión y la posterior sincronización masiva al restaurar la red. | Mocks de Red, Network Interceptor | 0% de pérdida de transacciones. Consistencia absoluta en el orden FIFO del Outbox. |
| **Pruebas de Hardware Mockup** | Simulación de conexión y envío de secuencias de bytes ESC/POS a impresoras virtuales y físicas de 58mm/80mm. | Emulador de Socket TCP ESC/POS, Impresoras de prueba | Verificación de corte de papel, densidad de impresión y código de barras legibles. |

---

## 10. Estrategia de Versionamiento y Gestión de Configuración

### 10.1 Esquema de Ramificación (*Branching Strategy*)
Se adopta una variante profesional de **Git Flow / GitHub Flow**:

- `main`: Rama de producción protegida. Contiene únicamente código estable, auditado y listo para despliegue en tiendas de aplicaciones (*App Store / Google Play*).
- `develop`: Rama principal de integración. Agrupa las características completadas para pruebas consolidadas en entornos de *Staging*.
- `feature/<nombre-tarea>`: Ramas temporales para el desarrollo de funcionalidades específicas (ej. `feature/escpos-printer-service`, `feature/offline-sync-engine`).
- `hotfix/<incidencia>`: Ramas de emergencia derivadas de `main` para corregir errores críticos en producción.

### 10.2 Nomenclatura de Versiones (SemVer 2.0)
Se adopta el estándar de **Versionamiento Semántico (Semantic Versioning 2.0.0)** combinado con el código de compilación de Flutter:

$$\text{v}\mathbf{MAJOR}.\mathbf{MINOR}.\mathbf{PATCH}+\mathbf{BUILD}$$

- **MAJOR (1.x.x):** Cambios arquitecturales incompatibles o rediseños mayores de la plataforma.
- **MINOR (x.1.x):** Nuevos módulos o funcionalidades que mantienen compatibilidad hacia atrás (ej. adición del módulo de gestión de mesas).
- **PATCH (x.x.1):** Corrección de errores, parches de seguridad y optimizaciones menores.
- **BUILD (+1, +2...):** Número entero incremental automático para control de versiones en compilaciones de Google Play Console y Apple TestFlight.

---

## 11. Cronograma de Actividades y Mecanismos de Seguimiento

### 11.1 Estructura Temporal y Asignación de Roles (12 Semanas)

| Hito / Actividad | Duración Estimada | Semanas | Responsable Principal | Mecanismo de Control |
| :--- | :---: | :---: | :--- | :--- |
| **H1: Levantamiento, SRS y Prototipado UI/UX** | 2 Semanas | Sem 1 - 2 | Ariel Miranda / UI Designer | Aprobación de Prototipo Figma y SRS |
| **H2: Arquitectura Base, Secure Auth & Multi-Tenant** | 2 Semanas | Sem 3 - 4 | Ariel Miranda / Mobile Dev | Code Review & Merged PR en `develop` |
| **H3: Módulo Core POS, Carrito y Catálogo Reactivo** | 2 Semanas | Sem 5 - 6 | Desarrollador Móvil Flutter | Demo Funcional Sprint Review 1 |
| **H4: Motor Offline-First y Cola Outbox Resiliente** | 2 Semanas | Sem 7 - 8 | Arquitecto / Mobile Dev | Pruebas de Desconexión Automatizadas |
| **H5: Subsistema ESC/POS, Control de Caja & Reportes** | 2 Semanas | Sem 9 - 10 | Mobile Dev / Hardware Spec | Pruebas de Impresión con Hardware Físico |
| **H6: QA Integral, CI/CD, Seguridad y Release v1.0** | 2 Semanas | Sem 11 - 12 | Especialista QA / DevOps / Todo el Equipo | Pipeline CI Aprobado & APK/AAB Generado |

### 11.2 Mecanismos de Seguimiento y Control de Avance
1. **Reuniones Diarias de Sincronización (*Daily Standups - 15 min*):** Identificación de bloqueos y alineación operativa.
2. **Diagrama de Flujo Acumulado (*Cumulative Flow Diagram - CFD*):** Monitoreo del tiempo de ciclo (*Cycle Time*) y tiempo de entrega (*Lead Time*).
3. **Límites de Trabajo en Progreso (*WIP Limits*):** Máximo 3 tareas simultáneas en la columna *In Development* para evitar cuellos de botella.
4. **Matriz de Riesgos y Planes de Contingencia:** Identificación temprana de retrasos en la integración con librerías de hardware y provisión de emuladores virtuales de contingencia.

---

## 12. Referencias Bibliográficas (APA 7.ª Edición)

- Gamma, E., Helm, R., Johnson, R., & Vlissides, J. (1994). *Design Patterns: Elements of Reusable Object-Oriented Software*. Addison-Wesley.
- Google Developers. (2024). *Flutter architectural overview and rendering pipeline*. Flutter Documentation. https://docs.flutter.dev/resources/architectural-overview
- Ladas, C. (2009). *Scrumban - Essays on Kanban Systems for Lean Software Development*. Modus Cooperandi Press.
- Martin, R. C. (2018). *Clean Architecture: A Craftsman's Guide to Software Structure and Design*. Prentice Hall.
- Osterwalder, A., & Pigneur, Y. (2010). *Business Model Generation: A Handbook for Visionaries, Game Changers, and Challengers*. John Wiley & Sons.
- Schwaber, K., & Sutherland, J. (2020). *The Scrum Guide: The Definitive Guide to Scrum: The Rules of the Game*. Scrum.org.
