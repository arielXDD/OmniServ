/** Catálogo de la cotización. La pantalla solo suma estas cifras. */

export const BASE_MONTHLY_CENTS = 0; // Inicia en 0 al entrar si no se ha configurado
export const USER_EXTRA_MONTHLY_CENTS = 99_00; // Por usuario extra
export const BRANCH_EXTRA_MONTHLY_CENTS = 199_00; // Por sucursal extra
export const PACKAGE_RATE = 0.1;
export const ANNUAL_RATE = 0.15;
export const TAX_RATE = 0.16;

export type ScaleTier = {
  id: string;
  name: string;
  summary: string;
  users: number;
  branches: number;
  monthlyCents: number;
};

export const SCALE_TIERS: ScaleTier[] = [
  { id: 'alacarta', name: 'A la carta / Sin base', summary: 'Solo pagas los módulos y capacidad que agregues', users: 1, branches: 1, monthlyCents: 0 },
  { id: 'emprendedor', name: 'Emprendedor', summary: '1 usuario, 1 sucursal y panel básico', users: 1, branches: 1, monthlyCents: 249_00 },
  { id: 'estandar', name: 'Estándar', summary: '2 usuarios, 1 sucursal y soporte estándar', users: 2, branches: 1, monthlyCents: 499_00 },
  { id: 'pro', name: 'Negocio Pro', summary: '5 usuarios, 2 sucursales y sincronización avanzada', users: 5, branches: 2, monthlyCents: 899_00 },
  { id: 'empresa', name: 'Multi-Sucursal / Empresa', summary: '10 usuarios, 5 sucursales y alta disponibilidad', users: 10, branches: 5, monthlyCents: 1499_00 },
];

export type Side = 'negocio' | 'consumidor';
export type OfferingStatus = 'listo' | 'parcial' | 'nuevo';
export type Billing = 'monthly' | 'annual';

export type Offering = {
  id: string;
  name: string;
  side: Side;
  monthlyCents: number;
  summary: string;
  includes: string;
  requires: string[];
  status: OfferingStatus;
  detailedDescription?: string;
  benefits?: string[];
  whyRecommended?: string;
};

export type Vertical = {
  id: string;
  name: string;
  blurb: string;
  serviceIds: string[];
};

export type QuoteLine = {
  id: string;
  name: string;
  listCents: number;
  inPackage: boolean;
};

export type Quote = {
  billing: Billing;
  scaleTierId: string;
  scaleTierName: string;
  users: number;
  branches: number;
  baseCents: number;
  extraUsersCents: number;
  extraBranchesCents: number;
  lines: QuoteLine[];
  packageDiscountCents: number;
  monthlySubtotalCents: number;
  monthlyTaxCents: number;
  monthlyTotalCents: number;
  annualSubtotalCents: number;
  annualDiscountCents: number;
  annualAfterDiscountCents: number;
  annualTaxCents: number;
  annualTotalCents: number;
  dueCents: number;
};

const mostrador = ['caja', 'inventario', 'reportes'] as const;

