import { newBlock, type Page } from './model';

// Puntos de partida del editor: los sitios de ejemplo convertidos a bloques, y una página en blanco.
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
    id: 'dental', label: 'Clínica dental', hint: 'Sereno y clínico, cita en línea',
    make: () => ({
      theme: { name: 'Alba Dental', ink: '#0f2524', paper: '#f4f6f4', accent: '#1f7a74', heading: 'newsreader', body: 'manrope', radius: 16, buttons: 'pill', width: 'normal' },
      blocks: [
        newBlock('hero', { eyebrow: 'Odontología general y estética · Polanco', title: 'Tu sonrisa, con calma y con un plan claro.', text: 'Consultorios privados, diagnóstico con fotografía y precio cerrado antes de empezar.', button: 'Agenda tu cita', link: '#reservas', image: pic('dental-sillon'), layout: 'right' }, { space: 'l' }),
        newBlock('stats', { items: [{ value: '12 años', label: 'En la misma esquina' }, { value: '4.9 / 5', label: 'En 380 reseñas' }, { value: '3 a 12 MSI', label: 'En tratamientos' }] }, { space: 's' }),
        newBlock('menu', { title: 'Tratamientos y precios', items: [
          { name: 'Limpieza y revisión', note: '50 min, con fotografía intraoral', price: '$850' },
          { name: 'Blanqueamiento', note: '90 min, con guarda para casa', price: '$4,200' },
          { name: 'Resina estética', note: 'Una sola cita', price: '$1,100' },
          { name: 'Valoración de ortodoncia', note: 'Con radiografía panorámica', price: '$600' },
        ] }, { bg: 'soft' }),
        newBlock('booking', { title: 'Agenda tu cita', staff: 'Quien esté libre, Dra. Paredes, Dr. Ibarra', times: '9:00, 10:00, 11:00, 12:00, 13:00, 16:00, 17:00, 18:00', closed: '0', items: [{ name: 'Limpieza y revisión', minutes: '50 min', price: '$850' }, { name: 'Primera visita', minutes: '1 h', price: '$600' }, { name: 'Blanqueamiento', minutes: '1 h 30 min', price: '$4,200' }] }),
        newBlock('gallery', { title: 'El consultorio', cols: '3', items: [{ src: pic('dental-equipo'), alt: 'Equipo dental sobre la cubierta' }, { src: pic('dental-rayosx'), alt: 'Equipo de radiografía panorámica' }, { src: pic('dental-instrumental'), alt: 'Instrumental esterilizado' }] }, { bg: 'soft' }),
        newBlock('faq', { title: 'Preguntas frecuentes', items: [{ q: '¿Atienden a niños?', a: 'Sí, desde los 4 años.' }, { q: '¿Dan factura?', a: 'Sí, el mismo día.' }] }),
      ],
    }),
  },
  {
    id: 'estudio', label: 'Estudio de entrenamiento', hint: 'Oscuro y condensado, clases',
    make: () => ({
      theme: { name: 'Pulso Estudio', ink: '#f1f0ea', paper: '#0b0b0a', accent: '#d7ff3a', heading: 'archivo', body: 'intertight', radius: 0, buttons: 'square', width: 'wide' },
      blocks: [
        newBlock('hero', { eyebrow: 'Clases de 50 minutos · Grupos de máximo 18', title: 'Entrena con gente que sí llega.', text: 'Fuerza, acondicionamiento y movilidad con coach en cada clase. Apartas tu lugar desde el celular.', button: 'Reserva tu clase', link: '#reservas', image: pic('gym-discos'), layout: 'below' }, { space: 'l' }),
        newBlock('booking', { title: 'Reserva tu lugar', staff: 'Renata, Íker, Sofía', times: '06:30, 07:45, 09:00, 18:00, 19:15, 20:30', closed: '0', items: [{ name: 'Fuerza básica', minutes: '50 min', price: '$180' }, { name: 'Kettlebell', minutes: '50 min', price: '$180' }, { name: 'Movilidad y core', minutes: '50 min', price: '$180' }] }),
        newBlock('menu', { title: 'Membresías', items: [
          { name: 'Clase suelta', note: 'Cuando quieras', price: '$180' },
          { name: '8 clases al mes', note: 'Dos por semana', price: '$1,190' },
          { name: 'Ilimitado', note: 'Todas las clases del horario', price: '$1,690' },
        ] }, { bg: 'soft' }),
        newBlock('gallery', { title: 'Un solo salón, bien equipado', cols: '2', items: [{ src: pic('gym-estudio'), alt: 'Sala de entrenamiento funcional' }, { src: pic('gym-kettlebell'), alt: 'Entrenamiento con kettlebell' }] }),
        newBlock('cta', { title: 'Tu primera clase es gratis', text: 'Trae ropa cómoda; nosotros ponemos el resto.', button: 'Apartar mi clase', link: '#reservas' }, { bg: 'ink', align: 'center' }),
      ],
    }),
  },
  {
    id: 'reparacion', label: 'Reparación de celulares', hint: 'Técnico, precios por modelo',
    make: () => ({
      theme: { name: 'Circuito Lab', ink: '#111315', paper: '#f2f3f0', accent: '#ff5a1f', heading: 'sora', body: 'plex', radius: 12, buttons: 'soft', width: 'wide' },
      blocks: [
        newBlock('hero', { eyebrow: 'Lab abierto · 7 técnicos en turno', title: 'Tu celular, reparado hoy. Con 90 días de garantía.', text: 'Pantallas, baterías y puertos en menos de una hora, con piezas probadas y diagnóstico gratis.', button: 'Cotiza tu equipo', link: '#contacto', image: pic('rep-piezas'), layout: 'right' }, { space: 'l' }),
        newBlock('menu', { title: 'Precios de referencia', items: [
          { name: 'Pantalla', note: '1 h · según modelo', price: 'desde $1,900' },
          { name: 'Batería', note: '40 min', price: 'desde $750' },
          { name: 'Puerto de carga', note: '45 min', price: 'desde $600' },
          { name: 'Cámara trasera', note: '1 h', price: 'desde $1,300' },
        ] }),
        newBlock('features', { title: 'Lo que hacemos distinto', items: [
          { title: 'Diagnóstico en 15 min', text: 'Probamos 32 puntos sin costo.' }, { title: 'Tus datos no se tocan', text: 'No pedimos tu contraseña.' }, { title: '90 días de garantía', text: 'En pieza y mano de obra.' },
        ] }, { bg: 'soft' }),
        newBlock('image', { src: pic('rep-camara'), alt: 'Módulo de cámara de un smartphone desarmado en piezas', ratio: '21/9' }, { space: 's' }),
        newBlock('form', { title: 'Cotiza tu reparación', text: 'Dinos marca, modelo y qué le pasa. Te respondemos con precio y hora.', button: 'Enviar', done: 'Recibimos tu solicitud. Te escribimos en minutos.' }),
      ],
    }),
  },
  {
    id: 'contable', label: 'Despacho contable', hint: 'Editorial, servicios y diagnóstico',
    make: () => ({
      theme: { name: 'Cifra y Asociados', ink: '#14213d', paper: '#f5f1e8', accent: '#a8823f', heading: 'fraunces', body: 'plex', radius: 2, buttons: 'square', width: 'normal' },
      blocks: [
        newBlock('hero', { eyebrow: 'Contadores públicos · Querétaro · Desde 2004', title: 'Impuestos en orden, sin sustos de fin de mes.', text: 'Llevamos la contabilidad de negocios, profesionistas y empresas con una iguala fija.', button: 'Diagnóstico sin costo', link: '#contacto', image: pic('conta-laptop'), layout: 'below' }, { space: 'l' }),
        newBlock('features', { title: 'Lo que hacemos cada mes', items: [
          { title: 'Contabilidad mensual', text: 'Declaraciones de ISR e IVA a tiempo.' }, { title: 'Nómina e IMSS', text: 'Recibos timbrados y cuotas.' },
          { title: 'Declaración anual', text: 'Deducciones revisadas una por una.' }, { title: 'Defensa ante el SAT', text: 'Requerimientos y aclaraciones.' },
        ] }),
        newBlock('menu', { title: 'Igualas de referencia', items: [
          { name: 'RESICO persona física', note: 'Hasta 20 facturas al mes', price: 'desde $900' },
          { name: 'Actividad empresarial', note: 'Con contabilidad electrónica', price: 'desde $1,500' },
          { name: 'Persona moral', note: 'Con estados financieros', price: 'desde $3,800' },
        ] }, { bg: 'soft' }),
        newBlock('quote', { text: 'Escribe aquí lo que te dijo un cliente real, con su permiso.', who: 'Nombre del cliente' }, { align: 'center' }),
        newBlock('form', { title: 'Agenda tu diagnóstico', text: '45 minutos por videollamada, sin compromiso.', button: 'Agendar', done: 'Gracias. Te escribimos con tres horarios.' }, { bg: 'soft' }),
      ],
    }),
  },
  {
    id: 'hotel', label: 'Hotel boutique', hint: 'Lujo sereno, habitaciones y reserva',
    make: () => ({
      theme: { name: 'Casona Encino', ink: '#1f1a14', paper: '#f1ebe0', accent: '#8a6a3a', heading: 'dmserif', body: 'manrope', radius: 0, buttons: 'square', width: 'wide' },
      blocks: [
        newBlock('hero', { eyebrow: 'Doce habitaciones · Centro histórico', title: 'Una casa antigua, para pocos huéspedes.', text: 'Una casona de 1782 con patio de naranjos y desayuno incluido.', button: 'Ver disponibilidad', link: '#reservas', image: pic('hotel-fachada'), layout: 'below' }, { space: 'l' }),
        newBlock('cards', { title: 'Habitaciones', items: [
          { image: pic('hotel-dosel'), title: 'Suite Dosel', text: '48 m², cama con dosel y tina.', price: 'desde $5,800 / noche' },
          { image: pic('hotel-salon'), title: 'Estudio Jardín', text: '36 m², salida al jardín.', price: 'desde $4,200 / noche' },
          { image: pic('hotel-comedor'), title: 'Casa del Patio', text: '70 m², para cuatro huéspedes.', price: 'desde $7,900 / noche' },
        ] }),
        newBlock('booking', { title: 'Reserva tu estancia', staff: 'Suite Dosel, Estudio Jardín, Casa del Patio', times: '15:00, 16:00, 17:00, 18:00', closed: '-1', items: [{ name: 'Una noche', minutes: 'Entrada 15:00', price: '$5,800' }, { name: 'Dos noches', minutes: 'Entrada 15:00', price: '$11,600' }] }, { bg: 'soft' }),
        newBlock('features', { title: 'Durante tu estancia', items: [{ title: 'Desayuno en el patio', text: 'De 8:00 a 11:30.' }, { title: 'Recorrido a pie', text: 'Sábados a las 10:00.' }, { title: 'Cena de seis tiempos', text: 'Jueves y viernes.' }] }),
        newBlock('visit', { place: 'Calle de Hospicio 22, Centro', detail: 'A tres cuadras de la Parroquia.', items: [{ day: 'Recepción', hours: 'Las 24 horas' }, { day: 'Entrada / salida', hours: '15:00 / 12:00' }], button: 'Ver en el mapa' }, { bg: 'soft' }),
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
