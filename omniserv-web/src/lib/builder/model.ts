// Modelo del editor de sitios por bloques: una página es una lista de bloques con datos y estilo,
// más un tema global. Todo es JSON plano para guardarlo, deshacer y exportar sin conversiones.

export type BlockType =
  | 'hero' | 'text' | 'image' | 'gallery' | 'features' | 'menu' | 'cards' | 'stats'
  | 'cta' | 'visit' | 'faq' | 'form' | 'quote' | 'video' | 'spacer'
  // Bloques funcionales: traen la lógica de las plantillas (carrito, citas, existencias, cotización, pedido).
  | 'shop' | 'booking' | 'stock' | 'wholesale' | 'order';
export const appBlockTypes: BlockType[] = ['shop', 'booking', 'stock', 'wholesale', 'order'];

export type Bg = 'page' | 'soft' | 'ink' | 'accent';
export type BlockStyle = {
  bg: Bg;
  align: 'left' | 'center';
  space: 's' | 'm' | 'l';
  hidePhone: boolean;
  hideDesktop: boolean;
};
export type Item = Record<string, string>;
export type Block = { id: string; type: BlockType; style: BlockStyle; data: Record<string, any> };

export type Theme = {
  name: string;
  ink: string;
  paper: string;
  accent: string;
  heading: string; // id de headingFonts
  body: string; // id de bodyFonts
  radius: number;
  buttons: 'pill' | 'soft' | 'square';
  width: 'narrow' | 'normal' | 'wide';
};
export type Page = { theme: Theme; blocks: Block[] };

export const headingFonts = [
  { id: 'fraunces', label: 'Fraunces', family: '"Fraunces", Georgia, serif' },
  { id: 'newsreader', label: 'Newsreader', family: '"Newsreader", Georgia, serif' },
  { id: 'dmserif', label: 'DM Serif', family: '"DM Serif Display", Georgia, serif' },
  { id: 'youngserif', label: 'Young Serif', family: '"Young Serif", Georgia, serif' },
  { id: 'archivo', label: 'Archivo condensada', family: '"Archivo", sans-serif' },
  { id: 'bricolage', label: 'Bricolage', family: '"Bricolage Grotesque", sans-serif' },
  { id: 'outfit', label: 'Outfit', family: '"Outfit", sans-serif' },
  { id: 'sora', label: 'Sora', family: '"Sora", sans-serif' },
];
export const bodyFonts = [
  { id: 'intertight', label: 'Inter Tight', family: '"Inter Tight", system-ui, sans-serif' },
  { id: 'manrope', label: 'Manrope', family: '"Manrope", system-ui, sans-serif' },
  { id: 'plex', label: 'IBM Plex Sans', family: '"IBM Plex Sans", system-ui, sans-serif' },
  { id: 'figtree', label: 'Figtree', family: '"Figtree", system-ui, sans-serif' },
  { id: 'jakarta', label: 'Plus Jakarta', family: '"Plus Jakarta Sans", system-ui, sans-serif' },
];
export const fontsHref =
  'https://fonts.googleapis.com/css2?family=Fraunces:opsz,wght@9..144,400;9..144,560&family=Newsreader:ital,opsz,wght@0,6..72,400;1,6..72,400&family=DM+Serif+Display&family=Young+Serif&family=Archivo:wdth,wght@62..125,500..700&family=Bricolage+Grotesque:opsz,wght@12..96,600;12..96,700&family=Outfit:wght@500;600&family=Sora:wght@500;600&family=Inter+Tight:wght@400;500;600&family=Manrope:wght@400;500;600&family=IBM+Plex+Sans:wght@400;500;600&family=Figtree:wght@400;500;600&display=swap';

export const themePresets: (Pick<Theme, 'ink' | 'paper' | 'accent'> & { id: string; label: string })[] = [
  { id: 'crema', label: 'Crema', ink: '#1e1a15', paper: '#f3eee5', accent: '#8c3a1c' },
  { id: 'bosque', label: 'Bosque', ink: '#17241b', paper: '#fbfaf6', accent: '#a6532c' },
  { id: 'hueso', label: 'Hueso', ink: '#141311', paper: '#ebe9e4', accent: '#c2410c' },
  { id: 'pizarra', label: 'Pizarra', ink: '#16181d', paper: '#f2f3f5', accent: '#2b59c3' },
  { id: 'clinica', label: 'Clínica', ink: '#10292a', paper: '#eef4f3', accent: '#1f7a74' },
  { id: 'noche', label: 'Noche', ink: '#ecebe6', paper: '#141518', accent: '#d4a65a' },
];