export const offerings: Offering[] = [
  {
    id: 'caja',
    name: 'Caja y mostrador',
    side: 'negocio',
    monthlyCents: 349_00,
    summary: 'Turnos, cobro y tickets en el mostrador.',
    includes: 'Efectivo, tarjeta y transferencia. El servidor recalcula el total.',
    requires: [],
    status: 'listo',
    detailedDescription: 'Punto de venta (POS) ágil para aperturas de turno, cobros multiforma de pago, corte de caja X/Z y emisión instantánea de tickets con validación de precios en servidor.',
    benefits: ['Cobro rápido en mostrador', 'Control ciego de cortes de caja', 'Evita fugas de efectivo y errores de cambio'],
    whyRecommended: 'Es el corazón operativo del negocio. Garantiza registrar cada centavo que entra y mantener la contabilidad transparente desde el primer día.',
  },
  {
    id: 'inventario',
    name: 'Inventario físico',
    side: 'negocio',
    monthlyCents: 299_00,
    summary: 'Existencias y stock crítico de la mercancía.',
    includes: 'El stock baja al vender.',
    requires: [],
    status: 'listo',
    detailedDescription: 'Monitoreo en tiempo real de unidades disponibles, costo promedio ponderado, valor del inventario total y alertas tempranas de stock mínimo por producto.',
    benefits: ['Descuento automático de stock con cada venta', 'Alertas de piezas por agotarse', 'Valuación precisa del capital invertido'],
    whyRecommended: 'Elimina las ventas sin existencias y el dinero estancado en exceso de mercancía, optimizando tu flujo de efectivo.',
  },
  {
    id: 'compras',
    name: 'Compras y proveedores',
    side: 'negocio',
    monthlyCents: 199_00,
    summary: 'Proveedores y órdenes que entran al inventario.',
    includes: 'Recepción de compra y reabastecimiento.',
    requires: [],
    status: 'listo',
    detailedDescription: 'Registro de órdenes de compra, control de cuentas por pagar a proveedores y entrada automática al inventario con actualización de costos de adquisición.',
    benefits: ['Historial de precios de compra por proveedor', 'Entradas directas al almacén', 'Control de facturas por pagar'],
    whyRecommended: 'Te permite negociar mejores precios con tus distribuidores y nunca perder el rastro de la mercancía que pediste.',
  },
  {
    id: 'agenda',
    name: 'Agenda y citas',
    side: 'negocio',
    monthlyCents: 149_00,
    summary: 'Citas con personal, hora y estado.',
    includes: 'Pendiente, confirmada, completada o cancelada.',
    requires: [],
    status: 'listo',
    detailedDescription: 'Calendario inteligente para agendar servicios por barbero, médico, mecánico o especialista, evitando dobles reservas y organizando los tiempos de atención.',
    benefits: ['Vista diaria y semanal por colaborador', 'Estados de cita en vivo', 'Recordatorios y bloqueo de horarios'],
    whyRecommended: 'Maximiza la productividad del equipo y reduce hasta un 80% las cancelaciones imprevistas o citas empalmadas.',
  },
  {
    id: 'clientes',
    name: 'Clientes y CRM',
    side: 'negocio',
    monthlyCents: 149_00,
    summary: 'Fichas de quien compra en el negocio.',
    includes: 'Historial de ventas y citas.',
    requires: [],
    status: 'listo',
    detailedDescription: 'Base de datos centralizada con datos de contacto, historial de compras pasadas, frecuencia de visita y notas personalizadas de cada comprador.',
    benefits: ['Historial completo de compras por cliente', 'Segmentación de clientes VIP', 'Atención personalizada que genera fidelidad'],
    whyRecommended: 'Venderle a un cliente recurrente es 5 veces más económico que conseguir uno nuevo; este módulo te ayuda a fidelizarlos.',
  },
  {
    id: 'reportes',
    name: 'Reportes y analítica',
    side: 'negocio',
    monthlyCents: 99_00,
    summary: 'Resumen del día, del mes y de los tickets.',
    includes: 'Alertas de la operación.',
    requires: [],
    status: 'listo',
    detailedDescription: 'Métricas clave del negocio: productos más vendidos, horas pico de venta, margen de ganancia real y comparativas mensuales con gráficos claros.',
    benefits: ['Métricas de rendimiento en tiempo real', 'Identificación de productos estrella y rezagados', 'Descarga de reportes ejecutivos'],
    whyRecommended: 'Tomar decisiones basadas en datos reales en lugar de suposiciones marca la diferencia entre un negocio estancado y uno en crecimiento.',
  },
  {
    id: 'sucursales',
    name: 'Sucursales y almacenes',
    side: 'negocio',
    monthlyCents: 249_00,
    summary: 'Stock separado por sucursal o almacén.',
    includes: 'Cada lugar guarda sus existencias.',
    requires: [],
    status: 'nuevo',
    detailedDescription: 'Administración multi-ubicación que aísla inventarios, cajas y personal por tienda o bodega, manteniendo una visión global consolidada para el dueño.',
    benefits: ['Inventario independiente por local', 'Permisos de usuario por sucursal', 'Reporte consolidado de todo tu grupo'],
    whyRecommended: 'Indispensable cuando abres un segundo local o almacén para no mezclar existencias ni desfasar cortes.',
  },
  {
    id: 'conteos',
    name: 'Conteos físicos y auditoría',
    side: 'negocio',
    monthlyCents: 199_00,
    summary: 'Conteo en anaquel contra lo que dice el sistema.',
    includes: 'Diferencias y ajuste con motivo.',
    requires: [],
    status: 'nuevo',
    detailedDescription: 'Herramienta de auditoría para cotejar el stock físico en anaqueles contra los registros del sistema, registrando mermas, pérdidas o ajustes justificados.',
    benefits: ['Detección de robo hormiga o mermas', 'Ajustes de inventario auditables', 'Conteos cíclicos por pasillo o categoría'],
    whyRecommended: 'Protege tu patrimonio detectando discrepancias a tiempo antes de que se conviertan en pérdidas irreparables.',
  },
  {
    id: 'codigos',
    name: 'Códigos y etiquetas de barras',
    side: 'negocio',
    monthlyCents: 149_00,
    summary: 'Código de barras y etiqueta del artículo.',
    includes: 'El catálogo ya guarda el código. Falta usarlo en la operación.',
    requires: [],
    status: 'parcial',
    detailedDescription: 'Generación e impresión de etiquetas con códigos de barras (EAN-13, Code 128) y compatibilidad con pistolas lectoras USB / Bluetooth para venta ultra rápida.',
    benefits: ['Lectura instantánea al cobrar', 'Impresión de etiquetas adhesivas para anaquel', 'Cero errores de captura manual'],
    whyRecommended: 'Acelera el paso de clientes en caja por 3x y profesionaliza la imagen de tus productos en anaquel.',
  },
  {
    id: 'lotes',
    name: 'Lotes y caducidades',
    side: 'negocio',
    monthlyCents: 199_00,
    summary: 'Lote y fecha de caducidad por entrada.',
    includes: 'Sale primero lo que vence antes.',
    requires: [],
    status: 'nuevo',
    detailedDescription: 'Trazabilidad por lote de fabricación y fecha de expiración con método PEPS (Primeras Entradas, Primeras Salidas) y semáforo de vencimiento próximo.',
    benefits: ['Control de caducidades para alimentos o fármacos', 'Trazabilidad de lotes sanitarios', 'Reducción de pérdidas por producto vencido'],
    whyRecommended: 'Crucial para farmacias, abarrotes y cosméticos. Evita multas y pérdidas vendiendo siempre el producto más próximo a vencer.',
  },
  {
    id: 'variantes',
    name: 'Variantes (tallas y colores)',
    side: 'negocio',
    monthlyCents: 149_00,
    summary: 'Talla, color u otra presentación del mismo artículo.',
    includes: 'Cada variante tiene su propio stock.',
    requires: [],
    status: 'nuevo',
    detailedDescription: 'Matriz de atributos (talla, color, material, sabor) con SKU y existencias específicas bajo una misma ficha de producto padre.',
    benefits: ['Catálogo ordenado sin duplicar artículos', 'Stock preciso por talla y color', 'Búsqueda instantánea en mostrador'],
    whyRecommended: 'Esencial para boutiques, calzado o tiendas de ropa. Mantiene tu catálogo limpio y tu stock exacto.',
  },
  {
    id: 'listas',
    name: 'Listas de precios múltiples',
    side: 'negocio',
    monthlyCents: 149_00,
    summary: 'Precio de menudeo y de mayoreo.',
    includes: 'El precio cambia según el tipo de cliente.',
    requires: [],
    status: 'nuevo',
    detailedDescription: 'Configuración de tarifas especiales: precio público, mayoreo, distribuidor y cliente frecuente, aplicadas en automático en caja según el cliente.',
    benefits: ['Precios diferenciados por tipo de comprador', 'Descuentos por volumen automáticos', 'Mayor margen en ventas al mayoreo'],
    whyRecommended: 'Atrae y retén clientes mayoristas ofreciéndoles su propia lista de precios sin depender de autorizaciones manuales.',
  },
  {
    id: 'traspasos',
    name: 'Traspasos entre almacenes',
    side: 'negocio',
    monthlyCents: 149_00,
    summary: 'Mover mercancía de un almacén a otro.',
    includes: 'Sale de un lugar y se recibe en el otro.',
    requires: ['sucursales'],
    status: 'nuevo',
    detailedDescription: 'Flujo de transferencia con salida, tránsito y confirmación de recepción con firma o validación en la sucursal de destino.',
    benefits: ['Cero mercancía extraviada en trayecto', 'Equilibrio de stock entre sucursales', 'Registro del personal que autoriza y recibe'],
    whyRecommended: 'Asegura que la mercancía enviada entre sucursales llegue completa y sin mermas no justificadas.',
  },
  {
    id: 'reorden',
    name: 'Alertas de reorden automático',
    side: 'negocio',
    monthlyCents: 99_00,
    summary: 'Aviso cuando el stock baja del mínimo.',
    includes: 'El semáforo ya existe. La sugerencia de compra es nueva.',
    requires: [],
    status: 'parcial',
    detailedDescription: 'Cálculo inteligente del punto de reorden basado en la velocidad de venta histórica y tiempo de entrega del proveedor con sugerencias de compra automáticas.',
    benefits: ['Avisos proactivos antes del desabasto', 'Sugerencias de pedidos de compra en 1 clic', 'Optimización del capital de trabajo'],
    whyRecommended: 'Nunca más te quedarás sin tu producto más vendido por olvidar hacer el pedido a tiempo.',
  },
  {
    id: 'escaparate',
    name: 'Escaparate y catálogo web',
    side: 'consumidor',
    monthlyCents: 349_00,
    summary: 'Catálogo público con precio y existencia.',
    includes: 'Lo ve quien compra, sin entrar a la caja.',
    requires: ['inventario'],
    status: 'nuevo',
    detailedDescription: 'Portal web público y adaptado a móviles con tu marca donde tus clientes pueden explorar productos, fotos, precios reales y disponibilidad 24/7.',
    benefits: ['Presencia digital profesional para tu negocio', 'Tus clientes consultan stock sin saturar tu WhatsApp', 'Actualización automática con tu inventario'],
    whyRecommended: 'Tus clientes buscan productos en internet antes de ir al local. Este catálogo te pone frente a ellos 24/7.',
  },
  {
    id: 'recoger',
    name: 'Pedido para recoger',
    side: 'consumidor',
    monthlyCents: 199_00,
    summary: 'El consumidor encarga y pasa a la tienda.',
    includes: 'El pedido queda pendiente hasta que se cobra en caja.',
    requires: ['escaparate'],
    status: 'nuevo',
    detailedDescription: 'Sistema de carrito y pedidos anticipados (Click & Collect) donde el comprador arma su pedido en línea y pasa al mostrador solo a pagar o recoger.',
    benefits: ['Mayor flujo de venta sin filas en mostrador', 'Preparación anticipada del paquete', 'Cobro ágil al momento de la entrega'],
    whyRecommended: 'Atrae al comprador que tiene prisa y prefiere ordenar desde su casa o trabajo y solo pasar a recoger.',
  },
  {
    id: 'apartar',
    name: 'Apartado de producto en línea',
    side: 'consumidor',
    monthlyCents: 149_00,
    summary: 'Reserva un artículo durante un plazo.',
    includes: 'Descuenta lo disponible para que la caja no lo venda dos veces.',
    requires: ['escaparate'],
    status: 'nuevo',
    detailedDescription: 'Permite a los clientes apartar un artículo de alta demanda por un periodo limitado de tiempo (ej. 24 a 48 hrs) asegurando su stock temporalmente.',
    benefits: ['Retención de ventas de clientes indecisos', 'Congela el stock para evitar doble venta', 'Avisos automáticos de expiración de reserva'],
    whyRecommended: 'Convierte el interés inmediato del cliente en una venta asegurada antes de que busque en la competencia.',
  },
  {
    id: 'cuenta',
    name: 'Cuenta de cliente y perfil',
    side: 'consumidor',
    monthlyCents: 99_00,
    summary: 'Historial de quien compra y opción de repetir el pedido.',
    includes: 'Entra con su propia cuenta, aparte del personal.',
    requires: ['escaparate'],
    status: 'nuevo',
    detailedDescription: 'Portal de acceso exclusivo para el comprador donde consulta pedidos anteriores, datos de envío, direcciones y repetir compras frecuentes en 1 clic.',
    benefits: ['Autoservicio para el cliente sin llamar al local', 'Reordenamiento instantáneo de pedidos', 'Experiencia moderna tipo e-commerce líder'],
    whyRecommended: 'Empodera a tus clientes recurrentes y reduce la carga de atención al cliente de tu personal.',
  },
  {
    id: 'avisos',
    name: 'Avisos por WhatsApp / SMS',
    side: 'consumidor',
    monthlyCents: 99_00,
    summary: 'Aviso de pedido listo o de artículo de vuelta.',
    includes: 'Se entera sin tener que llamar a la tienda.',
    requires: ['escaparate'],
    status: 'nuevo',
    detailedDescription: 'Notificaciones automáticas directas al cliente cuando su pedido está preparado, cuando llega un producto que esperaba o cuando su cita está cerca.',
    benefits: ['Comunicación instantánea en el canal favorito del cliente', 'Mayor tasa de recolección a tiempo', 'Cero llamadas telefónicas innecesarias'],
    whyRecommended: 'Mantiene a los clientes informados al instante, generando una percepción de servicio premium y confiable.',
  },
  {
    id: 'favoritos',
    name: 'Lista de favoritos y deseos',
    side: 'consumidor',
    monthlyCents: 99_00,
    summary: 'Guarda artículos para comprar después.',
    includes: 'Quedan en su cuenta, con el precio y la existencia del momento.',
    requires: ['cuenta'],
    status: 'nuevo',
    detailedDescription: 'Botón de guardado rápido para que los compradores armen listas de artículos que planean adquirir en su próxima visita o día de pago.',
    benefits: ['Aumento del ticket promedio futuro', 'Métricas de interés en productos no comprados', 'Recordatorios de artículos en lista de deseos'],
    whyRecommended: 'Evita que el cliente olvide lo que le interesó al explorar tu catálogo digital.',
  },
  {
    id: 'devoluciones',
    name: 'Devoluciones y cambios',
    side: 'consumidor',
    monthlyCents: 149_00,
    summary: 'Pide un cambio o una devolución desde su cuenta.',
    includes: 'El negocio ve la solicitud y decide si el stock regresa.',
    requires: ['cuenta'],
    status: 'nuevo',
    detailedDescription: 'Canal formal para que los clientes soliciten garantías o cambios de talla con motivo y fotografías, aprobado por el negocio antes de recibir la prenda.',
    benefits: ['Gestión ordenada de reclamos', 'Historial transparente de garantías', 'Reingreso controlado al inventario'],
    whyRecommended: 'Genera total confianza en la compra y elimina discusiones incómodas en el mostrador.',
  },
  {
    id: 'donde',
    name: 'Localizador de existencias por tienda',
    side: 'consumidor',
    monthlyCents: 149_00,
    summary: 'Muestra en qué sucursal está el artículo.',
    includes: 'Consulta existencia por lugar, sin ver la caja.',
    requires: ['escaparate', 'sucursales'],
    status: 'nuevo',
    detailedDescription: 'El cliente ve exactamente en cuál de tus sucursales está disponible la talla, modelo o refacción que busca, ahorrándole vueltas innecesarias.',
    benefits: ['Direcciona tráfico a la sucursal correcta', 'Cero frustración por acudir a una tienda sin stock', 'Experiencia omnicanal completa'],
    whyRecommended: 'Ideal para negocios con múltiples tiendas. Si no hay en una sucursal, el cliente sabe a cuál otra acudir.',
  },
  {
    id: 'seguimiento',
    name: 'Seguimiento de pedidos en vivo',
    side: 'consumidor',
    monthlyCents: 99_00,
    summary: 'Ve en qué va su encargo para recoger.',
    includes: 'Recibido, preparando y listo para pasar.',
    requires: ['recoger'],
    status: 'nuevo',
    detailedDescription: 'Barra visual de estado en tiempo real (Recibido → En preparación → Listo para entrega) accesible mediante enlace web único sin registro forzoso.',
    benefits: ['Transparencia total en el proceso de surtido', 'Reduce la ansiedad y preguntas del cliente', 'Optimiza los tiempos de entrega'],
    whyRecommended: 'Da al cliente la misma experiencia de seguimiento que ofrecen las grandes plataformas de entrega y comida.',
  },
  {
    id: 'puntos',
    name: 'Monedero de puntos y lealtad',
    side: 'consumidor',
    monthlyCents: 149_00,
    summary: 'Suma puntos en cada compra y los consulta en su cuenta.',
    includes: 'El saldo vive en su cuenta, no en un papel.',
    requires: ['cuenta'],
    status: 'nuevo',
    detailedDescription: 'Acumulación de saldo o porcentaje en monedero electrónico por cada compra realizada, canjeable directamente como descuento en caja o en línea.',
    benefits: ['Incentiva visitas repetidas al negocio', 'Sustituye tarjetas de cartón fáciles de perder', 'Aumenta el ticket promedio hasta un 25%'],
    whyRecommended: 'El programa de lealtad es la herramienta comprobada número uno para retener clientes frente a la competencia de precios.',
  },
  {
    id: 'resenas',
    name: 'Reseñas y calificaciones',
    side: 'consumidor',
    monthlyCents: 99_00,
    summary: 'Opina sobre un artículo que ya vio en el escaparate.',
    includes: 'La opinión queda junto al producto.',
    requires: ['escaparate'],
    status: 'nuevo',
    detailedDescription: 'Módulo de opiniones con estrellas (1 a 5) y testimonios reales de clientes verificados que aparecen en las fichas del escaparate público.',
    benefits: ['Prueba social que acelera la decisión de compra', 'Retroalimentación real sobre la calidad de productos', 'Mayor posicionamiento orgánico'],
    whyRecommended: 'Más del 85% de los compradores leen reseñas antes de adquirir un producto por primera vez.',
  },
  {
    id: 'cotizar',
    name: 'Cotizador web de proyectos',
    side: 'consumidor',
    monthlyCents: 149_00,
    summary: 'Arma una lista y pide el total antes de ir a la tienda.',
    includes: 'La cotización llega al negocio. No descuenta stock.',
    requires: ['escaparate'],
    status: 'nuevo',
    detailedDescription: 'Permite a contratistas, empresas y clientes mayores armar una lista de materiales o productos y enviarla con 1 clic para cotización formal en PDF.',
    benefits: ['Captación de ventas B2B y proyectos grandes', 'Cotizaciones profesionales inmediatas', 'Seguimiento comercial estructurado'],
    whyRecommended: 'Facilita a clientes comerciales cotizar compras de gran volumen sin tener que dictar listas por teléfono.',
  },
  {
    id: 'factura',
    name: 'Autofacturación electrónica CFDI',
    side: 'consumidor',
    monthlyCents: 99_00,
    summary: 'Pide el comprobante de una compra desde su cuenta.',
    includes: 'El negocio recibe los datos. Este paso no timbra.',
    requires: ['cuenta'],
    status: 'nuevo',
    detailedDescription: 'Portal de autofactura donde el cliente ingresa su RFC, régimen fiscal y número de ticket para generar o solicitar su factura fiscal.',
    benefits: ['Ahorra horas al personal administrativo', 'El cliente obtiene su comprobante 24/7', 'Evita errores de captura en datos fiscales'],
    whyRecommended: 'Tus clientes que requieren factura comercial preferirán comprarte a ti por la facilidad de autofacturarse en segundos.',
  },
];

