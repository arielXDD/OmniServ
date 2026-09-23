# OmniServ — Estado del Proyecto, Avances y Pendientes

Fecha de actualizacion: Septiembre 2026  
Archivo: ESTADO_Y_PENDIENTES.md (Raiz del proyecto)

---

## 1. Arquitectura General y Servicios Locales

| Servicio | Tecnologia | Puerto / Entorno | Proposito | Estado |
| :--- | :--- | :--- | :--- | :--- |
| **OmniServ Servicios** | Svelte 5 + Vite + TypeScript | http://localhost:5174/ | Portal de demostracion interactiva de plantillas y cotizador | Operativo |
| **OmniServ Web (POS)** | Svelte 5 + Vite + TypeScript | http://localhost:5173/ | Sistema de punto de venta, caja, inventario y gestion | Operativo |
| **OmniServ API** | Go + SQLite / PostgreSQL | http://localhost:8080/ | Backend REST, autenticacion JWT y logica de sincronizacion | Operativo |
| **OmniServ Movil** | Flutter + Dart | Android / iOS / Emulador | Aplicacion movil para cobro rapido y desbloqueo por PIN | Operativo |

---

## 2. Funcionalidades Completadas e Implementadas

### A. Modulo Cotizador "Arma tu Plan"

| Caracteristica | Archivos Involucrados | Descripcion Tecnica | Estado |
| :--- | :--- | :--- | :--- |
| **Estructura por pasos numerados (1, 2, 3)** | `ArmaTuPlan.svelte`, `Contratar.svelte` | Organizacion en 3 pasos: Escala del negocio, Giro comercial y Modulos adicionales con insignias numeradas. | Completado |
| **Carruseles horizontales con flechas** | `ArmaTuPlan.svelte`, `Contratar.svelte` | Desplazamiento horizontal fluido con botones previo/siguiente en selectores de escala y giros. | Completado |
| **Separacion tematica Negocio / Cliente** | `ArmaTuPlan.svelte`, `Contratar.svelte` | Filtrado visual y seleccion diferenciada (azul para negocio, verde esmeralda para cliente). | Completado |
| **Modales de detalle y recomendacion** | `ArmaTuPlan.svelte`, `Contratar.svelte` | Ventana emergente por servicio con descripcion detallada, beneficios, dependencias y justificacion. | Completado |
| **Boton y confirmacion de borrado** | `ArmaTuPlan.svelte`, `Contratar.svelte` | Boton para vaciar el carrito con ventana modal de confirmacion antes de reiniciar valores. | Completado |
| **Validacion estricta de monto $0.00** | `ArmaTuPlan.svelte`, `Contratar.svelte` | Bloqueo del avance a pago si el total es $0.00 o no se ha seleccionado ningun servicio con costo. | Completado |
| **Sincronizacion multi-proyecto** | `omniserv-servicios`, `omniserv-web` | Paridad completa de logica y estilos entre ambas aplicaciones web. | Completado |

### B. Galeria de Plantillas Interactivas (Lado Cliente y Negocio)

| Plantilla | Archivo Vista | Descripcion | Tipo de Interaccion | Estado |
| :--- | :--- | :--- | :--- | :--- |
| **Tienda Online E-commerce** | `TiendaCliente.svelte` | Catalogo con filtros de categoria, favoritos, carrito lateral y checkout. | Interactiva | Completado |
| **Portal de Citas y Reservas** | `AgendarCliente.svelte` | Seleccion de especialista, fecha, hora, duracion y confirmacion con folio. | Interactiva | Completado |
| **Menu Digital QR y Cocina** | `MenuRestaurante.svelte` | Carta virtual, envio de comanda a cocina y llamado a meseros en sala. | Interactiva | Completado |
| **Catalogo Mayorista B2B** | `CatalogoB2B.svelte` | Matriz de precios por volumen, fichas tecnicas y cotizador formal PDF. | Interactiva | Completado |
| **Vitrina y Stock en Vivo** | `VitrinaStock.svelte` | Consulta de existencias en tiempo real, filtro por sucursal y pasillo/estante. | Interactiva | Completado |
| **Encargo y Pick-Up en Caja** | `EncargoPickUp.svelte` | Pedidos anticipados para recoger en tienda con generacion de codigo QR. | Interactiva | Completado |
| **Portal Cliente / Mi Cuenta** | `PortalCliente.svelte` | Historial de compras, tickets digitales, autofacturacion CFDI y monedero. | Interactiva | Completado |
| **Recepcion Vehicular Taller** | `RecepcionTaller.svelte` | Registro de vehiculo, diagrama de danos, checklist de inventario e impresion. | Interactiva | Completado |

### C. Sistema Base POS y Backend

| Modulo | Componente | Descripcion | Estado |
| :--- | :--- | :--- | :--- |
| **Punto de Venta (POS)** | `Pos.svelte`, `Inicio.svelte` | Apertura/cierre de turnos de caja, calculo de impuestos, cobro multiforma. | Completado |
| **Modo Offline y Outbox** | `outbox.ts`, `native.ts` | Almacenamiento local de ventas sin conexion y sincronizacion posterior. | Completado |
| **Seguridad y Cifrado** | `omniserv-api` | Cifrado de datos sensibles (PII), PIN con hash Argon2 y tokens JWT. | Completado |