// ── Campos que muestra el panel de propiedades de cada tipo de bloque ──────────
export type Field =
  | { key: string; label: string; kind: 'text' | 'textarea' | 'url' | 'image' }
  | { key: string; label: string; kind: 'select'; options: { value: string; label: string }[] }
  | { key: string; label: string; kind: 'list'; item: { key: string; label: string; kind: 'text' | 'textarea' | 'image' }[]; add: Item };

export type BlockDef = { type: BlockType; label: string; hint: string; fields: Field[]; make: () => Record<string, any> };

const pic = (n: string) => `/plantillas/fotos/${n}.webp`;

export const blockDefs: BlockDef[] = [
  {
    type: 'hero', label: 'Portada', hint: 'Título grande, texto, botón e imagen',
    fields: [
      { key: 'eyebrow', label: 'Antetítulo', kind: 'text' },
      { key: 'title', label: 'Título', kind: 'textarea' },
      { key: 'text', label: 'Texto', kind: 'textarea' },
      { key: 'button', label: 'Botón', kind: 'text' },
      { key: 'link', label: 'Enlace del botón', kind: 'url' },
      { key: 'image', label: 'Imagen', kind: 'image' },
      { key: 'layout', label: 'Composición', kind: 'select', options: [
        { value: 'right', label: 'Imagen a la derecha' }, { value: 'left', label: 'Imagen a la izquierda' },
        { value: 'below', label: 'Imagen abajo, a lo ancho' }, { value: 'none', label: 'Solo texto' },
      ] },
    ],
    make: () => ({ eyebrow: 'Tu negocio · Tu colonia', title: 'Un título que diga qué vendes y para quién.', text: 'Una o dos frases con el dato que más importa: horario, precio o zona de entrega.', button: 'Contáctanos', link: '#contacto', image: pic('pan-puertas'), layout: 'right' }),
  },
  {
    type: 'text', label: 'Texto', hint: 'Título y párrafos',
    fields: [{ key: 'title', label: 'Título', kind: 'text' }, { key: 'body', label: 'Texto', kind: 'textarea' }],
    make: () => ({ title: 'Quiénes somos', body: 'Cuenta tu historia en pocas líneas: desde cuándo abres, qué haces distinto y quién atiende.' }),
  },
  {
    type: 'image', label: 'Imagen', hint: 'Una foto a lo ancho o en marco',
    fields: [
      { key: 'src', label: 'Imagen', kind: 'image' },
      { key: 'alt', label: 'Descripción (para lectores de pantalla)', kind: 'text' },
      { key: 'ratio', label: 'Proporción', kind: 'select', options: [{ value: '16/9', label: 'Panorámica 16:9' }, { value: '3/2', label: 'Foto 3:2' }, { value: '1/1', label: 'Cuadrada' }, { value: '21/9', label: 'Banda 21:9' }] },
    ],
    make: () => ({ src: pic('flor-ramo'), alt: 'Foto del negocio', ratio: '16/9' }),
  },
  {
    type: 'gallery', label: 'Galería', hint: 'Varias fotos en cuadrícula',
    fields: [
      { key: 'title', label: 'Título', kind: 'text' },
      { key: 'cols', label: 'Columnas', kind: 'select', options: [{ value: '2', label: '2' }, { value: '3', label: '3' }, { value: '4', label: '4' }] },
      { key: 'items', label: 'Fotos', kind: 'list', item: [{ key: 'src', label: 'Imagen', kind: 'image' }, { key: 'alt', label: 'Descripción', kind: 'text' }], add: { src: pic('cafe-espresso'), alt: 'Foto' } },
    ],
    make: () => ({ title: 'El lugar', cols: '3', items: [{ src: pic('pan-horno'), alt: 'Horno' }, { src: pic('cafe-tamper'), alt: 'Barra de café' }, { src: pic('pan-canastos'), alt: 'Masa en canastos' }] }),
  },
  {
    type: 'features', label: 'Columnas', hint: 'Puntos fuertes en 2 a 4 columnas',
    fields: [
      { key: 'title', label: 'Título', kind: 'text' },
      { key: 'items', label: 'Columnas', kind: 'list', item: [{ key: 'title', label: 'Título', kind: 'text' }, { key: 'text', label: 'Texto', kind: 'textarea' }], add: { title: 'Nuevo punto', text: 'Descríbelo en una frase.' } },
    ],
    make: () => ({ title: 'Por qué venir', items: [{ title: 'Recién hecho', text: 'Horneamos dos veces al día.' }, { title: 'Ingredientes locales', text: 'Harina de molino de Puebla.' }, { title: 'Sin fila', text: 'Encarga en línea y pasa a recoger.' }] }),
  },
  {
    type: 'menu', label: 'Lista de precios', hint: 'Carta, servicios o tarifas',
    fields: [
      { key: 'title', label: 'Título', kind: 'text' },
      { key: 'items', label: 'Renglones', kind: 'list', item: [{ key: 'name', label: 'Nombre', kind: 'text' }, { key: 'note', label: 'Nota', kind: 'text' }, { key: 'price', label: 'Precio', kind: 'text' }], add: { name: 'Nuevo producto', note: '', price: '$0' } },
    ],
    make: () => ({ title: 'Precios', items: [{ name: 'Corte clásico', note: '40 min', price: '$280' }, { name: 'Corte y barba', note: '60 min', price: '$420' }] }),
  },
  {
    type: 'cards', label: 'Tarjetas', hint: 'Productos o servicios con foto',
    fields: [
      { key: 'title', label: 'Título', kind: 'text' },
      { key: 'items', label: 'Tarjetas', kind: 'list', item: [{ key: 'image', label: 'Imagen', kind: 'image' }, { key: 'title', label: 'Título', kind: 'text' }, { key: 'text', label: 'Texto', kind: 'textarea' }, { key: 'price', label: 'Precio', kind: 'text' }], add: { image: pic('ferre-herramientas'), title: 'Nueva tarjeta', text: '', price: '' } },
    ],
    make: () => ({ title: 'Lo más pedido', items: [{ image: pic('flor-botones'), title: 'Ramo de temporada', text: 'Armado el mismo día.', price: '$720' }, { image: pic('flor-ramo'), title: 'Ramo blanco', text: 'Rosa y lisianthus.', price: '$890' }] }),
  },
  {
    type: 'stats', label: 'Cifras', hint: 'Números que dan confianza',
    fields: [{ key: 'items', label: 'Cifras', kind: 'list', item: [{ key: 'value', label: 'Número', kind: 'text' }, { key: 'label', label: 'Qué mide', kind: 'text' }], add: { value: '10', label: 'Nueva cifra' } }],
    make: () => ({ items: [{ value: '48 h', label: 'Precio cerrado' }, { value: '5 años', label: 'Garantía' }, { value: '1998', label: 'Desde' }] }),
  },
  {
    type: 'cta', label: 'Llamado a la acción', hint: 'Banda con un botón',
    fields: [{ key: 'title', label: 'Título', kind: 'text' }, { key: 'text', label: 'Texto', kind: 'textarea' }, { key: 'button', label: 'Botón', kind: 'text' }, { key: 'link', label: 'Enlace', kind: 'url' }],
    make: () => ({ title: '¿Listo para pedir?', text: 'Te confirmamos por WhatsApp en minutos.', button: 'Hacer pedido', link: '#contacto' }),
  },
  {
    type: 'visit', label: 'Ubicación y horario', hint: 'Dirección, horas y mapa',
    fields: [
      { key: 'place', label: 'Calle y colonia', kind: 'text' },
      { key: 'detail', label: 'Cómo llegar', kind: 'textarea' },
      { key: 'items', label: 'Horario', kind: 'list', item: [{ key: 'day', label: 'Días', kind: 'text' }, { key: 'hours', label: 'Horas', kind: 'text' }], add: { day: 'Domingo', hours: 'Cerrado' } },
      { key: 'button', label: 'Texto del enlace al mapa', kind: 'text' },
    ],
    make: () => ({ place: 'Colima, Roma Norte', detail: 'A dos calles del Jardín Pushkin.', items: [{ day: 'Martes a sábado', hours: '8:00 a 19:00' }, { day: 'Domingo', hours: '9:00 a 15:00' }], button: 'Ver en el mapa' }),
  },
  {
    type: 'faq', label: 'Preguntas', hint: 'Preguntas frecuentes desplegables',
    fields: [{ key: 'title', label: 'Título', kind: 'text' }, { key: 'items', label: 'Preguntas', kind: 'list', item: [{ key: 'q', label: 'Pregunta', kind: 'text' }, { key: 'a', label: 'Respuesta', kind: 'textarea' }], add: { q: 'Nueva pregunta', a: 'Respuesta.' } }],
    make: () => ({ title: 'Preguntas frecuentes', items: [{ q: '¿Hacen envíos?', a: 'Sí, dentro de la colonia y las vecinas.' }, { q: '¿Aceptan tarjeta?', a: 'Débito, crédito y transferencia.' }] }),
  },
  {
    type: 'form', label: 'Formulario', hint: 'Contacto o cotización',
    fields: [{ key: 'title', label: 'Título', kind: 'text' }, { key: 'text', label: 'Texto', kind: 'textarea' }, { key: 'button', label: 'Botón', kind: 'text' }, { key: 'done', label: 'Mensaje al enviar', kind: 'text' },
      { key: 'kind', label: 'Tipo de solicitud', kind: 'select', options: [{ value: 'contacto', label: 'Contacto' }, { value: 'pedido', label: 'Pedido' }, { value: 'cotizacion', label: 'Cotización' }, { value: 'reserva', label: 'Reserva' }] }],
    make: () => ({ kind: 'contacto', title: 'Escríbenos', text: 'Respondemos el mismo día en horario de atención.', button: 'Enviar', done: 'Gracias, te escribimos pronto.' }),
  },
  {
    type: 'quote', label: 'Testimonio', hint: 'Una frase de un cliente real',
    fields: [{ key: 'text', label: 'Frase', kind: 'textarea' }, { key: 'who', label: 'Quién lo dijo', kind: 'text' }],
    make: () => ({ text: 'Escribe aquí lo que te dijo un cliente real, con su permiso.', who: 'Nombre del cliente' }),
  },
  {
    type: 'video', label: 'Video', hint: 'YouTube o Vimeo',
    fields: [{ key: 'url', label: 'Enlace del video', kind: 'url' }, { key: 'title', label: 'Título', kind: 'text' }],
    make: () => ({ url: '', title: 'Así trabajamos' }),
  },
  {
    type: 'shop', label: 'Tienda', hint: 'Catálogo con carrito o apartado',
    fields: [
      { key: 'title', label: 'Título', kind: 'text' },
      { key: 'mode', label: 'Cómo se compra', kind: 'select', options: [{ value: 'carrito', label: 'Carrito y pago' }, { value: 'apartado', label: 'Apartar y pagar al recoger' }] },
      { key: 'items', label: 'Productos', kind: 'list', item: [{ key: 'image', label: 'Imagen', kind: 'image' }, { key: 'name', label: 'Nombre', kind: 'text' }, { key: 'note', label: 'Detalle', kind: 'text' }, { key: 'price', label: 'Precio', kind: 'text' }], add: { image: '', name: 'Nuevo producto', note: '', price: '$100' } },
      { key: 'done', label: 'Mensaje al confirmar', kind: 'text' },
    ],
    make: () => ({ title: 'Productos', mode: 'carrito', done: 'Te escribimos para confirmar la entrega.', items: [
      { image: pic('salon-tijeras'), name: 'Shampoo de romero 250 ml', note: 'Uso diario', price: '$240' },
      { image: '', name: 'Aceite para barba 30 ml', note: 'Aroma a cedro', price: '$310' },
      { image: '', name: 'Pomada mate 100 g', note: 'Fijación media', price: '$260' },
    ] }),
  },
  {
    type: 'booking', label: 'Reservas', hint: 'Servicio, día, hora y datos',
    fields: [
      { key: 'title', label: 'Título', kind: 'text' },
      { key: 'items', label: 'Servicios', kind: 'list', item: [{ key: 'name', label: 'Servicio', kind: 'text' }, { key: 'minutes', label: 'Duración', kind: 'text' }, { key: 'price', label: 'Precio', kind: 'text' }], add: { name: 'Nuevo servicio', minutes: '30 min', price: '$200' } },
      { key: 'staff', label: 'Personal (separado por comas)', kind: 'text' },
      { key: 'times', label: 'Horarios (separados por comas)', kind: 'text' },
      { key: 'closed', label: 'Día de descanso', kind: 'select', options: [{ value: '1', label: 'Lunes' }, { value: '0', label: 'Domingo' }, { value: '-1', label: 'Ninguno' }] },
    ],
    make: () => ({ title: 'Aparta tu cita', staff: 'Quien esté libre, Ana, Diego', times: '10:00, 10:45, 11:30, 12:15, 13:30, 15:00, 16:15, 17:30', closed: '1', items: [
      { name: 'Corte y peinado', minutes: '45 min', price: '$380' }, { name: 'Color de raíz', minutes: '1 h 30 min', price: '$950' },
    ] }),
  },
  {
    type: 'stock', label: 'Existencias', hint: 'Buscador con stock por sucursal',
    fields: [
      { key: 'title', label: 'Título', kind: 'text' },
      { key: 'branches', label: 'Sucursales (separadas por comas)', kind: 'text' },
      { key: 'items', label: 'Artículos', kind: 'list', item: [{ key: 'image', label: 'Imagen', kind: 'image' }, { key: 'name', label: 'Nombre', kind: 'text' }, { key: 'code', label: 'Código', kind: 'text' }, { key: 'price', label: 'Precio', kind: 'text' }, { key: 'stock', label: 'Existencias por sucursal (ej. 24, 6, 0)', kind: 'text' }, { key: 'place', label: 'Pasillo o ubicación', kind: 'text' }], add: { image: '', name: 'Nuevo artículo', code: '', price: '$0', stock: '0, 0, 0', place: '' } },
    ],
    make: () => ({ title: '¿Lo tenemos? Búscalo antes de venir.', branches: 'Centro, Norte, Sur', items: [
      { image: pic('ferre-pinzas'), name: 'Pinza de electricista 8 pulgadas', code: '7501031', price: '$189', stock: '24, 6, 0', place: 'Pasillo 3' },
      { image: pic('ferre-mangueras'), name: 'Manguera flexible 40 cm', code: '7501188', price: '$68', stock: '3, 41, 12', place: 'Pasillo 7' },
    ] }),
  },
  {
    type: 'wholesale', label: 'Cotizador por volumen', hint: 'Escala de precios y cotización con RFC',
    fields: [
      { key: 'title', label: 'Título', kind: 'text' },
      { key: 'items', label: 'Productos', kind: 'list', item: [{ key: 'image', label: 'Imagen', kind: 'image' }, { key: 'name', label: 'Nombre', kind: 'text' }, { key: 'sku', label: 'SKU', kind: 'text' }, { key: 'pack', label: 'Piezas por caja', kind: 'text' }, { key: 'tiers', label: 'Escala (desde:precio, separadas por comas)', kind: 'text' }], add: { image: '', name: 'Nuevo producto', sku: '', pack: '10', tiers: '10:100, 50:90, 200:80' } },
      { key: 'done', label: 'Mensaje al enviar', kind: 'text' },
    ],
    make: () => ({ title: 'Precio de mayoreo desde la primera caja', done: 'Te mandamos el PDF de la cotización en minutos.', items: [
      { image: pic('ferre-herramientas'), name: 'Juego de herramienta, 48 piezas', sku: 'HN-JG-48', pack: '4', tiers: '4:985, 20:910, 60:845' },
      { image: pic('ferre-lamparas'), name: 'Lámpara LED de techo 18 W', sku: 'EL-LD-18', pack: '10', tiers: '10:189, 60:168, 200:151' },
    ] }),
  },
  {
    type: 'order', label: 'Pedido en mesa', hint: 'Menú que manda el pedido a cocina',
    fields: [
      { key: 'title', label: 'Título', kind: 'text' },
      { key: 'table', label: 'Mesa (o "Para llevar")', kind: 'text' },
      { key: 'items', label: 'Platillos', kind: 'list', item: [{ key: 'image', label: 'Imagen', kind: 'image' }, { key: 'cat', label: 'Categoría', kind: 'text' }, { key: 'name', label: 'Nombre', kind: 'text' }, { key: 'note', label: 'Descripción', kind: 'text' }, { key: 'price', label: 'Precio', kind: 'text' }], add: { image: '', cat: 'Otros', name: 'Nuevo platillo', note: '', price: '$50' } },
    ],
    make: () => ({ title: 'Menú', table: 'Mesa 4', items: [
      { image: pic('comida-tacos'), cat: 'Tacos', name: 'Tacos al pastor', note: 'Orden de 5', price: '$95' },
      { image: pic('comida-asada'), cat: 'Tacos', name: 'Tacos de asada', note: 'Orden de 4', price: '$120' },
      { image: '', cat: 'Bebidas', name: 'Agua de horchata', note: 'Medio litro', price: '$38' },
    ] }),
  },
  {
    type: 'spacer', label: 'Separador', hint: 'Espacio o línea entre secciones',
    fields: [{ key: 'line', label: 'Estilo', kind: 'select', options: [{ value: 'line', label: 'Línea' }, { value: 'space', label: 'Solo espacio' }] }],
    make: () => ({ line: 'line' }),
  },
];
export const defOf = (t: BlockType) => blockDefs.find((d) => d.type === t)!;

