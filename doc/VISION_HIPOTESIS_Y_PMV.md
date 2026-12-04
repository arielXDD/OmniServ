# Visión, Hipótesis de Salto de Fe y Justificación del PMV — OmniServ

> **Instrumento de alineación metodológica:** [`guia_evaluacion_lean_startup.pdf`](academico/guia_evaluacion_lean_startup.pdf) (Secciones I, II y III)  
> **Fecha:** 10 de noviembre de 2026  
> **Equipo:** Ariel Guevara · José Manuel Villa · Julián David Sierra  

---

## I. Visión y Definición del Problema

### 1. Visión y Propósito del Proyecto
Permitir que las micro y pequeñas empresas de servicios en México (**1 a 3 estaciones de trabajo**) digitalicen su agenda de citas, control de caja, inventario y relación con clientes en una sola plataforma ligera que **nunca detiene el cobro cuando falla el internet**, evitando la fragmentación actual entre libretas de papel, WhatsApp, hojas de cálculo y terminales desconectadas.

### 2. Delimitación del Problema con Datos Macro Verificables (INEGI)
Para evitar suposiciones basadas únicamente en intuición, el problema se acota al universo de **microempresas de servicios (0 a 10 personas ocupadas)** en México, respaldado por cifras oficiales del **INEGI** (*Censos Económicos* y *Encuesta Nacional sobre Productividad y Competitividad de las Micro, Pequeñas y Medianas Empresas — ENAPROCE*):

| Indicador Oficial (INEGI) | Dato Verificado | Implicación Directa para OmniServ |
| :--- | :---: | :--- |
| Participación de las microempresas en las unidades económicas del país | **95.4% – 95.5%** | Es la base mayoritaria del mercado; concentra ~**41.4% – 41.5%** del personal ocupado. |
| Participación del sector **Servicios** en establecimientos totales / empleo nacional | **42.1%** establ. / **43.9%** empleo | Es el sector con mayor peso laboral del país, altamente dependiente de atención presencial y citas. |
| Microempresas que utilizan **equipo de cómputo** | **22.3%** *(vs. 86.2% en pequeñas)* | La mayoría carece de PC dedicada en mostrador; una solución web/móvil ligera en equipo existente elimina barreras de entrada. |
| Microempresas que cuentan con **uso de internet** para operar | **23.5%** *(vs. 82.1% en pequeñas)* | **Más de tres cuartas partes** operan sin conectividad fija continua; un POS 100% dependiente de la nube fracasa en este segmento. |
| Capacitación tecnológica/gerencial en MiPymes (ENAPROCE) | **< 15%** | El flujo en mostrador debe ser inmediato y de baja fricción, acompañado de *onboarding* asistido en etapa piloto. |

### 3. Validación de Campo Local (8 a 12 Entrevistas Estructuradas)
> **Transparencia metodológica:** Para evitar *"teatro del éxito"* y encuestas de intención hipotética (Sección 4 de [`guia_evaluacion_lean_startup.pdf`](academico/guia_evaluacion_lean_startup.pdf)), no se inventan cifras locales. La siguiente matriz está lista para registrar **8 a 12 entrevistas reales** a dueños/encargados de estéticas, barberías y talleres locales basadas exclusivamente en **hechos pasados observables** (no en preguntas hipotéticas del tipo *"¿compraría usted este software?"*).

#### Guion Estructurado (5 Preguntas de Hechos Pasados)
1. **Herramienta actual:** *¿Cómo registran hoy sus citas/órdenes de servicio, el cobro diario y el inventario (libreta, WhatsApp, Excel, otro sistema)?*
2. **Frecuencia de fallas de red/energía:** *En los últimos 30 días, ¿cuántas veces les falló el internet o el sistema en horario de atención y cómo resolvieron los cobros en ese momento?*
3. **Costo en tiempo operativo:** *¿Cuántos minutos al día (o horas a la semana) invierten en cuadrar caja, revisar existencias o confirmar citas manualmente?*
4. **Intentos previos y fricción:** *¿Han probado algún sistema POS o app de agenda anteriormente? ¿Qué los hizo dejar de usarlo o no contratarlo?*
5. **Gasto actual:** *¿Cuánto pagan actualmente al mes por herramientas de cobro, agenda o punto de venta?*

#### Matriz de Captura de Campo (`0 / 10 completadas — [PENDIENTE DE CAPTURA REAL]`)