export const CUSTOM_PLAN_ID = 'personalizado';

export const verticals: Vertical[] = [
  {
    id: 'mostrador',
    name: 'Mostrador',
    blurb: 'Venta en el local, con stock y el resumen del día.',
    serviceIds: [...mostrador],
  },
  {
    id: 'ferreteria',
    name: 'Ferretería',
    blurb: 'Mostrador, compras, etiquetas y pedido para recoger.',
    serviceIds: [...mostrador, 'compras', 'codigos', 'escaparate', 'recoger'],
  },
  {
    id: 'refaccionaria',
    name: 'Refaccionaria',
    blurb: 'Mismo paquete de ferretería, para refacciones y autopartes.',
    serviceIds: [...mostrador, 'compras', 'codigos', 'escaparate', 'recoger'],
  },
  {
    id: 'abarrotes',
    name: 'Abarrotes',
    blurb: 'Mostrador, compras, lotes, conteos y reorden.',
    serviceIds: [...mostrador, 'compras', 'lotes', 'conteos', 'reorden'],
  },
  {
    id: 'farmacia',
    name: 'Farmacia',
    blurb: 'Mismo paquete de abarrotes, con caducidad y conteo.',
    serviceIds: [...mostrador, 'compras', 'lotes', 'conteos', 'reorden'],
  },
  {
    id: 'boutique',
    name: 'Boutique',
    blurb: 'Mostrador, variantes, listas de precio y escaparate.',
    serviceIds: [...mostrador, 'variantes', 'listas', 'escaparate'],
  },
  {
    id: 'taller',
    name: 'Taller con refacciones',
    blurb: 'Mostrador, agenda, clientes, compras y etiquetas.',
    serviceIds: [...mostrador, 'agenda', 'clientes', 'compras', 'codigos'],
  },
];

