# Business Model Canvas — OmniServ

> **Metodología:** Business Model Canvas de 9 Bloques (Alexander Osterwalder & Yves Pigneur)  
> **Versión:** 2.0 (Sustituye las diapositivas teóricas anteriores por el modelo real de OmniServ)  
> **Fecha de actualización:** 10 de noviembre de 2026  
> **Representación visual:** [`canvas/CANVA.jpg`](CANVA.jpg) · **Presentación:** [`canvas/BUSINNESS MODEL CANVA.pptx`](BUSINNESS%20MODEL%20CANVA.pptx)

---

## Matriz de los 9 Bloques de Osterwalder & Pigneur

### 1. Segmentos de Clientes (*Customer Segments*)
* **Nicho Piloto Prioritario (*Early Adopters*):** Estéticas, barberías y talleres de servicio automotriz/mantenimiento en México con **1 a 3 estaciones/cajas**, que combinan atención por citas con cobro en mostrador e inventario básico de insumos.
* **Perfil operativo y dolor macro (INEGI):** Microempresas (0 a 10 personas ocupadas). Según los Censos Económicos del INEGI, aunque las microempresas representan ~95.4% de las unidades económicas, apenas **22.3%** utiliza equipo de cómputo y **23.5%** cuenta con uso de internet para operar, por lo que dependen de libretas, WhatsApp, Excel o terminales desconectadas.
* **Segmento de Expansión Secundaria:** Clínicas menores, consultorios veterinarios y comercios minoristas ligeros (boutiques, ferreterías, refaccionarias) habilitables mediante los módulos del cotizador.

### 2. Propuesta de Valor (*Value Propositions*)
* **Continuidad Operativa *Offline-First*:** Permite cobrar en mostrador, emitir comprobantes y registrar citas aun sin conexión a internet mediante una cola local persistente (`Outbox`) con sincronización idempotente al reconectar.
* **Todo-en-Uno Modular y Ligero:** Reúne POS, agenda de citas, CRM básico e inventario activables por código (`OMNI-XXXX-XXXX`), evitando que una microempresa pague ERP complejos o adquiera hardware propietario costoso.
* **Seguridad y Control en Servidor:** Cálculo de totales, descuentos e impuestos verificado en backend, aislamiento estricto entre negocios con PostgreSQL Row Level Security (RLS), cifrado local en móvil (SQLCipher) y arqueo de turnos inmutable.
* **Presencia Digital sin Comisiones por Reserva:** Enlace público por negocio para que clientes finales agenden citas directamente hacia la agenda operativa (`M5-02`).

### 3. Canales (*Channels*)
* **Adquisición Directa en Campo (Etapa Piloto):** Visitas presenciales y demostraciones guiadas en estéticas y talleres locales con tablet/smartphone y enlace interactivo.
* **Canal Digital Propio:** Portal comercial con plantillas demostrativas ([`omniserv-servicios`](../../../omniserv-servicios/)), cotizador por pasos *"Arma tu Plan"* y contratación en línea en [`Contratar.svelte`](../../../omniserv-web/src/views/Contratar.svelte).
* **Entrega y Activación:** Aprovisionamiento automático de cuenta y credenciales tras el pago (migración `020`), más activación inmediata de la app móvil Flutter con código único.
* **Tracción Orgánica (Hipótesis por validar en campo):** Exposición de marca en el pie del enlace público de citas compartido por los negocios piloto con sus propios clientes.

### 4. Relaciones con Clientes (*Customer Relationships*)
* **Onboarding *Concierge* (Etapa Piloto):** Acompañamiento presencial/remoto para carga inicial del catálogo, configuración de turnos y soporte directo por WhatsApp durante los primeros 14 días de operación.
* **Autoservicio Escalable:** Cotización transparente en 3 pasos, alta desatendida vía Mercado Pago y gestión autónoma de sucursales, empleados y dispositivos desde el panel web.
* **Retención Basada en Confianza Operativa:** Cortes de caja claros, trazabilidad de anulaciones e historial unificado por cliente sin pérdida de registros ante caídas de red.

### 5. Flujos de Ingresos (*Revenue Streams*)
Estructura tarifaria real implementada en el servidor ([`omniserv-api/internal/modules/billing/quote.go`](../../../omniserv-api/internal/modules/billing/quote.go), montos en **MXN + 16% IVA**):