---

## 3. Tareas y Modulos Pendientes por Implementar

### A. Prioridad Alta (Nucleo de Negocio y Pagos)

| ID | Modulo / Area | Tarea Tecnica | Descripcion Detallada | Estado |
| :--- | :--- | :--- | :--- | :--- |
| **PA-01** | Pagos | Integracion Backend Mercado Pago | Crear endpoint `POST /billing/checkout` en Go para generar la preferencia de pago (`init_point`, `preference_id`). | Pendiente |
| **PA-02** | Pagos | Webhook IPN de Mercado Pago | Crear endpoint `POST /billing/webhook` para procesar notificaciones `payment.created` y confirmar pagos reales. | Pendiente |
| **PA-03** | Frontend | Sustitucion de Checkout Simulado | Reemplazar el formulario de prueba en `ArmaTuPlan` / `Contratar` por la redireccion o el SDK Brick de Mercado Pago. | Pendiente |
| **PA-04** | Aprovisionamiento | Alta automatica de Tenants | Al confirmarse el pago, crear la cuenta del negocio en base de datos y asignar los modulos adquiridos (`modules`). | Pendiente |
| **PA-05** | Notificaciones | Correo de bienvenida y credenciales | Envio automatico de correo con accesos al POS y URLs de portales contratados tras confirmacion de compra. | Pendiente |

### B. Prioridad Media (Integracion y Pruebas de Plantillas)

| ID | Modulo / Area | Tarea Tecnica | Descripcion Detallada | Estado |
| :--- | :--- | :--- | :--- | :--- |
| **PM-01** | Plantillas | Conexion a datos de API real | Conectar `TiendaCliente`, `AgendarCliente`, `MenuRestaurante`, etc., con los endpoints de productos y citas del POS. | Pendiente |
| **PM-02** | Validacion | Bloqueo por modulo no contratado | Verificar que si un negocio no tiene contratado un modulo (ej. Agenda), el portal muestre pantalla informativa. | Pendiente |
| **PM-03** | Pruebas | Pruebas de responsividad movil | Probar exhaustivamente las 8 plantillas en resoluciones de smartphones y tablets. | Pendiente |
| **PM-04** | Mensajeria | Avisos WhatsApp / SMS | Notificacion automatica al comprador cuando un pedido este listo para recoger (*Pick-Up*) o recordatorio de cita. | Pendiente |
| **PM-05** | Impresion | Formato fisico de tickets | Validar el envio de comandos ESC/POS a impresoras termicas de 58mm y 80mm desde la aplicacion web/nativa. | Pendiente |

### C. Prioridad Baja e Infraestructura

| ID | Modulo / Area | Tarea Tecnica | Descripcion Detallada | Estado |
| :--- | :--- | :--- | :--- | :--- |
| **PB-01** | Infraestructura | Proxy Inverso Nginx y SSL | Configurar `docker-compose.prod.yml` con Nginx y certificados TLS Let's Encrypt para dominios de produccion. | Pendiente |
| **PB-02** | Seguridad | Variables de entorno productivas | Configurar llaves secretas de produccion en `.env` (`MP_ACCESS_TOKEN`, `JWT_SECRET`, credenciales SMTP). | Pendiente |
| **PB-03** | Base de Datos | Politica de respaldos | Automatizar backups periodicos de la base de datos a almacenamiento seguro en la nube. | Pendiente |
| **PB-04** | App Movil | Validacion de compilacion release | Generar y validar paquetes de produccion (APK / AAB para Android, IPA para iOS). | Pendiente |

---

## 4. Matriz de Pruebas de Plantillas vs Modulos Contratados

| Plantilla | Modulo Requerido | Endpoint API Principal | Estado de Conexion |
| :--- | :--- | :--- | :--- |
| **Tienda Online E-commerce** | Escaparate (`escaparate`) | `GET /sync/catalog`, `POST /pos/sales` | Simulada / Pendiente endpoint publico |
| **Portal de Citas y Reservas** | Agenda (`agenda`) | `GET /appointments`, `POST /appointments` | Simulada / Pendiente endpoint publico |
| **Menu Digital QR** | Mostrador / Caja (`caja`) | `GET /sync/catalog`, `POST /orders/kitchen` | Simulada / Pendiente socket comanda |
| **Catálogo Mayorista B2B** | Listas de Precios (`listas`) | `GET /sync/catalog`, `POST /quotes` | Simulada / Pendiente generador PDF |
| **Vitrina y Stock en Vivo** | Sucursales / Stock (`sucursales`) | `GET /inventory` | Simulada / Pendiente endpoint publico |
| **Encargo y Pick-Up** | Pedidos (`recoger`) | `POST /orders/pickup` | Simulada / Pendiente endpoint publico |
| **Portal Cliente y Facturacion** | Cuenta / CRM (`cuenta`) | `GET /customers/history`, `POST /invoices` | Simulada / Pendiente timbrado CFDI |
| **Recepcion Vehicular Taller** | Taller / Clientes (`clientes`) | `POST /work-orders` | Simulada / Pendiente tabla en backend |