const byId = new Map(offerings.map((item) => [item.id, item]));

export function offeringById(id: string): Offering {
  const item = byId.get(id);
  if (!item) throw new Error(`Servicio desconocido: ${id}`);
  return item;
}

export function verticalById(id: string): Vertical | undefined {
  return verticals.find((item) => item.id === id);
}

export function requirementNames(id: string): string[] {
  return offeringById(id).requires.map((req) => offeringById(req).name);
}

function requirementsOf(id: string): string[] {
  const seen = new Set<string>();
  const walk = (current: string) => {
    for (const req of offeringById(current).requires) {
      if (seen.has(req)) continue;
      seen.add(req);
      walk(req);
    }
  };
  walk(id);
  return [...seen];
}

function dependentsOf(root: string, selected: ReadonlySet<string>): Set<string> {
  const remove = new Set<string>([root]);
  let changed = true;
  while (changed) {
    changed = false;
    for (const id of selected) {
      if (remove.has(id)) continue;
      if (offeringById(id).requires.some((req) => remove.has(req))) {
        remove.add(id);
        changed = true;
      }
    }
  }
  return remove;
}

export function toggleService(selected: readonly string[], id: string): string[] {
  offeringById(id);
  const set = new Set(selected);
  if (set.has(id)) {
    // Al desmarcar un servicio, quitamos sus dependientes directos e indirectos,
    // y tambin los requerimientos asociados que ya no sean necesitados por ningn otro servicio.
    const remove = dependentsOf(id, set);
    const reqs = requirementsOf(id);
    for (const r of reqs) {
      if (set.has(r) && !remove.has(r)) {
        // Verificar si 'r' an es requerido por algn otro mdulo que permanecer activo
        const neededByOther = [...set].some((otherId) => {
          if (remove.has(otherId) || otherId === id || otherId === r) return false;
          return requirementsOf(otherId).includes(r);
        });
        if (!neededByOther) {
          remove.add(r);
          // Al quitar r, tambin quitamos sus dependientes que pudieran haber quedado
          for (const depOfR of dependentsOf(r, set)) {
            remove.add(depOfR);
          }
        }
      }
    }
    return offerings.map((item) => item.id).filter((itemId) => set.has(itemId) && !remove.has(itemId));
  }
  for (const req of requirementsOf(id)) set.add(req);
  set.add(id);
  return offerings.map((item) => item.id).filter((itemId) => set.has(itemId));
}

