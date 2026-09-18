# 📊 Lean Canvas — OmniServ

Lienzo estratégico de modelo de negocio adaptado a la plantilla **Lean Canvas** (Ash Maurya).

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
│  EXISTING ALTERNATIVES  │ ─────────────────────── │   HIGH-LEVEL CONCEPT    │       8. CHANNELS       │     EARLY ADOPTERS      │
│                         │     8. KEY METRICS      │                         │                         │                         │
│ • Hojas de cálculo      │                         │ "El Square + Calendly   │ • Venta directa en      │ • Dueños de estéticas y │
│   (Excel / Sheets).     │ • MRR (Ingreso recur.)  │  para negocios de       │   locales comerciales.  │   talleres (1-3 cajas)  │
│ • Libretas de papel.    │ • Churn rate (< 3%).    │  servicios en LatAm."   │ • Redes sociales y ads. │   frustrados por caídas │
│ • POS caros o rígidos   │ • GMV procesado en caja.│                         │ • Alianzas con hardware.│   de internet y apps    │
│   que exigen 100% red.  │ • Uptime (> 99.9%).     │                         │ • Referidos.            │   complicadas.          │
├─────────────────────────┴─────────────────────────┴─────────────────────────┴─────────────────────────┴─────────────────────────┤
│                    7. COST STRUCTURE                      │                      6. REVENUE STREAMS                             │
│                                                           │                                                                     │
│ • Servidores e infraestructura nube (VPS, DB, backups).   │ • Suscripciones mensuales / anuales SaaS (Planes Starter y Pro).    │
│ • Costo de adquisición de clientes (CAC / Marketing).     │ • Comisión porcentual por pagos con tarjeta integrados.             │
│ • Mantenimiento, desarrollo continuo y soporte técnico.   │ • Venta o configuración de kits de hardware (impresoras / cajones). │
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

- **Suscripción SaaS recurrente:** Planes mensuales y anuales escalables por sucursales y usuarios.
- **Procesamiento de pagos:** Micro-comisión por transacción en cobros digitales integrados.
- **Kits de inicio:** Venta de periféricos homologados (impresoras térmicas y lectores).

### 7. Estructura de Costos (Cost Structure)

- Infraestructura en la nube (servidores Go, PostgreSQL, CDN, backups cifrados).
- Inversión en marketing digital y comisiones de ventas (CAC).
- Soporte técnico y desarrollo de producto.

### 8. Métricas Clave (Key Metrics)

- **MRR / ARR:** Ingresos mensuales y anuales recurrentes.
- **Churn Rate:** Tasa de cancelación mensual (objetivo < 3%).
- **GMV:** Volumen total de ventas transaccionadas en el POS.
- **Disponibilidad (Uptime):** Estabilidad del API > 99.9%.

### 9. Ventaja Injusta / Diferencial (Unfair Advantage)

- **Arquitectura Offline-First real con RLS multitenant:** Recálculo seguro en backend sin confiar en el cliente, logrando máxima seguridad con costo de servidor extremadamente bajo por tenant.
- **Ultra Ligero:** No requiere computadoras costosas; corre fluido en cualquier equipo existente.
