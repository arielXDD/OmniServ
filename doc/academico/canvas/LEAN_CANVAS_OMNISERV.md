# 📊 Lean Canvas — OmniServ

Lienzo estratégico de modelo de negocio adaptado a la plantilla **Lean Canvas** (Ash Maurya), complementario al Business Model Canvas de 9 bloques de Osterwalder & Pigneur ([`BUSINESS_MODEL_CANVAS_OMNISERV.md`](BUSINESS_MODEL_CANVAS_OMNISERV.md), [`CANVA.jpg`](CANVA.jpg) y [`BUSINNESS MODEL CANVA.pptx`](BUSINNESS%20MODEL%20CANVA.pptx)).

---

```
┌─────────────────────────┬─────────────────────────┬─────────────────────────┬─────────────────────────┬─────────────────────────┐
│       1. PROBLEM        │       4. SOLUTION       │    3. UNIQUE VALUE      │   9. UNFAIR ADVANTAGE   │  2. CUSTOMER SEGMENTS   │
│                         │                         │       PROPOSITION       │                         │                         │
│ • Software fragmentado  │ • Monolito modular      │ "El sistema todo-en-    │ • Sync offline nativo   │ • Talleres mecánicos y  │
│   (Excel + POS + papel) │   (POS + Citas + CRM +  │  uno que nunca se       │   con recálculo seguro  │   detallado automotriz. │
│ • Caja bloqueada si se  │   Stock + Compras).     │  detiene: gestiona tu   │   en servidor.          │ • Salones de belleza,   │
│   cae el internet.      │ • Modo Offline nativo   │  negocio y cobra con    │ • Arquitectura ultra    │   barberías y spas.     │
│ • Altos costos de apps  │   con cola outbox y     │  o sin internet."       │   ligera (bajo consumo  │ • Clínicas menores y    │
│   y hardware pesado.    │   sincronización auto.  │                         │   de hardware/servidor).│   veterinarias.         │
│                         │ • Multi-dispositivo     │                         │                         │                         │
│ ─────────────────────── │   (Web, Desktop, Móvil).│ ─────────────────────── │ ─────────────────────── │ ─────────────────────── │
│  EXISTING ALTERNATIVES  │ ─────────────────────── │   HIGH-LEVEL CONCEPT    │       5. CHANNELS       │     EARLY ADOPTERS      │
│                         │     8. KEY METRICS      │                         │                         │                         │
│ • Hojas de cálculo      │                         │ "El Square + Calendly   │ • Venta directa en      │ • Dueños de estéticas y │
│   (Excel / Sheets).     │ • Activación piloto (%).│  para negocios de       │   locales comerciales.  │   talleres (1-3 cajas)  │
│ • Libretas de papel.    │ • Retención cohorte D7. │  servicios en LatAm."   │ • Cotizador + Checkout. │   frustrados por caídas │
│ • POS caros o rígidos   │ • Conversión embudo (%).│                         │ • Enlace público citas. │   de internet y apps    │
│   que exigen 100% red.  │ • CPA y LTV real.       │                         │ • Referidos locales.    │   complicadas.          │
├─────────────────────────┴─────────────────────────┴─────────────────────────┴─────────────────────────┴─────────────────────────┤
│                    7. COST STRUCTURE                      │                      6. REVENUE STREAMS                             │
│                                                           │                                                                     │
│ • Servidores e infraestructura nube (VPS, DB, backups).   │ • Suscripciones SaaS MXN ($249–$1,499/mes o 'A la Carta' desde $99).│
│ • Comisiones Mercado Pago + CAC (campo / onboarding).     │ • Adicionales por usuario ($99) y sucursal ($199); dto. anual 15%.  │
│ • Mantenimiento, desarrollo continuo y soporte técnico.   │ • Futuro (por validar): pagos integrados y kits ESC/POS.            │
└───────────────────────────────────────────────────────────┴─────────────────────────────────────────────────────────────────────┘
```

---

## 📋 Detalle de los 9 Bloques

### 1. Problema (Problem)

