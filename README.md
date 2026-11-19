# OmniServ

Plataforma SaaS multitenant modular de punto de venta (POS), gestión operativa, agenda de citas, CRM e inventario para pequeñas y medianas empresas de servicios (talleres, clínicas, estéticas, centros de mantenimiento y comercios afines).

Diseñado bajo principios de monolito modular de alto rendimiento, bajo consumo de recursos (CPU/RAM), aislamiento estricto de datos con Row Level Security (RLS) y sincronización multipantalla.

---

## Tabla de Contenidos

- [Resumen del Sistema](#resumen-del-sistema)
- [Arquitectura y Tecnologías](#arquitectura-y-tecnologias)
- [Estructura del Proyecto](#estructura-del-proyecto)
- [Módulos Funcionales](#modulos-funcionales)
- [Seguridad y Control de Acceso](#seguridad-y-control-de-acceso)
- [Instalación y Puesta en Marcha](#instalacion-y-puesta-en-marcha)
  - [Requisitos Previos](#requisitos-previos)
  - [Servicios de Base de Datos y Cache](#servicios-de-base-de-datos-y-cache)
  - [Backend (API en Go)](#backend-api-en-go)
  - [Aplicación Web (Svelte 5)](#aplicacion-web-svelte-5)
  - [Aplicación Móvil (Flutter)](#aplicacion-movil-flutter)
- [Credenciales de Demostración](#credenciales-de-demostracion)
- [Especificaciones de API](#especificaciones-de-api)
- [Licencia](#licencia)

---

## Resumen del Sistema

OmniServ unifica la administración de un negocio en tres superficies complementarias:

1. **Panel y Operación Web:** Interfaz administrativa completa para dueños y gerentes, gestión de catálogos, reportes contables, configuración de sucursal y caja de mostrador.
2. **Aplicación Móvil:** Herramienta ágil para técnicos, cajeros y administradores en campo o salón (cobro rápido, control de agenda, ficha e historial de clientes, y ajustes de inventario).
3. **Punto de Venta Local (Terminal POS):** Arquitectura pensada para soporte de contingencia y resiliencia ante cortes de red.

---

## Arquitectura y Tecnologías

### Backend (omniserv-api)

- **Lenguaje:** Go (Golang) con framework Echo v4.
- **Base de Datos:** PostgreSQL 16 con Row Level Security (RLS) mandatorio por `tenant_id`.
- **Cache y Sesión:** Redis 7 para listas de revocación y limitación de tasa (Rate Limiting).
- **Autenticación:** JWT con criptografía asimétrica RSA (RS256), refresh tokens revocables y soporte MFA basado en TOTP.
- **Auditoría:** Registro de auditoría append-only para eventos de caja, anulaciones de venta y cambios sensibles.

### Frontend Web (omniserv-web)

- **Framework:** Svelte 5 + Vite + TypeScript.
- **Estilos:** Vanilla CSS con variables de diseño, tipografía suiza/moderna (Plus Jakarta Sans, JetBrains Mono) y soporte responsivo.
- **Gestión de Estado:** Runes reactivos de Svelte 5 y cliente API centralizado con refresco automático de sesión.

### Móvil (omniserv-mobile)

- **Framework:** Flutter (Android / iOS).
- **Estado:** ChangeNotifier con Provider.
- **Cliente HTTP:** Wrapper tipado con manejo de tokens en almacenamiento seguro y selección dinámica de host.

---

## Estructura del Proyecto

```text
OmniServ/
├── doc/
│   ├── estado-implementacion.md         # Estado detallado de avance técnico
│   └── recomendacion-stack-y-seguridad.md # Especificación de arquitectura y decisiones
├── omniserv-api/                         # Servidor backend monolítico en Go
│   ├── cmd/
│   │   ├── api/                         # Punto de entrada del servidor HTTP
│   │   └── seed/                        # Script de inicialización de datos de prueba
│   ├── internal/
│   │   ├── modules/                     # Módulos desacoplados de dominio
│   │   │   ├── appointments/            # Citas y agenda
│   │   │   ├── auth/                    # Autenticación, usuarios y MFA
│   │   │   ├── catalog/                 # Catálogo de servicios y productos
│   │   │   ├── crm/                     # Clientes e historial
│   │   │   ├── inventory/               # Control de existencias y movimientos
│   │   │   ├── pos/                     # Turnos de caja y ventas
│   │   │   ├── reports/                 # Analítica y KPIs operativos
│   │   │   ├── sync/                    # Contratos de sincronización
│   │   │   └── tenant/                  # Gestión de inquilinos y módulos
│   │   └── platform/                    # Configuración, DB, middleware y logging
│   ├── migrations/                      # Migraciones SQL numeradas con RLS
│   └── keys/                            # Par de claves RSA para JWT
├── omniserv-web/                         # Aplicación Web SPA en Svelte 5
│   ├── src/
│   │   ├── lib/                         # Tipos, formato y cliente API
│   │   └── views/                       # Vistas: Inicio, POS, Citas, Clientes,
│   │                                    # Inventario, Reportes y Configuración
├── omniserv-mobile/                      # Aplicación móvil en Flutter
│   ├── lib/
│   │   ├── models/                      # Modelos de dominio tipados
│   │   ├── screens/                     # Pantallas principales y sub-pantallas
│   │   ├── services/                    # Cliente de red y almacenamiento
│   │   ├── state/                       # Estado global AppState
│   │   └── theme/                       # Tokens de diseño y colores
└── docker-compose.yml                    # Contenedores de desarrollo (Postgres y Redis)
```

---

## Módulos Funcionales

### 1. Punto de Venta y Flujo de Caja (POS)

- Apertura de turno con registro de fondo inicial de caja.
- Catálogo interactivo con soporte de productos y servicios.
- Cálculo de impuestos y descuentos con recálculo estricto en el servidor.
- Múltiples métodos de pago: Efectivo, Tarjeta y Transferencia.
- Arqueo y cierre de turno con conteo ciego de efectivo y cálculo de diferencias.
- Anulación de tickets auditada: no altera el registro original, genera un evento de anulación inmutable (`sale_voids`).

### 2. Agenda y Citas

- Programación de citas asociadas a cliente, técnico/personal y fecha-hora.
- Control de ciclo de vida de la cita: Pendiente, Confirmada, Completada, Cancelada o No presentado (No-show).
- Filtros por fecha y panel rápido de próximas citas en pantalla de inicio.

### 3. CRM y Fichas de Clientes

- Registro de ficha de cliente (nombre, teléfono, correo y notas de preferencia).
- Búsqueda en tiempo real.
- Edición de fichas.
- Modal de historial integral: visualización de todas las ventas y citas registradas del cliente.

### 4. Inventario y Control de Stock

- Monitoreo de existencias en tiempo real con indicador de stock crítico.
- Ajustes manuales rápidos (+1 / -1) y ajustes detallados con motivo (compra, merma, devolución).
- Deducción automática de inventario al concretar ventas en el POS.
- Directorio y gestión de proveedores.

### 5. Reportes y Analítica

- Resumen ejecutivo del día: total cobrado, número de tickets, efectivo en caja y alertas.
- Historial cronológico de transacciones.
- Monitoreo de métricas mensuales.

---

## Seguridad y Control de Acceso

- **Aislamiento Multitenant:** Cada consulta a base de datos establece la variable de sesión `SET LOCAL app.tenant_id = ?`, asegurando que ninguna entidad acceda a datos de otro inquilino mediante políticas de PostgreSQL Row Level Security (RLS).
- **Control de Acceso Basado en Roles (RBAC):**
  - `superadmin`: Administración global de plataforma y tenants.
  - `owner`: Control total del tenant, reportes, usuarios y configuración.
  - `admin`: Gestión de catálogo, inventario, reportes y caja.
  - `cajero`: Operación de caja, cobros, agenda y CRM.
  - `tecnico`: Visualización de agenda y clientes asignados.
  - `solo_agenda`: Acceso exclusivo a lectura y agendamiento de citas.
- **Autenticación en Dos Pasos (MFA / TOTP):** Compatible con aplicaciones como Google Authenticator o Microsoft Authenticator.
- **Aislamiento de Red Móvil:** Configuración de seguridad de red con `network_security_config` para entornos locales y túnel ADB.

---

## Instalación y Puesta en Marcha

### Requisitos Previos

- Docker y Docker Compose
- Go 1.22 o superior
- Node.js 18+ y pnpm
- Flutter SDK 3.19+ (para la versión móvil)

### Servicios de Base de Datos y Cache

Inicie los contenedores de PostgreSQL y Redis:

```bash
docker compose up -d
```

### Backend (API en Go)

1. Ingrese al directorio del backend:

   ```bash
   cd omniserv-api
   ```

2. Inicialice la base de datos con los datos semilla de prueba:

   ```bash
   go run ./cmd/seed
   ```

3. Ejecute el servidor API:

   ```bash
   go run ./cmd/api
   ```

   El servidor estará disponible en `http://localhost:8080`.

### Aplicación Web (Svelte 5)

1. Ingrese al directorio web:

   ```bash
   cd omniserv-web
   ```

2. Instale dependencias:

   ```bash
   pnpm install
   ```

3. Inicie el servidor de desarrollo:

   ```bash
   c
   ```

   La aplicación web se abrirá en `http://localhost:5173`.

### Aplicación Móvil (Flutter)

1. Ingrese al directorio móvil:
   ```bash
   cd omniserv-mobile
   ```
2. Obtenga los paquetes de Flutter:
   ```bash
   flutter pub get
   ```
3. Conecte su dispositivo físico o emulador con depuración USB habilitada y configure el reenvío de puerto:
   ```bash
   adb reverse tcp:8080 tcp:8080
   ```
4. Ejecute la aplicación:
   ```bash
   flutter run
   ```

---

## Credenciales de Demostración

| Rol                 | Correo Electrónico      | Contraseña      | Superficie Principal |
| ------------------- | ----------------------- | --------------- | -------------------- |
| Propietario / Owner | admin@demo.com          | OmniServ2026!   | Web y Móvil          |
| Cajero              | cajero@demo.com         | Cajero123!      | Web y Móvil          |
| Superadministrador  | admin@omniserv.internal | SuperAdmin2026! | Panel de Plataforma  |

---

## Especificaciones de API

La API REST expone los siguientes grupos de rutas principales bajo el prefijo `/api/v1`:

- `/auth`: Autenticación, emisión de tokens, MFA, control de sesiones y gestión de dispositivos.
- `/pos`: Turnos de caja (`/shifts`), registro de ventas (`/sales`) y anulación de tickets.
- `/appointments`: Creación, actualización de estado y listado de citas.
- `/customers`: CRUD de clientes y consulta de historial unificado.
- `/inventory`: Existencias, ajustes de stock y catálogo de proveedores.
- `/catalog`: Ítems del catálogo, precios base e impuestos.
- `/reports`: Indicadores clave de rendimiento (KPIs), ventas del día y métricas mensuales.
- `/tenant`: Configuración del inquilino, activación de módulos y parámetros fiscales.

---

## Licencia

Este proyecto está bajo licencia privada para fines comerciales y de desarrollo institucional de OmniServ. Todos los derechos reservados.
