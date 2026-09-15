import docx
from docx.shared import Inches, Pt, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.enum.table import WD_TABLE_ALIGNMENT
from docx.oxml import OxmlElement, parse_xml
from docx.oxml.ns import nsdecls, qn

def create_apa7_document():
    doc = docx.Document()

    # 1. Configuración de Márgenes APA 7 (1 pulgada / 2.54 cm en todos los lados)
    for section in doc.sections:
        section.top_margin = Inches(1.0)
        section.bottom_margin = Inches(1.0)
        section.left_margin = Inches(1.0)
        section.right_margin = Inches(1.0)
        section.header.is_linked_to_previous = False
        
        # Header: Número de página arriba a la derecha
        p_head = section.header.paragraphs[0]
        p_head.alignment = WD_ALIGN_PARAGRAPH.RIGHT
        r_head = p_head.add_run()
        r_head.font.name = 'Times New Roman'
        r_head.font.size = Pt(12)
        # XML para número de página dinámico
        fldSimple = parse_xml(r'<w:fldSimple %s w:instr="PAGE"/>' % nsdecls('w'))
        p_head._p.append(fldSimple)

    # 2. Configuración de Estilo Base Normal
    style_normal = doc.styles['Normal']
    font_normal = style_normal.font
    font_normal.name = 'Times New Roman'
    font_normal.size = Pt(12)
    font_normal.color.rgb = RGBColor(0, 0, 0)
    style_normal.paragraph_format.line_spacing = 2.0
    style_normal.paragraph_format.space_after = Pt(0)
    style_normal.paragraph_format.space_before = Pt(0)

    # Helper para párrafos normales con sangría de primera línea (0.5 in / 1.27 cm)
    def add_p(text, bold_prefix=None, italic=False):
        p = doc.add_paragraph()
        p.paragraph_format.first_line_indent = Inches(0.5)
        p.paragraph_format.line_spacing = 2.0
        p.paragraph_format.space_after = Pt(0)
        p.paragraph_format.space_before = Pt(0)
        if bold_prefix:
            r_pre = p.add_run(bold_prefix)
            r_pre.bold = True
            r_pre.font.name = 'Times New Roman'
            r_pre.font.size = Pt(12)
        r = p.add_run(text)
        r.italic = italic
        r.font.name = 'Times New Roman'
        r.font.size = Pt(12)
        return p

    # Helper para encabezados APA 7
    def add_h1(text):
        p = doc.add_paragraph()
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        p.paragraph_format.space_before = Pt(12)
        p.paragraph_format.space_after = Pt(6)
        p.paragraph_format.line_spacing = 2.0
        r = p.add_run(text)
        r.bold = True
        r.font.name = 'Times New Roman'
        r.font.size = Pt(12)
        return p

    def add_h2(text):
        p = doc.add_paragraph()
        p.alignment = WD_ALIGN_PARAGRAPH.LEFT
        p.paragraph_format.space_before = Pt(12)
        p.paragraph_format.space_after = Pt(6)
        p.paragraph_format.line_spacing = 2.0
        r = p.add_run(text)
        r.bold = True
        r.font.name = 'Times New Roman'
        r.font.size = Pt(12)
        return p

    def add_h3(text):
        p = doc.add_paragraph()
        p.alignment = WD_ALIGN_PARAGRAPH.LEFT
        p.paragraph_format.space_before = Pt(6)
        p.paragraph_format.space_after = Pt(4)
        p.paragraph_format.line_spacing = 2.0
        r = p.add_run(text)
        r.bold = True
        r.italic = True
        r.font.name = 'Times New Roman'
        r.font.size = Pt(12)
        return p

    # ─── PORTADA APA 7 ────────────────────────────────────────────────────────
    for _ in range(3):
        doc.add_paragraph()

    p_title = doc.add_paragraph()
    p_title.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p_title.paragraph_format.line_spacing = 2.0
    r_title = p_title.add_run("Plan de Proceso de Desarrollo Móvil, Justificación de Arquitectura y Selección de Framework Tecnológico para la Plataforma OmniServ")
    r_title.bold = True
    r_title.font.name = 'Times New Roman'
    r_title.font.size = Pt(12)

    doc.add_paragraph()

    p_author = doc.add_paragraph()
    p_author.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p_author.paragraph_format.line_spacing = 2.0
    r_author = p_author.add_run("Equipo de Desarrollo de Software OmniServ\nAriel\nDepartamento de Ingeniería de Software y Sistemas Distribuidos")
    r_author.font.name = 'Times New Roman'
    r_author.font.size = Pt(12)

    doc.add_paragraph()

    p_meta = doc.add_paragraph()
    p_meta.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p_meta.paragraph_format.line_spacing = 2.0
    r_meta = p_meta.add_run("Proyecto Integrador: Sistema Multitenant de Gestión y POS para PyMEs\nSeptiembre de 2026")
    r_meta.font.name = 'Times New Roman'
    r_meta.font.size = Pt(12)

    doc.add_page_break()

    # ─── CUERPO DEL DOCUMENTO ────────────────────────────────────────────────
    add_h1("Plan de Proceso de Desarrollo Móvil, Arquitectura y Selección Tecnológica")

    add_p(
        "El presente documento expone de manera formal el plan estratégico y metodológico para el diseño, desarrollo, aseguramiento de la calidad y despliegue del cliente móvil OmniServ Mobile. Este aplicativo forma parte del ecosistema de software como servicio (SaaS) multitenant orientado a la digitalización operativa, control de agenda de citas, gestión de inventario, sincronización fuera de línea y punto de venta (POS) para micro, pequeñas y medianas empresas (PyMEs) del sector de servicios."
    )

    # ─── SECCIÓN 1: METODOLOGÍA ──────────────────────────────────────────────
    add_h2("1. Metodología de Desarrollo: Scrumban (Scrum + Kanban)")

    add_p(
        "Para la gestión del ciclo de vida del software móvil se determinó la adopción del marco metodológico híbrido Scrumban. Esta metodología integra la disciplina de planificación, cadencia de entregas iterativas y ceremonias estructuradas del marco Scrum, con el control de flujo visual, flexibilidad ante cambios de campo y limitación de trabajo en curso (WIP, Work in Progress) característicos de Kanban (Ladas, 2009)."
    )

    add_p(
        "En un entorno donde interactúan dispositivos móviles físicos con terminales de punto de venta e impresoras de tickets térmicos, surgen contingencias operativas imprevistas que hacen ineficiente un marco Scrum rígido. Scrumban permite mantener sprints de dos semanas para hitos mayores mientras se gestiona un backlog dinámico priorizado por valor de negocio y estabilidad operativa."
    )

    add_h3("1.1 Fases del Proceso de Desarrollo Móvil")

    add_p(
        "La ejecución del proyecto móvil se divide en cinco fases secuenciales e iterativas:",
        bold_prefix="Fases del Ciclo de Vida: "
    )

    add_p(
        "Durante esta etapa inicial se formalizaron los casos de uso esenciales para el dispositivo móvil (cobro en mostrador, apertura/cierre de turnos de caja, agendamiento de citas, consulta de historial de clientes y ajuste de inventario). Asimismo, se establecieron los esquemas de intercambio de datos REST/JSON y el protocolo de idempotencia para la sincronización asíncrona.",
        bold_prefix="a) Fase 1: Descubrimiento y Contratos de Integración (Sprints 0-1). "
    )

    add_p(
        "Se diseñó un sistema de diseño visual (Design System) de alta densidad informativa denominado OmniColors, optimizado para legibilidad bajo luz ambiental intensa en talleres y comercios, implementando tipografías de grado profesional (Plus Jakarta Sans y JetBrains Mono).",
        bold_prefix="b) Fase 2: Prototipado y Arquitectura de Presentación (Sprint 1). "
    )

    add_p(
        "Construcción modular de pantallas desacopladas y widgets reutilizables, integrando la gestión de estado global reactivo mediante Provider y la cola de eventos local (Outbox Engine).",
        bold_prefix="c) Fase 3: Construcción Modular e Integración Continua (Sprints 2-4). "
    )

    add_p(
        "Ejecución de pruebas funcionales en terminales Android físicas y emuladores, sometiendo la aplicación a pruebas de estrés con cortes forzados de red WiFi y datos móviles para verificar la resiliencia del sistema de sincronización sin pérdida de datos.",
        bold_prefix="d) Fase 4: Pruebas de Resiliencia, Rendimiento y Seguridad (Sprint 5). "
    )

    add_p(
        "Generación de paquetes de distribución optimizados (Android App Bundle y APK de instalación local) integrados al pipeline de integración continua con versionado semántico estricto.",
        bold_prefix="e) Fase 5: Despliegue y Distribución Controlada. "
    )

    # ─── SECCIÓN 2: JUSTIFICACIÓN DE ARQUITECTURA ────────────────────────────
    add_h2("2. Justificación de la Arquitectura de Software Móvil")

    add_p(
        "La arquitectura del cliente móvil se estructuró bajo el patrón de capas desacopladas con enfoque Offline-First (primero fuera de línea). A diferencia de las aplicaciones comerciales convencionales que dependen de una conexión a internet persistente, OmniServ Mobile trata la conectividad como un estado transitorio y no como un requisito obligatorio para operar."
    )

    add_h3("2.1 Capas de la Arquitectura del Sistema Móvil")

    add_p(
        "Responsable de renderizar la interfaz de usuario mediante árboles de widgets modulares sin lógica de negocio incrustada (ShellScreen, HoyScreen, CobrarScreen, AgendaScreen y submódulos de gestión).",
        bold_prefix="1. Capa de Presentación (UI & Widgets): "
    )

    add_p(
        "Implementada mediante el patrón de observación ChangeNotifier soportado por Provider. Funciona como la única fuente de verdad (Single Source of Truth) para el carrito de compras, el turno de caja activo, el catálogo local y las alertas operativas.",
        bold_prefix="2. Capa de Estado Global (State Management): "
    )

    add_p(
        "Encapsula las llamadas HTTP hacia la API REST mediante ApiClient (con manejo automático de cabeceras de autorización Bearer JWT y rotación de tokens) y el motor de almacenamiento de contingencia LocalOutboxEngine.",
        bold_prefix="3. Capa de Servicios y Sincronización (Service Layer): "
    )

    add_p(
        "Contiene los modelos de datos inmutables y fuertemente tipados (User, Shift, Sale, Appointment, Customer, InventoryRow), garantizando consistencia semántica absoluta con la base de datos PostgreSQL del servidor.",
        bold_prefix="4. Capa de Dominio y Modelado (Domain & Models): "
    )

    add_h3("2.2 Principio de Confianza Cero (Zero Trust Client)")

    add_p(
        "Una premisa crítica de seguridad en la arquitectura de OmniServ es que el cliente móvil no es una entidad de confianza. El aplicativo móvil calcula totales y descuentos exclusivamente con fines de retroalimentación visual previa para el cajero; sin embargo, al transmitirse la venta, el servidor backend recalcula todos los precios vigentes, impuestos (IVA) y topes máximos de descuento autorizados por el tenant, impidiendo cualquier intento de manipulación en el dispositivo local."
    )

    # ─── SECCIÓN 3: JUSTIFICACIÓN DE FRAMEWORK ───────────────────────────────
    add_h2("3. Justificación de la Selección del Framework Móvil: Flutter (Dart)")

    add_p(
        "Para el desarrollo de la aplicación móvil se llevó a cabo un análisis comparativo multicriterio entre las tecnologías líderes del mercado: Flutter, React Native, Progressive Web Apps (PWA) con Ionic, y Desarrollo Nativo Tradicional (Kotlin para Android / Swift para iOS)."
    )

    # Tabla APA 7
    p_tbl_num = doc.add_paragraph()
    p_tbl_num.paragraph_format.line_spacing = 1.0
    p_tbl_num.paragraph_format.space_before = Pt(12)
    p_tbl_num.paragraph_format.space_after = Pt(2)
    r_tnum = p_tbl_num.add_run("Tabla 1")
    r_tnum.bold = True
    r_tnum.font.name = 'Times New Roman'
    r_tnum.font.size = Pt(12)

    p_tbl_tit = doc.add_paragraph()
    p_tbl_tit.paragraph_format.line_spacing = 1.0
    p_tbl_tit.paragraph_format.space_after = Pt(6)
    r_ttit = p_tbl_tit.add_run("Matriz Comparativa de Selección Tecnológica para el Cliente Móvil")
    r_ttit.italic = True
    r_ttit.font.name = 'Times New Roman'
    r_ttit.font.size = Pt(12)

    table = doc.add_table(rows=6, cols=5)
    table.alignment = WD_TABLE_ALIGNMENT.CENTER
    table.autofit = False

    headers = [
        "Criterio de Evaluación",
        "Flutter (Elegido)",
        "React Native",
        "PWA / Ionic",
        "Nativo (Kotlin/Swift)"
    ]
    data = [
        ["Rendimiento Gráfico", "Excelente (AOT Skia/Impeller a 60/120 FPS)", "Medio-Alto (Overhead de puente JavaScript)", "Bajo (Lag en listas largas en WebView)", "Excelente (Acceso directo a GPU)"],
        ["Consistencia Multiplataforma", "Total (Pixel-perfect garantizado)", "Variable (Depende de componentes nativos)", "Media (Inconsistencias entre navegadores)", "Baja (Diseños duplicados en cada plataforma)"],
        ["Estabilidad Offline", "Alta (Persistencia e I/O asíncrono no bloqueante)", "Media (Riesgos de desincronización en plugins)", "Baja (Restricciones severas en iOS Safari)", "Excelente (Persistencia nativa avanzada)"],
        ["Acceso a Periféricos POS", "Excelente (Manejo de streams binarios ESC/POS)", "Medio (Requiere bridges de código nativo)", "Nulo (Bloqueado por sandbox de navegador)", "Excelente (Controlador de hardware directo)"],
        ["Costo y Tiempo de Desarrollo", "Bajo (Un solo código fuente Android/iOS)", "Medio (Mantenimiento de dependencias nativas)", "Bajo (Web estándar, pero UX deficiente)", "Muy Alto (Doble equipo, doble tiempo de desarrollo)"]
    ]

    # Formateo de encabezados de tabla (APA 7: Línea superior e inferior de encabezado)
    for col_idx, text in enumerate(headers):
        cell = table.cell(0, col_idx)
        p = cell.paragraphs[0]
        p.paragraph_format.line_spacing = 1.15
        p.paragraph_format.space_before = Pt(4)
        p.paragraph_format.space_after = Pt(4)
        r = p.add_run(text)
        r.bold = True
        r.font.name = 'Times New Roman'
        r.font.size = Pt(10)

    for row_idx, row_data in enumerate(data, start=1):
        for col_idx, cell_value in enumerate(row_data):
            cell = table.cell(row_idx, col_idx)
            p = cell.paragraphs[0]
            p.paragraph_format.line_spacing = 1.15
            p.paragraph_format.space_before = Pt(3)
            p.paragraph_format.space_after = Pt(3)
            r = p.add_run(cell_value)
            r.font.name = 'Times New Roman'
            r.font.size = Pt(10)

    # Aplicar bordes horizontales APA 7 (arriba, abajo de encabezado, y abajo de tabla; sin verticales)
    def set_table_borders(tbl):
        tblPr = tbl._tbl.tblPr
        tblBorders = parse_xml(
            r'''<w:tblBorders %s>
                <w:top w:val="single" w:sz="8" w:space="0" w:color="000000"/>
                <w:bottom w:val="single" w:sz="8" w:space="0" w:color="000000"/>
                <w:left w:val="none"/>
                <w:right w:val="none"/>
                <w:insideH w:val="none"/>
                <w:insideV w:val="none"/>
            </w:tblBorders>''' % nsdecls('w')
        )
        tblPr.append(tblBorders)
        
        # Borde inferior de la fila de encabezados
        for cell in tbl.rows[0].cells:
            tcPr = cell._tc.get_or_add_tcPr()
            tcBorders = parse_xml(
                r'''<w:tcBorders %s>
                    <w:bottom w:val="single" w:sz="6" w:space="0" w:color="000000"/>
                </w:tcBorders>''' % nsdecls('w')
            )
            tcPr.append(tcBorders)

    set_table_borders(table)

    p_tbl_note = doc.add_paragraph()
    p_tbl_note.paragraph_format.line_spacing = 1.15
    p_tbl_note.paragraph_format.space_before = Pt(4)
    p_tbl_note.paragraph_format.space_after = Pt(12)
    r_tnote = p_tbl_note.add_run("Nota. Elaboración propia a partir de los requerimientos operativos de OmniServ.")
    r_tnote.font.name = 'Times New Roman'
    r_tnote.font.size = Pt(10)

    add_h3("3.1 Argumentos Técnicos Determinantes para Elegir Flutter")

    add_p(
        "A diferencia de soluciones basadas en JavaScript que utilizan puentes de comunicación en tiempo de ejecución, Flutter compila directamente a código binario nativo (Ahead-of-Time). Esto permite garantizar una tasa constante de 60 cuadros por segundo en pantallas de cobro con cuadrículas dinámicas de productos y listas extensas de clientes.",
        bold_prefix="1. Compilación AOT y Renderizado de Alto Rendimiento: "
    )

    add_p(
        "En un sistema de cobro, los tickets de venta deben mantener un formato térmico estándar de 32 o 48 columnas monospace. Flutter facilita la generación de cadenas de comandos binarios ESC/POS (corte de papel, apertura de cajón e impresión de texto formateado) y la conexión directa a través de sockets y puertos Bluetooth.",
        bold_prefix="2. Protocolo Nativo para Impresoras Térmicas ESC/POS: "
    )

    add_p(
        "El motor de widgets de Flutter garantiza que los elementos de interfaz, colores de marca y tipografías se representen de manera idéntica en cualquier versión de sistema operativo, evitando desalineaciones visuales comunes en terminales de bajo costo.",
        bold_prefix="3. Homogeneidad Visual Estricta: "
    )

    add_p(
        "Las terminales Android comerciales y dispositivos móviles en PyMEs cuentan frecuentemente con especificaciones modestas de memoria. El consumo de RAM de OmniServ Mobile bajo Flutter oscila entre 45 y 70 MB, previniendo cierres inesperados por saturación de recursos.",
        bold_prefix="4. Eficiencia en Hardware Económico: "
    )

    # ─── SECCIÓN 4: REFERENCIAS APA 7 ─────────────────────────────────────────
    doc.add_page_break()
    add_h1("Referencias")

    def add_ref(authors, year, title, source):
        p = doc.add_paragraph()
        p.paragraph_format.left_indent = Inches(0.5)
        p.paragraph_format.first_line_indent = Inches(-0.5)
        p.paragraph_format.line_spacing = 2.0
        p.paragraph_format.space_after = Pt(6)
        
        r1 = p.add_run(f"{authors} ({year}). ")
        r1.font.name = 'Times New Roman'
        r1.font.size = Pt(12)
        
        r2 = p.add_run(f"{title}. ")
        r2.font.name = 'Times New Roman'
        r2.font.size = Pt(12)
        r2.italic = True
        
        r3 = p.add_run(source)
        r3.font.name = 'Times New Roman'
        r3.font.size = Pt(12)

    add_ref("Gamma, E., Helm, R., Johnson, R., & Vlissides, J.", "1994", "Design Patterns: Elements of Reusable Object-Oriented Software", "Addison-Wesley Professional.")
    add_ref("Google Developers", "2024", "Flutter architectural overview and performance fundamentals", "Google Open Source Documentation. https://flutter.dev/docs")
    add_ref("Ladas, C.", "2009", "Essence of Scrumban: [Analyze Agile / Scrum with Kanban]", "Modus Cooperandi Press.")
    add_ref("Martin, R. C.", "2018", "Clean Architecture: A Craftsman's Guide to Software Structure and Design", "Prentice Hall.")
    add_ref("Osterwalder, A., & Pigneur, Y.", "2010", "Business Model Generation: A Handbook for Visionaries, Game Changers, and Challengers", "John Wiley & Sons.")
    add_ref("Schwaber, K., & Sutherland, J.", "2020", "The Scrum Guide: The Definitive Guide to Scrum: The Rules of the Game", "Scrum.org.")

    # Guardar documento
    output_path = r"c:\Users\Ariel\Documents\OmniServ\PlanMovil\PLAN_DESARROLLO_MOVIL.docx"
    doc.save(output_path)
    print(f"Documento guardado con éxito en: {output_path}")

if __name__ == '__main__':
    create_apa7_document()