/** Variables CSS del tema para envolver la página (editor y sitio publicado). */
export function themeStyle(t: Theme): string {
  const hfont = headingFonts.find((f) => f.id === t.heading)?.family ?? headingFonts[0].family;
  const bfont = bodyFonts.find((f) => f.id === t.body)?.family ?? bodyFonts[0].family;
  const btn = t.buttons === 'pill' ? '999px' : t.buttons === 'soft' ? '10px' : '0px';
  const maxw = t.width === 'narrow' ? '960px' : t.width === 'wide' ? '1280px' : '1120px';
  const weight = t.heading === 'archivo' || t.heading === 'bricolage' ? 650 : 500;
  return `--ink: ${t.ink}; --paper: ${t.paper}; --accent: ${t.accent}; --hfont: ${hfont}; --bfont: ${bfont}; --radius: ${t.radius}px; --btn-radius: ${btn}; --maxw: ${maxw}; --hweight: ${weight};`;
}

export const num = (v: string) => Number(String(v ?? '').replace(/[^\d.]/g, '')) || 0;
export const peso = (n: number) => n.toLocaleString('es-MX', { style: 'currency', currency: 'MXN', maximumFractionDigits: n % 1 ? 2 : 0 });
export const csv = (v: string) => String(v ?? '').split(',').map((x) => x.trim()).filter(Boolean);