export function selectionForVertical(verticalId: string): string[] {
  const vertical = verticalById(verticalId);
  if (!vertical) throw new Error(`Giro desconocido: ${verticalId}`);
  const set = new Set<string>();
  for (const id of vertical.serviceIds) {
    for (const req of requirementsOf(id)) set.add(req);
    set.add(id);
  }
  return offerings.map((item) => item.id).filter((id) => set.has(id));
}

export type Template = {
  id: string;
  name: string;
  side: Side;
  summary: string;
  requires: string[];
};

export type CustomPlan = {
  name: string;
  summary: string;
};

const consumerTemplates: Template[] = [
  { id: 'tienda-ecommerce', name: 'Tienda en línea', side: 'consumidor', summary: 'Catálogo de productos y servicios con carrito, cálculo de IVA y pago en línea.', requires: ['escaparate'] },
  { id: 'portal-citas', name: 'Reservas y citas en línea', side: 'consumidor', summary: 'Agenda pública para reservar servicios y especialistas.', requires: ['agenda'] },
  { id: 'menu-qr', name: 'Menú digital con QR', side: 'consumidor', summary: 'Carta virtual interactiva para comensales en mesa y comanda directa a cocina.', requires: ['escaparate'] },
  { id: 'catalogo-b2b', name: 'Catálogo mayorista y cotizador', side: 'consumidor', summary: 'Muestrario digital industrial con escala de precios por volumen y cotizador.', requires: ['escaparate', 'listas', 'cotizar'] },
  { id: 'vitrina', name: 'Vitrina y consulta de existencias', side: 'consumidor', summary: 'Consulta de existencias físicas por sucursal, pasillo y estante.', requires: ['escaparate', 'donde'] },
  { id: 'encargo', name: 'Apartados para recoger', side: 'consumidor', summary: 'Apartado de mercancía desde el celular con tiempo límite y retiro en caja.', requires: ['escaparate', 'recoger', 'apartar'] },
  { id: 'editor-sitio', name: 'Sitio a tu medida', side: 'consumidor', summary: 'Editor visual por bloques para armar la página del negocio.', requires: ['escaparate'] },
  { id: 'sitio-panaderia', name: 'Sitio de panadería y café', side: 'consumidor', summary: 'Página del negocio con carta, horario y encargo para recoger.', requires: ['escaparate', 'recoger'] },
  { id: 'sitio-floreria', name: 'Sitio de florería', side: 'consumidor', summary: 'Ramos por tamaño, tarjeta con mensaje y pedido para entrega o recoger.', requires: ['escaparate', 'apartar'] },
  { id: 'sitio-forja', name: 'Sitio de taller a medida', side: 'consumidor', summary: 'Trabajos con precio desde, proceso y solicitud de cotización.', requires: ['escaparate', 'cotizar'] },
  { id: 'sitio-dental', name: 'Sitio de clínica dental', side: 'consumidor', summary: 'Tratamientos con precio y duración, primera visita y cita en línea por día y hora.', requires: ['agenda'] },
  { id: 'sitio-estudio', name: 'Sitio de estudio de entrenamiento', side: 'consumidor', summary: 'Horario semanal con cupo por clase, reserva de lugar y membresías.', requires: ['agenda'] },
  { id: 'sitio-reparacion', name: 'Sitio de reparación de celulares', side: 'consumidor', summary: 'Rastreo de la reparación por folio, precios por modelo y apartado.', requires: ['escaparate', 'seguimiento', 'cotizar'] },
  { id: 'sitio-contable', name: 'Sitio de despacho contable', side: 'consumidor', summary: 'Servicios, calculadora de iguala mensual, calendario fiscal y diagnóstico.', requires: ['escaparate', 'cotizar'] },
  { id: 'sitio-hotel', name: 'Sitio de hotel boutique', side: 'consumidor', summary: 'Habitaciones con tarifa por noche y reserva con fechas e impuestos.', requires: ['escaparate', 'agenda'] },
  { id: 'tu-cuenta', name: 'Portal del cliente', side: 'consumidor', summary: 'Historial de tickets, monedero de puntos y descarga de facturas CFDI 4.0.', requires: ['cuenta', 'puntos', 'factura'] },
];