| # | Giro (Estética / Barbería / Taller) | Estaciones / Cajas | Herramienta actual (Libreta / Excel / POS) | Fallas de red últimos 30 días | Minutos/día en cuadre y agenda | ¿Ha abandonado otro software? (Motivo real) | Gasto actual/mes (MXN) |
| :-: | :--- | :-: | :--- | :-: | :-: | :--- | :-: |
| 1 | *[Por capturar]* | — | — | — | — | — | — |
| 2 | *[Por capturar]* | — | — | — | — | — | — |
| 3 | *[Por capturar]* | — | — | — | — | — | — |
| 4 | *[Por capturar]* | — | — | — | — | — | — |
| 5 | *[Por capturar]* | — | — | — | — | — | — |
| 6 | *[Por capturar]* | — | — | — | — | — | — |
| 7 | *[Por capturar]* | — | — | — | — | — | — |
| 8 | *[Por capturar]* | — | — | — | — | — | — |
| 9 | *[Opcional]* | — | — | — | — | — | — |
| 10 | *[Opcional]* | — | — | — | — | — | — |

**Resumen Cuantitativo Local (completar tras entrevista #8–#12):**
* `% de negocios operando con libreta / Excel / WhatsApp:` **___%** *(Meta esperada ≥ 60%)*
* `% con ≥ 1 interrupción de internet o cobro en últimos 30 días:` **___%**
* `Promedio de minutos/día perdidos en cuadre o confirmación manual:` **___ min/día**
* `Mediana de disposición real de gasto (basada en gasto actual):` **\$___ MXN/mes**

---

## II. Hipótesis de Salto de Fe (Valor y Crecimiento)

Siguiendo a Eric Ries, el proyecto parte de **dos supuestos críticos no probados** (*leap-of-faith assumptions*) que deben someterse a experimentación empírica antes de escalar:

### Hipótesis 1 — Salto de Fe de Valor (*Value Hypothesis*)
> *"Si entregamos a dueños/operadores de **estéticas, barberías o talleres locales (1–3 cajas)** una herramienta unificada para **agendar citas y cobrar en mostrador que sigue funcionando sin conexión a internet**, entonces sustituirán el registro manual en libreta/Excel y operarán de forma continua sin perder ventas durante cortes de red."*

* **Métrica accionable observable:** Porcentaje de días operativos con registro real de citas/cobros durante un piloto de 7–14 días (`M6.2`) + ejecución exitosa de al menos 1 ciclo completo de operación *offline* → resincronización *Outbox* sin pérdida de datos.
* **Criterio de validación:** En un piloto con **2 negocios reales**, al menos **1 negocio completa ≥ 60% de sus días hábiles** usando el flujo durante la Semana 1 y **mantiene uso activo en la Semana 2** sin soporte presencial continuo.

### Hipótesis 2 — Salto de Fe de Crecimiento (*Growth Hypothesis*)
> *"Los micronegocios de servicios adoptarán OmniServ mediante un **motor mixto de adquisición directa de bajo costo + exposición orgánica por enlace público**: la demostración presencial con el cotizador transparente (`Arma tu Plan`) convierte prospectos calificados a planes de \$249–\$499 MXN/mes, y el enlace público de citas compartido por cada negocio genera reconocimiento hacia otros negocios cercanos."*

* **Métrica accionable observable:** Tasa de conversión del embudo (*negocios abordados → completan cotizador / solicitan activación real*), costo de adquisición estimado (**CPA** en horas/viáticos) y **payback period** respecto al plan cotizado.
* **Criterio de validación:** De **15 a 20 negocios prospectados** en campo o experimento A/B con el cotizador, al menos **≥ 20% completa los 3 pasos y registra solicitud real de activación/prueba**, manteniendo un **CPA recuperable en ≤ 3 meses** de suscripción.

*(La articulación completa de estos supuestos en el modelo de negocio de 9 bloques se encuentra en [`canvas/BUSINESS_MODEL_CANVAS_OMNISERV.md`](../canvas/BUSINESS_MODEL_CANVAS_OMNISERV.md), [`canvas/CANVA.jpg`](../canvas/CANVA.jpg) y [`canvas/BUSINNESS MODEL CANVA.pptx`](../canvas/BUSINNESS%20MODEL%20CANVA.pptx)).*

---

## III. Justificación del PMV Acotado (Nicho Piloto vs. Arquitectura Secundaria)

### 1. Reconocimiento de Alcance y Prevención de Sobre-Ingeniería
Durante el desarrollo técnico del proyecto integrador se construyó un ecosistema robusto (API en Go con PostgreSQL RLS, JWT RSA-256, MFA TOTP, Web en Svelte 5, Desktop Tauri, App Flutter con SQLCipher/Outbox, integración Mercado Pago y 8–9 plantillas visuales). Desde la óptica **Lean Startup**, intentar validar todo ese ecosistema simultáneamente con todos los giros comerciales constituiría **sobre-ingeniería antes de validar demanda** (Sección 4 de [`guia_evaluacion_lean_startup.pdf`](academico/guia_evaluacion_lean_startup.pdf)).

Para corregir este desvío metodológico, se delimita estrictamente qué compone el **PMV de Validación (Experimento 1)** y qué corresponde a **catálogo visual** o **arquitectura de ingeniería secundaria**.

### 2. Definición del PMV Acotado: Un Solo Nicho Piloto
* **Nicho Piloto Seleccionado:** **Estéticas y Barberías locales (1–3 estaciones)** *(con respaldo secundario inmediato en talleres de servicio con citas)*, alineado con la fase `M5` (*Receptor de reservas — peluquería*) y `M5-02` del plan técnico en [`PROCESO_DE_RECONSTRUCCION.md`](../PROCESO_DE_RECONSTRUCCION.md#L135-L145) y [`CALENDARIO_ACTUALIZADO_ACTIVIDADES_OMNISERV.md`](academico/CALENDARIO_ACTUALIZADO_ACTIVIDADES_OMNISERV.md#L196-L203).
* **Por qué este nicho maximiza el aprendizaje con mínimo esfuerzo:**
  1. Concentra en un solo flujo los dos dolores centrales: **agenda de citas** + **cobro rápido en mostrador** (donde suelen tener Wi-Fi inestable o atender en silla sin PC).
  2. Permite operar con un catálogo simple de **10 a 25 servicios/productos**, reduciendo el tiempo de *onboarding* a menos de 30 minutos.
  3. Habilita medir comportamiento real inmediato (citas agendadas, cobros registrados, retención a 7 días) sin esperar integraciones fiscales CFDI ni hardware de básculas o impresoras industriales.

### 3. Delimitación Explícita: Núcleo PMV vs. Catálogo y Arquitectura Secundaria

| Capa / Componente en el Repositorio | Clasificación Metodológica | Rol respecto al PMV y a las Hipótesis H1 / H2 |
| :--- | :---: | :--- |
| **Agenda de citas + Cobro rápido POS + Cola *Outbox* offline + Activación por código (`OMNI-XXXX`)** | **NÚCLEO PMV PILOTO** | **Esencial.** Prueba directamente la **Hipótesis de Valor (H1)**: continuidad operativa de citas y ventas sin internet en el nicho piloto. |
| **Enlace público de reservas (`AgendarCliente.svelte`) + Cotizador (`Contratar.svelte` / `ArmaTuPlan.svelte`)** | **PMV DE DEMANDA (*Smoke Test*)** | **Esencial.** Prueba la **Hipótesis de Crecimiento (H2)**: conversión real de clientes a reservas y de dueños al flujo de contratación/activación. |
| **Las otras 7–8 plantillas demostrativas de [`omniserv-servicios`](../omniserv-servicios/)** *(Menú QR, Catálogo B2B, Vitrina Stock, Pick-Up, Portal CFDI, Recepción Taller, Tienda)* | **CATÁLOGO / PROTOTIPO DE HUMO VISUAL** | **Secundario (No es PMV operativo).** Permanece intencionalmente con datos simulados (`PM-01`) para sondear en el cotizador qué otros giros generan demanda antes de invertir esfuerzo de desarrollo backend en ellos. |
| **App Desktop Tauri, RSA-256, MFA TOTP obligatorio, SQLCipher local, Webhook Mercado Pago en prod, Driver Bluetooth ESC/POS** | **ARQUITECTURA DE ESCALA Y SEGURIDAD ACADÉMICA** | **Secundario para la validación inicial.** Responde a estándares de calidad e ingeniería de 10° cuatrimestre (protección PII/multitenant); **no es requisito bloqueante** para ejecutar entrevistas locales, pruebas A/B del cotizador o el piloto controlado `M6.2`. |

### 4. Regla de Decisión tras el PMV (Ciclo Crear–Medir–Aprender)
* **Si el nicho de Estéticas/Barberías valida H1 y H2** (retención en Semana 2 y conversión ≥ 20%): se **persevera** conectando exclusivamente `AgendarCliente.svelte` a producción (`M5-02`) y cerrando cobro recurrente para ese segmento.
* **Si el nicho no muestra retención o el dolor offline pesa más en otro giro** (ej. refaccionarias/talleres): se documenta formalmente el **pivote de segmento de clientes** o **pivote de acercamiento (*Zoom-in*)** antes de invertir en las plantillas restantes.