- **Desconexión operativa:** Negocios usan libretas para citas, Excel para stock y terminales bancarias separadas.
- **Vulnerabilidad a caídas de red:** Si falla el internet en el mostrador, se detienen las ventas y no se pueden emitir tickets.
- **Soluciones caras e inflexibles:** Sistemas tradicionales pesados, costosos de instalar y difíciles de capacitar.
- _Alternativas actuales:_ Excel, libretas de papel, POS genéricos sin citas ni offline.

### 2. Segmentos de Clientes (Customer Segments)

- **Mercado objetivo:** PyMEs de servicios con atención en mostrador y citas previas (talleres automotrices, barberías, estéticas, spas, consultorios médicos menores, clínicas veterinarias).
- **Early Adopters:** Negocios de 1 a 3 estaciones de trabajo que ya sufren interrupciones de internet y buscan modernizar citas y cobro sin gastar en hardware costoso.

### 3. Propuesta de Valor Única (Unique Value Proposition)

- **Mensaje central:** _"Control total de tu negocio de servicios en una sola plataforma: agenda citas, controla stock y cobra en mostrador con o sin internet."_
- **Concepto de alto nivel:** _El Square + Calendly diseñado específicamente para el sector de servicios en Latinoamérica._

### 4. Solución (Solution)

- **Monolito modular:** Activa solo los módulos necesarios (POS, Citas, CRM, Inventario, Compras).
- **Sync Offline Garantizado:** Motor de outbox local que guarda ventas y tickets sin red y sincroniza en lote al reconectar.
- **Acceso Multi-superficie:** Web moderna, ejecutable de escritorio ligero y App móvil en tiempo real.

### 5. Canales (Channels)

- Venta directa en campo y demostraciones guiadas a dueños de negocios locales.
- Marketing digital de atracción en redes sociales (TikTok / Instagram Ads enfocados en negocios).
- Alianzas estratégicas con distribuidores de hardware POS (impresoras térmicas ESC/POS).
- Recomendación boca a boca y descuentos por referidos.

### 6. Flujos de Ingresos (Revenue Streams)

- **Suscripción SaaS en MXN (+ IVA):** Planes por escala desde **\$249/mes** (*Emprendedor*) hasta **\$1,499/mes** (*Empresa*), o modalidad **A la Carta** desde \$0 base + módulos (\$99–\$349/mes), implementados en [`quote.go`](../../../omniserv-api/internal/modules/billing/quote.go) con Mercado Pago Checkout Pro.
- **Crecimiento por uso:** Usuario extra (\$99/mes) y sucursal extra (\$199/mes); descuentos de 10% en paquetes verticales y 15% por pago anual.
- **Líneas futuras (no activas en PMV):** Micro-comisión en cobros integrados y venta de kits ESC/POS homologados.

### 7. Estructura de Costos (Cost Structure)

- Infraestructura en la nube (VPS ligero con Go, PostgreSQL + RLS, Redis, backups cifrados y SMTP).
- Comisiones transaccionales de Mercado Pago y costo de adquisición/onboarding (CAC).
- Soporte técnico y desarrollo continuo multiplataforma.

### 8. Métricas Clave (Key Metrics — Contabilidad de la Innovación)

- **Conversión del embudo:** Prospectos contactados → cotizador completado → piloto activado.
- **Retención por cohorte (Día 7 / Día 14):** Porcentaje de negocios piloto que siguen registrando citas o ventas tras la primera semana.
- **Activación *Offline*:** Porcentaje de negocios que completan al menos un ciclo de venta/cita sin red y sincronización sin error.
- **Relación LTV / CPA:** Ingreso neto esperado por cliente frente al costo real de prospección y onboarding. *(Metas posteriores al PMV: MRR, Churn y Uptime > 99.9%).*

### 9. Ventaja Injusta / Diferencial (Unfair Advantage)

- **Arquitectura Offline-First real con RLS multitenant:** Recálculo seguro en backend sin confiar en el cliente, logrando máxima seguridad con costo de servidor extremadamente bajo por tenant.
- **Ultra Ligero:** No requiere computadoras costosas; corre fluido en cualquier equipo existente.
