// Textos legales del sitio público (/privacidad, /terminos, /cookies).
// Borrador basado en lo que el sitio y la API realmente guardan; debe revisarlo un abogado antes de publicar.
// Los datos de la empresa van solo aquí: al llenarlos se actualizan las tres páginas.
export const EMPRESA = {
  marca: 'OmniServ',
  razonSocial: '[Razón social del responsable]',
  domicilio: '[Domicilio fiscal completo]',
  correo: '[correo de contacto]',
  ciudadJurisdiccion: '[Ciudad, Estado]',
};

export const ACTUALIZADO = '19 de noviembre de 2026';

export type LegalSection = { h: string; p?: string[]; list?: string[]; after?: string[] };
export type LegalDoc = { title: string; lede: string; sections: LegalSection[] };

const E = EMPRESA;

export const privacidad: LegalDoc = {
  title: 'Aviso de privacidad',
  lede: `Cómo ${E.marca} trata los datos personales que nos das al usar este sitio y al contratar el servicio.`,
  sections: [
    {
      h: 'Quién es el responsable',
      p: [
        `${E.razonSocial} («${E.marca}»), con domicilio en ${E.domicilio}, es responsable del tratamiento de tus datos personales conforme a la Ley Federal de Protección de Datos Personales en Posesión de los Particulares y su normativa aplicable.`,
        `Para cualquier asunto de privacidad escríbenos a ${E.correo}.`,
      ],
    },
    {
      h: 'Qué datos recabamos',
      list: [
        'Al contratar: correo electrónico, nombre de quien administra la cuenta y nombre del negocio.',
        'Del plan: escala, giro y módulos elegidos, periodo (mensual o anual) e importe.',
        'Del pago: el identificador y el estado del cobro que nos informa Mercado Pago. No recibimos ni guardamos los datos de tu tarjeta; los capturas directamente en Mercado Pago.',
        'Técnicos: dirección IP y datos del navegador o dispositivo, que el servidor registra para seguridad y para limitar intentos abusivos.',
        'Al usar el servicio: la información que tú y tu personal capturen (productos, ventas, citas, clientes, inventario). Esa información es tuya; la tratamos solo por tu cuenta para prestar el servicio.',
      ],
      after: ['No recabamos datos personales sensibles.'],
    },
    {
      h: 'Para qué los usamos',
      p: ['Finalidades necesarias para el servicio:'],
      list: [
        'Crear tu negocio y tu cuenta al aprobarse el pago, y enviarte el correo de bienvenida y acceso.',
        'Cobrar, verificar pagos y emitir comprobantes.',
        'Prestar, mantener y proteger el servicio: inicio de sesión, activación de dispositivos, respaldos y prevención de fraude.',
        'Atender dudas, soporte y solicitudes sobre tus datos.',
        'Cumplir obligaciones legales y fiscales.',
      ],
    },
    {
      h: 'Finalidades secundarias',
      p: [
        `Con tu permiso podríamos enviarte novedades del producto. Si no lo deseas, escríbenos a ${E.correo}; negarte no afecta el servicio. Hoy no enviamos publicidad ni usamos herramientas de rastreo o analítica de terceros en este sitio.`,
      ],
    },
    {
      h: 'Con quién los compartimos',
      list: [
        'Mercado Pago, para procesar el cobro.',
        'Proveedores de infraestructura (hospedaje, base de datos y envío de correo) que actúan por nuestra cuenta y bajo obligación de confidencialidad.',
        'Autoridades, cuando una ley o una orden lo exija.',
      ],
      after: ['No vendemos ni rentamos tus datos personales.'],
    },
    {
      h: 'Tus derechos (ARCO)',
      p: [
        `Puedes acceder a tus datos, rectificarlos, cancelarlos u oponerte a su tratamiento, así como revocar tu consentimiento o limitar su uso. Envía tu solicitud a ${E.correo} con tu nombre, el correo de la cuenta, un documento que acredite tu identidad y la descripción de lo que pides. Te responderemos en un plazo máximo de 20 días hábiles.`,
      ],
    },
    {
      h: 'Cuánto tiempo los guardamos',
      p: [
        'Mientras tu cuenta esté activa y, después, solo el tiempo que exijan las obligaciones fiscales y legales. Al terminar el servicio puedes pedir una copia de tu información antes de que se elimine.',
      ],
    },
    {
      h: 'Seguridad',
      p: [
        'Usamos conexiones cifradas, contraseñas con hash, separación de datos entre negocios y control de acceso por rol. Ningún sistema es infalible; si ocurriera una vulneración que afecte tus derechos, te avisaremos.',
      ],
    },
    {
      h: 'Almacenamiento en tu navegador',
      p: ['Este sitio no usa cookies de rastreo. Lo que guarda en tu navegador se explica en la Política de cookies.'],
    },
    {
      h: 'Cambios a este aviso',
      p: ['Si cambiamos este aviso, publicaremos la nueva versión en esta página con su fecha de actualización.'],
    },
  ],
};