| Concepto / Nivel | Tarifa Mensual Base | Incluye / Regla |
| :--- | :---: | :--- |
| **A la Carta** | \$0 MXN | 1 usuario, 1 sucursal + módulos individuales seleccionados |
| **Emprendedor** | \$249 MXN | 1 usuario, 1 sucursal |
| **Estándar** | \$499 MXN | 2 usuarios, 1 sucursal |
| **Pro** | \$899 MXN | 5 usuarios, 2 sucursales |
| **Empresa** | \$1,499 MXN | 10 usuarios, 5 sucursales |
| **Módulos individuales** | \$99 – \$349 MXN/u | Ej.: Caja (\$349), Inventario (\$299), Agenda (\$149), Clientes (\$149), Reportes (\$99), Escaparate (\$349) |
| **Extras y descuentos** | +\$99 usr / +\$199 suc | **10% dto.** por paquete vertical · **15% dto.** por pago anual |

* **Mecanismo de cobro implementado:** Pago único mensual o anual por adelantado mediante **Mercado Pago Checkout Pro** (la renovación recurrente automática por suscripción y el cobro en producción requieren completar credenciales productivas y migración `020`, detalladas en [`PENDIENTES_GENERALES.md`](../../../PENDIENTES_GENERALES.md), sección 7).

### 6. Recursos Clave (*Key Resources*)
* **Plataforma Tecnológica Multiplataforma:** Backend monolito modular en Go (Echo) + PostgreSQL con RLS + Redis; frontend Web en Svelte 5; app móvil Flutter con Drift + SQLCipher; terminal de escritorio en Tauri.
* **Activos de Propiedad Intelectual y Seguridad:** Motor de sincronización *Outbox* con identificadores UUIDv7 e idempotencia, esquema de licencias JWS firmadas y cifrado de credenciales/tokens.
* **Capital Humano:** Equipo fundador de 3 desarrolladores (Ariel Guevara, José Manuel Villa y Julián David Sierra).

### 7. Actividades Clave (*Key Activities*)
* **Ingeniería y Resiliencia Operativa:** Desarrollo, pruebas de desconexión/resincronización (`M8-02`) y mantenimiento de seguridad RLS/PII.
* **Ciclo Lean Startup (Crear-Medir-Aprender):** Ejecución de entrevistas estructuradas en campo, piloto real con 1–2 negocios (`M6.2`), experimentos A/B en el cotizador y análisis de cohortes.
* **Despliegue, Onboarding y Soporte:** Configuración de entorno HTTPS/TLS, monitoreo de webhooks IPN de pago y asistencia inicial a negocios piloto.

### 8. Socios Clave (*Key Partners*)
* **Mercado Pago:** Pasarela de pagos Checkout Pro y notificaciones IPN verificadas por firma para disparar el aprovisionamiento automático de tenants.
* **Proveedores de Infraestructura Cloud y Correo:** Proveedor VPS / contenedores Docker, autoridad TLS (Let's Encrypt / Caddy) y servidor SMTP transaccional.
* **Negocios Piloto Locales (*Early Adopters* Aliados):** 1 a 2 estéticas/barberías o talleres locales participantes en la prueba operativa real.
* **Proveedores de Hardware Periférico (Alianza futura):** Distribuidores locales de impresoras térmicas ESC/POS (58 mm y 80 mm) Bluetooth/LAN para kits de mostrador.
* **Comité Académico / Asesoría Técnica:** Retroalimentación metodológica (Lean Startup) y revisión de seguridad.

### 9. Estructura de Costos (*Cost Structure*)
* **Costos Fijos de Infraestructura:** Servidor VPS ligero (API Go + PostgreSQL + Redis), dominio público, certificados TLS, almacenamiento de respaldos cifrados y servicio SMTP.
* **Costos Variables Transaccionales:** Comisiones de procesamiento de Mercado Pago por cada suscripción mensual o anual cobrada.
* **Costos de Adquisición y Onboarding (CAC):** Horas de visita directa en campo, demostraciones locales, soporte asistido inicial y pauta digital local acotada.
* **Costos de Desarrollo y QA:** Horas de ingeniería del equipo, pruebas de campo y compilación/distribución móvil y desktop.

---

## Coherencia Lógica del Modelo

1. **Propuesta de Valor ↔ Segmento Meta:** Ataca directamente la brecha de conectividad/equipo de las microempresas de servicios (23.5% uso de internet según INEGI) permitiendo operar en smartphone o PC ligera sin depender de conexión continua.
2. **Segmento ↔ Ingresos ↔ Costos:** La arquitectura multitenant en un solo binario Go + PostgreSQL RLS mantiene el costo marginal por cliente muy bajo, haciendo viable comercializar planes desde **\$249–\$499 MXN/mes** a micronegocios sensibles al precio.
3. **Relación ↔ Canales:** Combina *onboarding concierge* en la etapa de validación (`M6.2`) con un embudo digital automatizado (`Contratar.svelte` → Mercado Pago → código de activación) para escalar sin soporte manual intensivo una vez validado el nicho.

