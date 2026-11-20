import { newBlock, type Page } from './model';

// Puntos de partida del editor: los tres sitios de ejemplo convertidos a bloques, y una página en blanco.
const pic = (n: string) => `/plantillas/fotos/${n}.webp`;

export const presets: { id: string; label: string; hint: string; make: () => Page }[] = [
  {
    id: 'panaderia', label: 'Panadería y café', hint: 'Editorial cálido, carta y visita',
    make: () => ({
      theme: { name: 'Miga', ink: '#1e1a15', paper: '#f3eee5', accent: '#8c3a1c', heading: 'fraunces', body: 'intertight', radius: 4, buttons: 'pill', width: 'normal' },
      blocks: [
        newBlock('hero', { eyebrow: 'Panadería y café · Roma Norte', title: 'Pan de masa madre, horneado dos veces al día.', text: 'Hogazas, laminados y café de Veracruz. Encarga antes de las 11:00 y lo recoges caliente en la tarde.', button: 'Encarga tu pan', link: '#contacto', image: pic('pan-puertas'), layout: 'right' }, { space: 'l' }),
        newBlock('stats', { items: [{ value: '7:30', label: 'Primera horneada' }, { value: '13:00', label: 'Segunda horneada' }, { value: '48 h', label: 'Fermentación' }] }, { space: 's' }),
        newBlock('menu', { title: 'La carta de hoy', items: [
          { name: 'Hogaza de masa madre', note: '48 horas de fermentación', price: '$95' },
          { name: 'Centeno con alcaravea', note: 'Miga densa, ideal para tostar', price: '$88' },
          { name: 'Croissant de mantequilla', note: 'Laminado a mano', price: '$48' },
          { name: 'Espresso', note: 'Veracruz, tueste medio', price: '$40' },
        ] }),
        newBlock('gallery', { title: 'Un horno de piedra y una barra pequeña', cols: '3', items: [{ src: pic('pan-horno'), alt: 'Hogazas en el horno' }, { src: pic('cafe-tamper'), alt: 'Café en el portafiltro' }, { src: pic('pan-canastos'), alt: 'Masa en canastos' }] }, { bg: 'soft' }),
        newBlock('form', { title: 'Encarga y pasa a recoger', text: 'Dinos qué piezas quieres y a qué hora pasas. Pagas en mostrador.', button: 'Apartar pedido', done: 'Listo, tu encargo te espera.' }),
        newBlock('visit', { place: 'Colima, Roma Norte', detail: 'A dos calles del Jardín Pushkin, junto a la ciclovía.', items: [{ day: 'Martes a domingo', hours: '7:30 a 19:00' }, { day: 'Lunes', hours: 'Cerrado' }], button: 'Ver la zona en el mapa' }, { bg: 'soft' }),
      ],
    }),
  },
  {
    id: 'floreria', label: 'Florería', hint: 'Minimalista, foto a todo lo ancho',
    make: () => ({
      theme: { name: 'Tallo', ink: '#17241b', paper: '#fbfaf6', accent: '#a6532c', heading: 'newsreader', body: 'manrope', radius: 2, buttons: 'square', width: 'wide' },
      blocks: [
        newBlock('hero', { eyebrow: '', title: 'Ramos de temporada, armados el mismo día en Coyoacán.', text: 'Pide antes de las 14:00 y llega hoy a Coyoacán, Benito Juárez o Tlalpan.', button: 'Pedir un ramo', link: '#contacto', image: pic('flor-tallos'), layout: 'below' }, { space: 'l' }),
        newBlock('cards', { title: 'Cuatro ramos, tres tamaños', items: [
          { image: pic('flor-botones'), title: 'Cobre', text: 'Leucadendro, rosa café y pasto pampa.', price: 'desde $680' },
          { image: pic('flor-ramo'), title: 'Campo', text: 'Margarita, eucalipto y espiga.', price: 'desde $520' },
        ] }),
        newBlock('quote', { text: 'Escribe aquí lo que te dijo un cliente real, con su permiso.', who: 'Nombre del cliente' }, { bg: 'soft', align: 'center' }),
        newBlock('faq', { title: 'Antes de pedir', items: [{ q: '¿Entregan el mismo día?', a: 'Sí, si pides antes de las 14:00.' }, { q: '¿Puedo poner una tarjeta?', a: 'Sí, con un mensaje de hasta 140 caracteres.' }] }),
        newBlock('cta', { title: 'Un ramo para hoy', text: 'Te avisamos cuando salga del taller.', button: 'Pedir un ramo', link: '#contacto' }, { bg: 'ink', align: 'center' }),
        newBlock('visit', { place: 'Francisco Sosa, Coyoacán', detail: 'Taller abierto; entregas los domingos.', items: [{ day: 'Lunes a sábado', hours: '9:00 a 19:00' }, { day: 'Domingo', hours: 'Solo entregas' }], button: 'Ver la zona' }),
      ],
    }),
  },
  {
    id: 'taller', label: 'Taller a medida', hint: 'Suizo y condensado, cotización',
    make: () => ({
      theme: { name: 'Ceniza', ink: '#141311', paper: '#ebe9e4', accent: '#c2410c', heading: 'archivo', body: 'intertight', radius: 0, buttons: 'square', width: 'wide' },
      blocks: [
        newBlock('hero', { eyebrow: 'Taller en San Pedro de los Pinos · Desde 1998', title: 'Herrería a medida para casas y comercios del poniente.', text: 'Barandales, portones y muebles de acero, forjados en nuestro taller e instalados por el mismo equipo.', button: 'Pide una cotización', link: '#contacto', image: pic('forja-martillo'), layout: 'right' }, { space: 'l' }),
        newBlock('menu', { title: 'Trabajos y precios de referencia', items: [
          { name: 'Barandales', note: 'Escalera, balcón o terraza', price: 'desde $2,400 / m' },
          { name: 'Portones', note: 'Abatible o corredizo', price: 'desde $18,500' },
          { name: 'Mueble de acero', note: 'Bases de mesa y repisas', price: 'desde $3,200' },
        ] }),
        newBlock('features', { title: 'De la medida a la instalación', items: [
          { title: '01 Visita', text: 'Medimos sin costo en la zona.' }, { title: '02 Dibujo', text: 'Precio cerrado en 48 horas.' },
          { title: '03 Forja', text: 'Fotos del avance del taller.' }, { title: '04 Instalación', text: 'Con anclaje químico y pintura.' },
        ] }, { bg: 'soft' }),
        newBlock('image', { src: pic('forja-barra'), alt: 'Herrero trabajando una barra al rojo', ratio: '21/9' }, { space: 's' }),
        newBlock('form', { title: 'Pide tu cotización', text: 'Cuéntanos qué necesitas y la colonia; te escribimos para agendar la visita.', button: 'Enviar solicitud', done: 'Recibimos tu solicitud. Te escribimos hoy.' }),
      ],
    }),
  },
  {
    id: 'tienda', label: 'Tienda en línea', hint: 'Barbería con servicios y productos',
    make: () => ({
      theme: { name: 'Barbería Nogal', ink: '#1c1a17', paper: '#f3f0ea', accent: '#8a5a2b', heading: 'dmserif', body: 'intertight', radius: 10, buttons: 'pill', width: 'normal' },
      blocks: [
        newBlock('hero', { eyebrow: 'Barbería y productos · Del Valle', title: 'Cortes, barba y productos para llevar.', text: 'Reserva tu servicio con hora o pide tus productos y pásalos a recoger. Precios con IVA incluido.', button: 'Ver productos', link: '#productos', image: pic('salon-barberia'), layout: 'right' }, { space: 'l' }),
        newBlock('menu', { title: 'Servicios', items: [{ name: 'Corte clásico', note: '40 min · tijera y máquina', price: '$280' }, { name: 'Corte y barba', note: '60 min', price: '$420' }, { name: 'Afeitado con navaja', note: '35 min · toalla caliente', price: '$320' }] }),
        newBlock('shop', { title: 'Productos' }, { bg: 'soft' }),
        newBlock('visit', { place: 'Amores, Del Valle', detail: 'Recoge tus pedidos el mismo día, después de las 13:00.', items: [{ day: 'Martes a sábado', hours: '10:00 a 20:00' }, { day: 'Domingo', hours: '10:00 a 15:00' }], button: 'Ver la zona' }),
      ],
    }),
  },
  {
    id: 'citas', label: 'Reservas y citas', hint: 'Salón con agenda en línea',
    make: () => ({
      theme: { name: 'Salón Ámbar', ink: '#1b1e24', paper: '#f2f2ee', accent: '#b4641c', heading: 'outfit', body: 'intertight', radius: 12, buttons: 'pill', width: 'normal' },
      blocks: [
        newBlock('hero', { eyebrow: 'Corte, color y peinado · Narvarte', title: 'Aparta tu cita en cuatro pasos.', text: 'Sin anticipo. Puedes cancelar sin costo hasta 2 horas antes.', button: 'Apartar cita', link: '#reservas', image: '', layout: 'none' }, { space: 'm' }),
        newBlock('booking', { title: 'Elige servicio, día y hora', items: [{ name: 'Corte y peinado', minutes: '45 min', price: '$380' }, { name: 'Color de raíz', minutes: '1 h 30 min', price: '$950' }, { name: 'Balayage', minutes: '3 h', price: '$2,400' }, { name: 'Tratamiento de hidratación', minutes: '50 min', price: '$520' }] }),
        newBlock('faq', { title: 'Antes de venir', items: [{ q: '¿Necesito anticipo?', a: 'No. Pagas en el salón al terminar.' }, { q: '¿Puedo cambiar la hora?', a: 'Sí, responde al mensaje de confirmación.' }] }, { bg: 'soft' }),
      ],
    }),
  },
  {
    id: 'mayoreo', label: 'Catálogo mayorista', hint: 'Escala por volumen y cotización',
    make: () => ({
      theme: { name: 'Distribuidora Norte', ink: '#111820', paper: '#eff1f2', accent: '#1f4fd1', heading: 'sora', body: 'plex', radius: 4, buttons: 'square', width: 'wide' },
      blocks: [
        newBlock('hero', { eyebrow: 'Ferretería y material eléctrico al mayoreo', title: 'Precio de mayoreo desde la primera caja.', text: 'Arma tu cotización en línea, ve el precio por volumen al momento y recíbela en PDF con tu RFC.', button: 'Cotizar', link: '#cotizar', image: pic('mayoreo-almacen'), layout: 'right' }, { space: 'l' }),
        newBlock('stats', { items: [{ value: '48 h', label: 'Entrega en el Bajío' }, { value: '30 días', label: 'Crédito para clientes' }, { value: '2,300', label: 'Productos en almacén' }] }, { space: 's' }),
        newBlock('wholesale', { title: 'Catálogo con precio por volumen' }),
        newBlock('features', { title: 'Cómo comprar', items: [{ title: 'Arma la cotización', text: 'El precio baja solo al llegar a cada escala.' }, { title: 'Recíbela en PDF', text: 'Con tu RFC y vigencia de 15 días.' }, { title: 'Confirma y paga', text: 'Transferencia o crédito a 30 días.' }] }, { bg: 'ink' }),
      ],
    }),
  },
  {
    id: 'vitrina', label: 'Vitrina de existencias', hint: 'Buscador con stock por sucursal',
    make: () => ({
      theme: { name: 'Ferretería La Paloma', ink: '#151515', paper: '#fafaf7', accent: '#c99a06', heading: 'bricolage', body: 'intertight', radius: 8, buttons: 'pill', width: 'normal' },
      blocks: [
        newBlock('stock', { title: '¿Lo tenemos? Búscalo antes de venir.', items: [
          { image: pic('ferre-pinzas'), name: 'Pinza de electricista 8 pulgadas', code: '7501031', price: '$189', stock: '24, 6, 0', place: 'Pasillo 3' },
          { image: pic('ferre-mangueras'), name: 'Manguera flexible 40 cm', code: '7501188', price: '$68', stock: '3, 41, 12', place: 'Pasillo 7' },
          { image: pic('ferre-lamparas'), name: 'Lámpara LED de techo 18 W', code: '7502240', price: '$249', stock: '0, 0, 8', place: 'Pasillo 9' },
          { image: pic('ferre-herramientas'), name: 'Juego de herramienta, 48 piezas', code: '7503315', price: '$1,290', stock: '2, 5, 1', place: 'Mostrador' },
        ] }, { space: 'l' }),
        newBlock('visit', { place: 'Mercado Hidalgo, Centro', detail: 'Sucursales Norte (Av. Constitución) y Sur (Blvd. Las Torres).', items: [{ day: 'Lunes a sábado', hours: '8:00 a 19:30' }, { day: 'Domingo', hours: '9:00 a 15:00' }], button: 'Ver la zona' }, { bg: 'soft' }),
      ],
    }),
  },
  {
    id: 'menu', label: 'Menú con pedido', hint: 'Taquería: el pedido llega a cocina',
    make: () => ({
      theme: { name: 'Taquería El Comal', ink: '#2a1d14', paper: '#f6efe4', accent: '#b3381c', heading: 'youngserif', body: 'intertight', radius: 14, buttons: 'pill', width: 'narrow' },
      blocks: [
        newBlock('image', { src: pic('comida-comal'), alt: 'Tortillas sobre el comal', ratio: '21/9' }, { space: 's' }),
        newBlock('text', { title: 'Taquería El Comal', body: 'Tacos al carbón desde 1987. Pide desde tu mesa; pagas al final con tu mesero.' }, { space: 's' }),
        newBlock('order', { title: 'Menú', table: 'Mesa 4', items: [
          { image: pic('comida-tacos'), cat: 'Tacos', name: 'Tacos al pastor', note: 'Cerdo al trompo, piña y cilantro. Orden de 5.', price: '$95' },
          { image: pic('comida-asada'), cat: 'Tacos', name: 'Tacos de asada', note: 'Arrachera al carbón. Orden de 4.', price: '$120' },
          { image: pic('comida-molcajete'), cat: 'Para compartir', name: 'Molcajete mixto', note: 'Para dos.', price: '$340' },
          { image: pic('comida-salsa'), cat: 'Para compartir', name: 'Salsa de molcajete y totopos', note: 'Martajada al momento.', price: '$65' },
          { image: '', cat: 'Bebidas', name: 'Agua de horchata', note: 'Medio litro.', price: '$38' },
        ] }),
      ],
    }),
  },
  {
    id: 'apartados', label: 'Apartados para recoger', hint: 'Aparta y paga en caja',
    make: () => ({
      theme: { name: 'Ferretería La Paloma', ink: '#151515', paper: '#f7f6f1', accent: '#c99a06', heading: 'bricolage', body: 'intertight', radius: 14, buttons: 'soft', width: 'narrow' },
      blocks: [
        newBlock('hero', { eyebrow: 'Ferretería La Paloma', title: 'Aparta y recoge sin hacer fila.', text: 'Guardamos las piezas en la sucursal que elijas y pagas al recoger.', button: '', link: '', image: '', layout: 'none' }, { space: 'm' }),
        newBlock('shop', { title: 'Aparta aquí', mode: 'apartado', done: 'Di el código en el mostrador de apartados. Lo guardamos 4 horas.', items: [
          { image: pic('ferre-pinzas'), name: 'Pinza de electricista 8 pulgadas', note: 'Hay existencias', price: '$189' },
          { image: pic('ferre-herramientas'), name: 'Juego de herramienta, 48 piezas', note: 'Quedan 2', price: '$1,290' },
          { image: pic('ferre-mangueras'), name: 'Manguera flexible 40 cm', note: 'Hay existencias', price: '$68' },
        ] }),
      ],
    }),
  },
  {
    id: 'blanco', label: 'En blanco', hint: 'Solo una portada para empezar',
    make: () => ({
      theme: { name: 'Mi negocio', ink: '#16181d', paper: '#f2f3f5', accent: '#2b59c3', heading: 'sora', body: 'intertight', radius: 12, buttons: 'pill', width: 'normal' },
      blocks: [newBlock('hero', { image: '', layout: 'none' }, { align: 'center', space: 'l' })],
    }),
  },
];