export const terminos: LegalDoc = {
  title: 'Términos de uso',
  lede: `Las reglas para usar este sitio y el servicio de ${E.marca}. Al contratar o usar el servicio aceptas estos términos.`,
  sections: [
    {
      h: 'El servicio',
      p: [
        `${E.marca} ofrece, por suscripción, software para negocios: punto de venta, inventario, agenda, clientes, reportes y plantillas para tu negocio y tus clientes, en web, escritorio y teléfono. Las plantillas de este sitio son demostraciones con datos de ejemplo.`,
      ],
    },
    {
      h: 'Cuenta',
      list: [
        'Debes ser mayor de edad y tener facultades para contratar a nombre del negocio.',
        'Los datos que nos des deben ser verdaderos y estar al día.',
        'Eres responsable de las cuentas de tu personal, de sus contraseñas y PIN, y de los dispositivos que actives.',
      ],
    },
    {
      h: 'Planes, precios y pagos',
      list: [
        'Los precios se muestran en pesos mexicanos; el IVA se indica aparte.',
        'El total lo calcula nuestro servidor y el cobro lo procesa Mercado Pago. El negocio se activa cuando el pago queda aprobado.',
        'El plan se paga por periodo, mensual o anual, por adelantado. El anual lleva el descuento que se muestra al cotizar.',
        'Podemos cambiar los precios con aviso previo; el cambio aplica desde el siguiente periodo.',
      ],
    },
    {
      h: 'Cancelación',
      p: [
        `Puedes cancelar cuando quieras escribiendo a ${E.correo}. El servicio sigue activo hasta que termine el periodo pagado y no se hacen reembolsos proporcionales, salvo que la ley lo exija o que no hayamos podido prestar el servicio por causas atribuibles a nosotros.`,
      ],
    },
    {
      h: 'Tu información',
      p: [
        'Los datos que captures en el servicio son tuyos. Nos das permiso de tratarlos solo para prestar el servicio, como se explica en el Aviso de privacidad. Puedes pedir una copia antes de cancelar.',
      ],
    },
    {
      h: 'Uso permitido',
      p: ['No está permitido:'],
      list: [
        'Usar el servicio para actividades ilegales o para tratar datos de terceros sin su consentimiento.',
        'Intentar acceder a datos de otros negocios, saltar controles de seguridad o de licencia, o probar vulnerabilidades sin autorización por escrito.',
        'Revender, copiar o hacer ingeniería inversa del software.',
        'Saturar el servicio con peticiones automatizadas.',
      ],
    },
    {
      h: 'Disponibilidad y soporte',
      p: [
        'Trabajamos para que el servicio esté disponible y respaldado, y el punto de venta puede seguir operando sin conexión y sincronizar después. Aun así, no garantizamos un servicio sin interrupciones: puede haber mantenimientos y fallas de terceros, como internet o proveedores de pago.',
      ],
    },
    {
      h: 'Responsabilidad',
      p: [
        'El servicio se ofrece tal cual. En la medida que la ley lo permita, nuestra responsabilidad total frente a ti se limita a lo que hayas pagado en los últimos tres meses. No respondemos por pérdidas indirectas ni por decisiones tomadas con base en reportes del sistema. Revisa tus cortes y tus obligaciones fiscales.',
      ],
    },
    {
      h: 'Propiedad intelectual',
      p: [`El software, la marca ${E.marca}, las plantillas y su diseño son de ${E.razonSocial}. La suscripción te da una licencia de uso, no exclusiva e intransferible, mientras esté vigente.`],
    },
    {
      h: 'Suspensión',
      p: ['Podemos suspender una cuenta por falta de pago o por violar estos términos. Si es posible, te avisaremos antes y te daremos oportunidad de corregirlo.'],
    },
    {
      h: 'Cambios y ley aplicable',
      p: [
        'Podemos actualizar estos términos; publicaremos la versión nueva con su fecha y, si el cambio es importante, te avisaremos por correo.',
        `Se rigen por las leyes de los Estados Unidos Mexicanos. Para cualquier controversia, las partes se someten a los tribunales competentes de ${E.ciudadJurisdiccion}, sin perjuicio de los derechos que te otorgue la Ley Federal de Protección al Consumidor.`,
      ],
    },
  ],
};

export const cookies: LegalDoc = {
  title: 'Política de cookies',
  lede: 'Qué guarda este sitio en tu navegador y para qué. Resumen: no usamos cookies de rastreo ni de publicidad.',
  sections: [
    {
      h: 'Qué usamos',
      p: [
        'Este sitio no crea cookies. Usa el almacenamiento local de tu navegador, que funciona parecido y nunca sale de tu equipo, solo para lo siguiente:',
      ],
      list: [
        'Tema claro u oscuro (omniserv-galeria-tema): recuerda tu elección. Se queda hasta que la borres.',
        'Personalización de plantillas: el logo, los colores y los textos que pruebas en las plantillas de ejemplo. Se queda hasta que la borres.',
        'Avance del pago (omniserv.billing.claim): permite retomar la activación al volver de Mercado Pago. Se borra al cerrar la pestaña.',
        'Este aviso (omniserv-aviso-cookies): recuerda que ya lo leíste.',
      ],
    },
    {
      h: 'Terceros',
      list: [
        'Google Fonts: las tipografías se descargan de los servidores de Google, que reciben tu dirección IP y los datos de tu navegador.',
        'Mercado Pago: al pagar sales a su sitio, que usa sus propias cookies según su política de privacidad.',
      ],
    },
    {
      h: 'Cómo borrarlo',
      p: [
        'Puedes borrar estos datos desde la configuración de tu navegador (datos del sitio o almacenamiento). El sitio sigue funcionando; solo olvidará tu tema y tus pruebas.',
      ],
    },
    {
      h: 'Si esto cambia',
      p: ['Si en el futuro agregamos analítica u otras herramientas que no sean necesarias, te pediremos permiso antes de activarlas y actualizaremos esta página.'],
    },
  ],
};
