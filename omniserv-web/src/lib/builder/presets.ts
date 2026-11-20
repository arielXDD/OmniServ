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
    id: 'blanco', label: 'En blanco', hint: 'Solo una portada para empezar',
    make: () => ({
      theme: { name: 'Mi negocio', ink: '#16181d', paper: '#f2f3f5', accent: '#2b59c3', heading: 'sora', body: 'intertight', radius: 12, buttons: 'pill', width: 'normal' },
      blocks: [newBlock('hero', { image: '', layout: 'none' }, { align: 'center', space: 'l' })],
    }),
  },
];