const businessTemplates: Template[] = [
  {
    id: 'inventario-movil',
    name: 'Inventario y almacén móvil',
    side: 'negocio',
    summary: 'App móvil y terminal de mano para recepciones, mermas, auditoría de anaquel y escaneo de códigos de barras.',
    requires: ['inventario'],
  },
  { id: 'pos-mostrador', name: 'Punto de venta de mostrador', side: 'negocio', summary: 'Caja de abarrotes pensada para escanear rápido: multiplicador 3*, báscula, consulta de precio, fiado con límite y cobro con billetes y cambio.', requires: ['caja', 'inventario', 'clientes', 'reportes'] },
  { id: 'pos-restaurante', name: 'Punto de venta de restaurante', side: 'negocio', summary: 'Plano con las sillas ocupadas, orden por comensal y por tiempos, cocina que sabe qué marchar y qué se acabó, y cuenta dividida.', requires: ['caja', 'reportes'] },
  { id: 'inventario-admin', name: 'Inventario y compras', side: 'negocio', summary: 'Lo que se acaba antes de que llegue el surtido, pedidos en múltiplos de caja por WhatsApp, recepción contra la orden y conteo a ciegas.', requires: ['inventario', 'compras', 'sucursales', 'traspasos', 'reorden'] },
  { id: 'agenda-salon', name: 'Agenda y cobro de salón', side: 'negocio', summary: 'Línea del día por estilista con el tiempo de pose libre, fila de quienes llegan sin cita, confirmación por WhatsApp, cobro y comisiones.', requires: ['agenda', 'caja', 'clientes'] },
];