export const uid = () => Math.random().toString(36).slice(2, 10);
export const defaultStyle = (over: Partial<BlockStyle> = {}): BlockStyle => ({ bg: 'page', align: 'left', space: 'm', hidePhone: false, hideDesktop: false, ...over });
export const newBlock = (type: BlockType, data?: Record<string, any>, style?: Partial<BlockStyle>): Block => ({
  id: uid(), type, style: defaultStyle(style), data: { ...defOf(type).make(), ...(data ?? {}) },
});

// Fotos de la biblioteca de plantillas que se pueden elegir sin subir nada.
export const libraryPhotos = [
  'pan-puertas', 'pan-horno', 'pan-canastos', 'pan-pala', 'cafe-espresso', 'cafe-tamper', 'cafe-tostador',
  'flor-tallos', 'flor-ramo', 'flor-botones', 'forja-martillo', 'forja-tenazas', 'forja-yunque', 'forja-barra',
  'salon-barberia', 'salon-tijeras', 'ferre-herramientas', 'ferre-lamparas', 'mayoreo-almacen',
  'taller-manos', 'taller-herramientas', 'taller-elevador', 'comida-tacos', 'comida-asada', 'comida-molcajete', 'comida-salsa', 'comida-comal',
  'ferre-pinzas', 'ferre-mangueras',
].map((n) => `/plantillas/fotos/${n}.webp`);

// Convierte un enlace de YouTube o Vimeo en su dirección para insertar; cualquier otra cosa se ignora.
export function embedUrl(url: string): string | null {
  const yt = url.match(/(?:youtube\.com\/(?:watch\?v=|shorts\/|embed\/)|youtu\.be\/)([\w-]{11})/);
  if (yt) return `https://www.youtube-nocookie.com/embed/${yt[1]}`;
  const vm = url.match(/vimeo\.com\/(\d+)/);
  if (vm) return `https://player.vimeo.com/video/${vm[1]}`;
  return null;
}

// Reduce la imagen subida a 1600 px y la guarda como WebP para que quepa en el almacenamiento del navegador.
export async function compressImage(file: File, max = 1600): Promise<string> {
  const bmp = await createImageBitmap(file);
  const k = Math.min(1, max / Math.max(bmp.width, bmp.height));
  const c = document.createElement('canvas');
  c.width = Math.round(bmp.width * k);
  c.height = Math.round(bmp.height * k);
  c.getContext('2d')!.drawImage(bmp, 0, 0, c.width, c.height);
  return c.toDataURL('image/webp', 0.82);
}