export const templates: Template[] = [
  ...businessTemplates,
  ...verticals.map((item) => ({
    id: item.id,
    name: item.name,
    side: 'negocio' as const,
    summary: item.blurb,
    requires: [...item.serviceIds],
  })),
  ...consumerTemplates,
];

export function templatesForPayment(paidIds: readonly string[], custom: CustomPlan | null): Template[] {
  const paid = new Set(paidIds);
  const unlocked = templates.filter((item) => item.requires.every((id) => paid.has(id)));
  const name = custom?.name.trim() ?? '';
  if (!name) return unlocked;
  return [
    {
      id: CUSTOM_PLAN_ID,
      name,
      side: 'negocio',
      summary: custom?.summary.trim() || 'Plan armado a mano con los servicios de este pago.',
      requires: [],
    },
    ...unlocked,
  ];
}

export type PayInput = {
  holder: string;
  number: string;
  exp: string;
  cvv: string;
};

export type PayResult = { ok: true } | { ok: false; message: string };

export const HOLDER_MAX = 40;
export const CARD_DIGITS = 16;
export const CVV_DIGITS = 3;

export const TEST_PAYMENT: PayInput = {
  holder: 'Cliente Prueba',
  number: '4242 4242 4242 4242',
  exp: '12/30',
  cvv: '123',
};

export function clampHolder(value: string): string {
  return value.replace(/[^\p{L}\s.'’-]/gu, '').slice(0, HOLDER_MAX);
}

export function clampCard(value: string): string {
  const digits = value.replace(/\D/g, '').slice(0, CARD_DIGITS);
  return digits.replace(/(\d{4})(?=\d)/g, '$1 ');
}

export function clampExp(value: string): string {
  let digits = value.replace(/\D/g, '').slice(0, 4);
  if (digits.length === 1 && Number(digits) > 1) digits = `0${digits}`;
  if (digits.length >= 2) {
    let month = Number(digits.slice(0, 2));
    if (month < 1) month = 1;
    if (month > 12) month = 12;
    digits = String(month).padStart(2, '0') + digits.slice(2, 4);
  }
  if (digits.length <= 2) return digits;
  return `${digits.slice(0, 2)}/${digits.slice(2)}`;
}

export function clampCvv(value: string): string {
  return value.replace(/\D/g, '').slice(0, CVV_DIGITS);
}

export function paymentWithinLimits(input: PayInput): boolean {
  const holder = input.holder.trim();
  const digits = input.number.replace(/\s+/g, '');
  const exp = input.exp.trim();
  const cvv = input.cvv.trim();
  return holder.length >= 3
    && holder.length <= HOLDER_MAX
    && digits.length === CARD_DIGITS
    && /^(0[1-9]|1[0-2])\/\d{2}$/.test(exp)
    && cvv.length === CVV_DIGITS;
}

export function simulatePayment(input: PayInput): PayResult {
  const holder = clampHolder(input.holder).trim();
  const digits = input.number.replace(/\D/g, '');
  const exp = input.exp.trim();
  const cvv = input.cvv.trim();
  if (input.holder.trim().length > HOLDER_MAX) return { ok: false, message: 'El titular admite hasta 40 caracteres.' };
  if (holder.length < 3) return { ok: false, message: 'Escribe el nombre del titular.' };
  if (digits.length > CARD_DIGITS) return { ok: false, message: 'La tarjeta de prueba admite 16 dígitos.' };
  if (digits.length !== CARD_DIGITS) return { ok: false, message: 'La tarjeta de prueba lleva 16 dígitos.' };
  if (exp.length > 5) return { ok: false, message: 'La vigencia admite 5 caracteres, en MM/AA.' };
  if (!/^(0[1-9]|1[0-2])\/\d{2}$/.test(exp)) return { ok: false, message: 'La vigencia va en MM/AA.' };
  if (cvv.length > CVV_DIGITS) return { ok: false, message: 'El código de prueba admite 3 dígitos.' };
  if (!/^\d{3}$/.test(cvv)) return { ok: false, message: 'El código de prueba lleva 3 dígitos.' };
  if (digits === '4000000000000002') return { ok: false, message: 'La simulación rechazó esta tarjeta de prueba.' };
  if (digits !== '4242424242424242') {
    return { ok: false, message: 'Para aprobar la simulación usa 4242 4242 4242 4242.' };
  }
  return { ok: true };
}

function taxOf(cents: number): number {
  return Math.round(cents * TAX_RATE);
}

export function scaleTierById(id: string): ScaleTier {
  const tier = SCALE_TIERS.find((t) => t.id === id);
  return tier || SCALE_TIERS[0];
}

export function buildQuote(
  selected: readonly string[],
  verticalId: string | null,
  billing: Billing,
  scaleTierId: string = 'alacarta',
  customUsers: number = 1,
  customBranches: number = 1
): Quote {
  const tier = scaleTierById(scaleTierId);
  const packageIds = new Set(verticalId ? verticalById(verticalId)?.serviceIds ?? [] : []);
  const chosen = new Set(selected);
  const lines: QuoteLine[] = [];
  let packageList = 0;

  for (const item of offerings) {
    if (!chosen.has(item.id)) continue;
    const inPackage = packageIds.has(item.id);
    lines.push({ id: item.id, name: item.name, listCents: item.monthlyCents, inPackage });
    if (inPackage) packageList += item.monthlyCents;
  }

  const baseCents = tier.monthlyCents;
  const extraUsers = Math.max(0, customUsers - tier.users);
  const extraBranches = Math.max(0, customBranches - tier.branches);
  const extraUsersCents = extraUsers * USER_EXTRA_MONTHLY_CENTS;
  const extraBranchesCents = extraBranches * BRANCH_EXTRA_MONTHLY_CENTS;

  const packageDiscountCents = Math.round(packageList * PACKAGE_RATE);
  const servicesList = lines.reduce((sum, line) => sum + line.listCents, 0);
  const monthlySubtotalCents = baseCents + extraUsersCents + extraBranchesCents + servicesList - packageDiscountCents;
  const monthlyTaxCents = taxOf(monthlySubtotalCents);
  const monthlyTotalCents = monthlySubtotalCents + monthlyTaxCents;
  const annualSubtotalCents = monthlySubtotalCents * 12;
  const annualAfterDiscountCents = Math.round(annualSubtotalCents * (1 - ANNUAL_RATE));
  const annualDiscountCents = annualSubtotalCents - annualAfterDiscountCents;
  const annualTaxCents = taxOf(annualAfterDiscountCents);
  const annualTotalCents = annualAfterDiscountCents + annualTaxCents;

  return {
    billing,
    scaleTierId: tier.id,
    scaleTierName: tier.name,
    users: customUsers,
    branches: customBranches,
    baseCents,
    extraUsersCents,
    extraBranchesCents,
    lines,
    packageDiscountCents,
    monthlySubtotalCents,
    monthlyTaxCents,
    monthlyTotalCents,
    annualSubtotalCents,
    annualDiscountCents,
    annualAfterDiscountCents,
    annualTaxCents,
    annualTotalCents,
    dueCents: billing === 'annual' ? annualTotalCents : monthlyTotalCents,
  };
}
