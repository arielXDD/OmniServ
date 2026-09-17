import os
import docx
from docx import Document
from docx.shared import Inches, Pt, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.enum.table import WD_TABLE_ALIGNMENT, WD_ALIGN_VERTICAL
from docx.oxml import OxmlElement, parse_xml
from docx.oxml.ns import qn, nsdecls

def set_cell_margins(cell, top=120, bottom=120, left=150, right=150):
    tcPr = cell._element.get_or_add_tcPr()
    tcMar = OxmlElement('w:tcMar')
    for m, val in [('top', top), ('bottom', bottom), ('left', left), ('right', right)]:
        node = OxmlElement(f'w:{m}')
        node.set(qn('w:w'), str(val))
        node.set(qn('w:type'), 'dxa')
        tcMar.append(node)
    tcPr.append(tcMar)

def apply_apa_table_borders(table):
    tblPr = table._element.xpath('w:tblPr')
    if tblPr:
        for child in tblPr[0].findall(qn('w:tblBorders')):
            tblPr[0].remove(child)
    
    borders = parse_xml(
        f'<w:tblBorders {nsdecls("w")}>\n'
        f'  <w:top w:val="single" w:sz="12" w:space="0" w:color="000000"/>\n'
        f'  <w:bottom w:val="single" w:sz="12" w:space="0" w:color="000000"/>\n'
        f'  <w:insideH w:val="none"/>\n'
        f'  <w:insideV w:val="none"/>\n'
        f'  <w:left w:val="none"/>\n'
        f'  <w:right w:val="none"/>\n'
        f'</w:tblBorders>'
    )
    tblPr[0].append(borders)
    
    # Border under header row
    if len(table.rows) > 0:
        for cell in table.rows[0].cells:
            tcPr = cell._element.get_or_add_tcPr()
            tcBorders = parse_xml(
                f'<w:tcBorders {nsdecls("w")}>\n'
                f'  <w:bottom w:val="single" w:sz="8" w:space="0" w:color="000000"/>\n'
                f'</w:tcBorders>'
            )
            tcPr.append(tcBorders)

def add_header_footer_apa(doc):
    for section in doc.sections:
        section.top_margin = Inches(1.0)
        section.bottom_margin = Inches(1.0)
        section.left_margin = Inches(1.0)
        section.right_margin = Inches(1.0)
        
        # Header with right-aligned page number
        header = section.header
        hp = header.paragraphs[0]
        hp.alignment = WD_ALIGN_PARAGRAPH.RIGHT
        hrun = hp.add_run()
        hrun.font.name = 'Times New Roman'
        hrun.font.size = Pt(12)
        fldSimple = OxmlElement('w:fldSimple')
        fldSimple.set(qn('w:instr'), 'PAGE')
        hrun._r.append(fldSimple)

def apply_apa_body_style(p, indent=True):
    p.paragraph_format.line_spacing = 2.0
    p.paragraph_format.space_before = Pt(0)
    p.paragraph_format.space_after = Pt(0)
    if indent:
        p.paragraph_format.first_line_indent = Inches(0.5)
    else:
        p.paragraph_format.first_line_indent = Inches(0)
    for run in p.runs:
        run.font.name = 'Times New Roman'
        run.font.size = Pt(12)
        run.font.color.rgb = RGBColor(0, 0, 0)

def add_apa_heading(doc, text, level):
    p = doc.add_paragraph()
    p.paragraph_format.line_spacing = 2.0
    p.paragraph_format.space_before = Pt(12)
    p.paragraph_format.space_after = Pt(0)
    run = p.add_run(text)
    run.font.name = 'Times New Roman'
    run.font.size = Pt(12)
    run.font.color.rgb = RGBColor(0, 0, 0)
    
    if level == 1:
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        run.bold = True
    elif level == 2:
        p.alignment = WD_ALIGN_PARAGRAPH.LEFT
        run.bold = True
    elif level == 3:
        p.alignment = WD_ALIGN_PARAGRAPH.LEFT
        run.bold = True
        run.italic = True
    elif level == 4:
        p.alignment = WD_ALIGN_PARAGRAPH.LEFT
        p.paragraph_format.first_line_indent = Inches(0.5)
        run.bold = True
    return p

def create_formal_plan_doc(output_path):
    doc = Document()
    add_header_footer_apa(doc)
    
    # ------------------ PORTADA FORMAL APA 7 ------------------
    for _ in range(4):
        p_blank = doc.add_paragraph()
        p_blank.paragraph_format.line_spacing = 2.0
        
    p_title = doc.add_paragraph()
    p_title.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p_title.paragraph_format.line_spacing = 2.0
    r = p_title.add_run("Plan Integral del Proceso de Desarrollo, Arquitectura, Requerimientos y Aseguramiento de Calidad para la Aplicación Móvil OmniServ POS")
    r.bold = True
    r.font.name = 'Times New Roman'
    r.font.size = Pt(12)
    
    for _ in range(3):
        p_blank = doc.add_paragraph()
        p_blank.paragraph_format.line_spacing = 2.0
        
    meta = [
        "Ariel Miranda & OmniDev Core Team",
        "Departamento de Ingeniería de Software y Tecnologías Móviles",
        "Proyecto de Desarrollo de Aplicación Móvil: OmniServ POS & Mobile Ops",
        "Ing. Ariel Miranda (Líder de Proyecto / Arquitecto de Software)",
        "Septiembre 17, 2026"
    ]
    for m in meta:
        pm = doc.add_paragraph()
        pm.alignment = WD_ALIGN_PARAGRAPH.CENTER
        pm.paragraph_format.line_spacing = 2.0
        pm.paragraph_format.space_before = Pt(0)
        pm.paragraph_format.space_after = Pt(0)
        rm = pm.add_run(m)
        rm.font.name = 'Times New Roman'
        rm.font.size = Pt(12)
        
    doc.add_page_break()
    
    # ------------------ 1. PLANTEAMIENTO DEL PROBLEMA ------------------
    add_apa_heading(doc, "Planteamiento del Problema", level=1)
    
    p = doc.add_paragraph()
    p.add_run("En la dinámica contemporánea de los sectores de gastronomía, hostelería y comercio minorista (retail), la continuidad operativa, la agilidad en la atención y la precisión en el registro transaccional constituyen factores determinantes para la rentabilidad de las empresas y la satisfacción del consumidor. Tradicionalmente, los establecimientos comerciales han dependido de sistemas de Punto de Venta (POS) basados en computadoras de escritorio fijas, terminales dedicadas con altos costos de licenciamiento o aplicaciones web dependientes de una conexión ininterrumpida a Internet.")
    apply_apa_body_style(p)
    
    p = doc.add_paragraph()
    p.add_run("A partir del análisis de campo realizado en micro, pequeñas y medianas empresas, se han identificado problemáticas operativas críticas que impactan negativamente la productividad diaria:")
    apply_apa_body_style(p)
    
    bullets = [
        ("Vulnerabilidad a fallas de conectividad: ", "Las interrupciones frecuentes del servicio de Internet o la inestabilidad de redes inalámbricas locales paralizan la emisión de tickets, comandas y cobros, originando pérdida directa de ventas y extensas colas de espera."),
        ("Falta de movilidad en el servicio: ", "El personal de atención debe desplazarse continuamente hacia estaciones fijas para registrar pedidos, lo que incrementa los tiempos de servicio en más de un 40% respecto a la atención a pie de mesa o mostrador dinámico."),
        ("Desincronización de inventario y multi-sucursal: ", "La carencia de mecanismos de sincronización en tiempo real y offline entre múltiples terminales ocasiona sobreventa (stockouts) y discrepancias en las existencias físicas."),
        ("Complejidad de integración de hardware: ", "Dificultad técnica para enlazar periféricos comerciales de bajo costo, tales como impresoras térmicas de tickets (ESC/POS) vía Bluetooth, USB OTG o Ethernet, lectores de códigos de barras y cajones de dinero."),
        ("Riesgos de seguridad en esquemas multi-tenant: ", "La ausencia de aislamiento estricto de datos entre empresas clientes y la posibilidad de manipulación de importes desde el cliente móvil comprometen la integridad del negocio.")
    ]
    for b_title, b_desc in bullets:
        pb = doc.add_paragraph()
        pb.paragraph_format.line_spacing = 2.0
        pb.paragraph_format.first_line_indent = Inches(0.5)
        r1 = pb.add_run("• " + b_title)
        r1.bold = True
        r1.font.name = 'Times New Roman'
        r1.font.size = Pt(12)
        r2 = pb.add_run(b_desc)
        r2.font.name = 'Times New Roman'
        r2.font.size = Pt(12)
        
    # ------------------ 2. OBJETIVOS ------------------
    add_apa_heading(doc, "Objetivos del Proyecto", level=1)
    
    add_apa_heading(doc, "Objetivo General", level=2)
    p = doc.add_paragraph()
    p.add_run("Diseñar, desarrollar e implementar una aplicación móvil multiplataforma de alto rendimiento y grado de producción para el ecosistema OmniServ, que opere como un Punto de Venta móvil inteligente (mPOS) y centro de gestión de operaciones, dotada de capacidades Offline-First con sincronización bidireccional automática, soporte universal para impresoras térmicas ESC/POS y aislamiento de datos multi-tenant respaldado por un backend seguro.")
    apply_apa_body_style(p)
    
    add_apa_heading(doc, "Objetivos Específicos", level=2)
    obj_specs = [
        "Implementar una arquitectura móvil Offline-First con un motor local de cola de salida (Local Outbox Queue) que garantice la captura continua de ventas y comandas en ausencia total de red.",
        "Construir una interfaz de usuario fluida con una tasa de renderizado constante de 60 a 120 fotogramas por segundo (FPS) en Flutter, reduciendo el tiempo promedio de cobro a menos de 15 segundos.",
        "Integrar un subsistema modular de generación de comandos binarios ESC/POS para la impresión autónoma de recibos de venta y comandas mediante Bluetooth BLE/Classic, USB y TCP/IP.",
        "Garantizar la seguridad e integridad transaccional mediante autenticación JWT, almacenamiento local cifrado y el principio de recálculo y validación Zero-Trust en el servidor Go.",
        "Establecer un proceso de desarrollo ágil basado en la metodología Scrumban, con esquemas formales de pruebas automatizadas y despliegue continuo (CI/CD)."
    ]
    for obj in obj_specs:
        pb = doc.add_paragraph()
        pb.paragraph_format.line_spacing = 2.0
        pb.paragraph_format.first_line_indent = Inches(0.5)
        r = pb.add_run("1. " + obj if obj == obj_specs[0] else f"{obj_specs.index(obj)+1}. " + obj)
        r.font.name = 'Times New Roman'
        r.font.size = Pt(12)
        
    # ------------------ 3. DEFINICIÓN DE REQUERIMIENTOS ------------------
    add_apa_heading(doc, "Definición de Requerimientos del Sistema", level=1)
    
    add_apa_heading(doc, "Requerimientos Funcionales", level=2)
    p = doc.add_paragraph()
    p.add_run("A continuación se especifican los requerimientos funcionales prioritarios que definen el comportamiento interactivo y las capacidades operativas de la aplicación móvil OmniServ:")
    apply_apa_body_style(p)
    
    # Tabla RF (Tabla 1)
    p_t1 = doc.add_paragraph()
    p_t1.paragraph_format.line_spacing = 2.0
    r_t1_lbl = p_t1.add_run("Tabla 1\n")
    r_t1_lbl.bold = True
    r_t1_lbl.font.name = 'Times New Roman'
    r_t1_lbl.font.size = Pt(12)
    r_t1_tit = p_t1.add_run("Especificación de Requerimientos Funcionales de la Aplicación Móvil OmniServ")
    r_t1_tit.italic = True
    r_t1_tit.font.name = 'Times New Roman'
    r_t1_tit.font.size = Pt(12)
    
    rf_data = [
        ("RF-01", "Autenticación y Multi-Tenant", "Inicio de sesión seguro mediante credenciales, obtención y rotación de token JWT, resolución del tenant_id y asignación de sucursal de trabajo."),
        ("RF-02", "Catálogo y Búsqueda", "Exploración de productos por categorías, búsqueda predictiva instantánea por nombre/código de barras y visualización de existencias."),
        ("RF-03", "Gestión de Carrito y Venta", "Adición instantánea de ítems, ajuste de cantidades, aplicación de descuentos porcentuales o fijos y desglose automático de impuestos."),
        ("RF-04", "Motor de Cobro Multimodal", "Procesamiento de pagos en efectivo con cálculo de cambio, tarjeta de débito/crédito, transferencias bancarias y cobros divididos/mixtos."),
        ("RF-05", "Operación Offline y Outbox", "Registro local ininterrumpido de transacciones con identificadores UUIDv7 y sincronización en segundo plano con el backend al reanudar conexión."),
        ("RF-06", "Impresión de Tickets ESC/POS", "Generación de secuencias de bytes binarios ESC/POS y envío a impresoras térmicas conectadas por Bluetooth, USB OTG o red Ethernet/Wi-Fi."),
        ("RF-07", "Corte de Caja (Arqueo X y Z)", "Control de apertura con fondo de caja, registro de entradas/retiros y generación de corte parcial (X) y cierre fiscal de turno (Z)."),
        ("RF-08", "Administración de Clientes", "Búsqueda, registro y vinculación rápida de clientes a las ventas para facturación, cuentas corrientes y programas de fidelidad."),
        ("RF-09", "Dashboard Operativo", "Visualización en tiempo real de ingresos acumulados, número de transacciones, ticket promedio y alertas de existencias críticas."),
        ("RF-10", "Historial y Reimpresión", "Consulta detallada de ventas anteriores con filtros por estado o fecha y reimpresión inmediata de comprobantes fiscales y recibos.")
    ]
    
    t_rf = doc.add_table(rows=1, cols=3)
    t_rf.alignment = WD_TABLE_ALIGNMENT.CENTER
    apply_apa_table_borders(t_rf)
    
    hdr_cells = t_rf.rows[0].cells
    hdr_cells[0].text = "Identificador"
    hdr_cells[1].text = "Requerimiento"
    hdr_cells[2].text = "Descripción Detallada"
    hdr_cells[0].width = Inches(1.2)
    hdr_cells[1].width = Inches(1.8)
    hdr_cells[2].width = Inches(3.5)
    for c in hdr_cells:
        p = c.paragraphs[0]
        p.alignment = WD_ALIGN_PARAGRAPH.LEFT
        p.paragraph_format.line_spacing = 1.0
        for run in p.runs:
            run.bold = True
            run.font.name = 'Times New Roman'
            run.font.size = Pt(10)
        set_cell_margins(c, top=80, bottom=80, left=100, right=100)
        
    for rf_id, rf_name, rf_desc in rf_data:
        row = t_rf.add_row()
        row.cells[0].text = rf_id
        row.cells[1].text = rf_name
        row.cells[2].text = rf_desc
        row.cells[0].width = Inches(1.2)
        row.cells[1].width = Inches(1.8)
        row.cells[2].width = Inches(3.5)
        for c in row.cells:
            p = c.paragraphs[0]
            p.alignment = WD_ALIGN_PARAGRAPH.LEFT
            p.paragraph_format.line_spacing = 1.15
            for run in p.runs:
                run.font.name = 'Times New Roman'
                run.font.size = Pt(9.5)
            set_cell_margins(c, top=60, bottom=60, left=100, right=100)
            
    doc.add_paragraph().paragraph_format.line_spacing = 2.0
    
    add_apa_heading(doc, "Requerimientos No Funcionales", level=2)
    rnf_items = [
        ("Rendimiento de Interfaz (RNF-01): ", "La aplicación debe sostener una tasa estable de 60 a 120 FPS sin bloqueos en el hilo principal de renderizado (UI Thread)."),
        ("Eficiencia de Recursos (RNF-02): ", "El consumo de memoria RAM no debe superar los 80 MB en reposo ni los 150 MB durante picos intensivos de transacciones."),
        ("Confiabilidad y Disponibilidad (RNF-03): ", "El 100% de las ventas iniciadas en modo offline deben persistirse localmente y sincronizarse sin pérdida de datos ni duplicación."),
        ("Seguridad y Criptografía (RNF-04): ", "Tránsito cifrado obligatorio bajo HTTPS / TLS 1.3 y resguardo de tokens en bóvedas criptográficas nativas (Android Keystore / iOS Keychain)."),
        ("Principio Zero-Trust (RNF-05): ", "El backend central en Go recalcula y valida exhaustivamente todos los precios, subtotales e impuestos antes de asentar la venta en base de datos."),
        ("Compatibilidad de Dispositivos (RNF-06): ", "Compatibilidad garantizada para dispositivos Android 8.0 (API 26) o superior e iOS 14.0 o superior en smartphones y tablets.")
    ]
    for rnf_t, rnf_d in rnf_items:
        pb = doc.add_paragraph()
        pb.paragraph_format.line_spacing = 2.0
        pb.paragraph_format.first_line_indent = Inches(0.5)
        r1 = pb.add_run("• " + rnf_t)
        r1.bold = True
        r1.font.name = 'Times New Roman'
        r1.font.size = Pt(12)
        r2 = pb.add_run(rnf_d)
        r2.font.name = 'Times New Roman'
        r2.font.size = Pt(12)
        
    # ------------------ 4. PLAN DEL PROCESO METODOLÓGICO ------------------
    add_apa_heading(doc, "Plan del Proceso de Desarrollo Móvil", level=1)
    
    add_apa_heading(doc, "Metodología Ágil Seleccionada: Scrumban", level=2)
    p = doc.add_paragraph()
    p.add_run("El desarrollo de la solución móvil OmniServ se rige bajo la metodología híbrida Scrumban (Ladas, 2009; Schwaber & Sutherland, 2020), que combina la estructura temporal predictiva de Scrum mediante Sprints iterativos de 2 semanas con la flexibilidad y control de flujo continuo de Kanban. Esta simbiosis permite planificar entregas de alto valor para los módulos de punto de venta e inventario, gestionando al mismo tiempo la incertidumbre técnica derivada de la integración con múltiples modelos de impresoras térmicas y pruebas físicas de periféricos.")
    apply_apa_body_style(p)
    
    p = doc.add_paragraph()
    p.add_run("El flujo de trabajo en el tablero Kanban se estructura mediante límites estrictos de trabajo en curso (Work In Progress - WIP), restringiendo a un máximo de tres tareas simultáneas en la columna de desarrollo activo para prevenir cuellos de botella y maximizar el rendimiento del equipo.")
    apply_apa_body_style(p)
    
    # ------------------ 5. JUSTIFICACIÓN DE LA ARQUITECTURA ------------------
    add_apa_heading(doc, "Justificación de la Arquitectura de Software", level=1)
    
    p = doc.add_paragraph()
    p.add_run("Para responder a las exigencias de alta disponibilidad, operación en condiciones de conectividad intermitente y mantenibilidad a largo plazo, se implementó una Arquitectura por Capas con Flujo Unidireccional de Datos (Clean State Layered Architecture) bajo el paradigma Offline-First (Martin, 2018).")
    apply_apa_body_style(p)
    
    arch_layers = [
        ("Capa de Presentación (Presentation Layer): ", "Construida exclusivamente con Widgets declarativos en Flutter. Se mantiene completamente desacoplada de la lógica de negocio y de los protocolos de almacenamiento."),
        ("Capa de Gestión de Estado (State Management Layer): ", "Centralizada en la clase AppState mediante el paquete Provider (ChangeNotifier). Actúa como la única fuente de la verdad para el estado de la venta, el catálogo y la conectividad."),
        ("Capa de Servicios y Persistencia (Service & Data Layer): ", "Encapsula el cliente de red ApiClient y el motor de sincronización LocalOutboxEngine, abstrayendo si los datos provienen del backend remoto o del almacenamiento local cifrado."),
        ("Capa de Dominio y Hardware (Domain & Hardware Layer): ", "Contiene las entidades inmutables del negocio (Product, Sale, SaleItem, Tenant) y el adaptador de bajo nivel para la comunicación binaria con periféricos de impresión ESC/POS.")
    ]
    for al_t, al_d in arch_layers:
        pb = doc.add_paragraph()
        pb.paragraph_format.line_spacing = 2.0
        pb.paragraph_format.first_line_indent = Inches(0.5)
        r1 = pb.add_run("• " + al_t)
        r1.bold = True
        r1.font.name = 'Times New Roman'
        r1.font.size = Pt(12)
        r2 = pb.add_run(al_d)
        r2.font.name = 'Times New Roman'
        r2.font.size = Pt(12)
        
    # ------------------ 6. DIAGRAMA DE ARQUITECTURA ------------------
    add_apa_heading(doc, "Diagrama de Arquitectura e Interacción de Componentes", level=1)
    
    p = doc.add_paragraph()
    p.add_run("La arquitectura global de OmniServ se articula mediante una interacción desacoplada entre los componentes del cliente móvil en Flutter, los servicios del backend en Go y los periféricos físicos comerciales:")
    apply_apa_body_style(p)
    
    # Diagram text representation
    p_box = doc.add_paragraph()
    p_box.paragraph_format.line_spacing = 1.0
    p_box.paragraph_format.first_line_indent = Inches(0.0)
    p_box.alignment = WD_ALIGN_PARAGRAPH.CENTER
    diag_text = (
        "┌────────────────────────────────────────────────────────────────────────┐\n"
        "│                      ARQUITECTURA OMNISERV MOBILE                      │\n"
        "├────────────────────────────────────────────────────────────────────────┤\n"
        "│  [ UI Screens ] ◄── (Escucha Notificaciones) ──► [ AppState Provider ] │\n"
        "│        │                                                 │             │\n"
        "│        ▼                                                 ▼             │\n"
        "│  [ ESC/POS Byte Driver ]                        [ LocalOutboxEngine ]  │\n"
        "│        │                                                 │             │\n"
        "│        ▼                                                 ▼             │\n"
        "│  [ Impresora Térmica ]                          [ Secure Persistence ] │\n"
        "│  (Bluetooth / USB / LAN)                                 │             │\n"
        "│                                                (Sincronización Online) │\n"
        "│                                                          ▼             │\n"
        "│                                                 [ ApiClient (HTTPS) ]  │\n"
        "└──────────────────────────────────────────────────────────┬─────────────┘\n"
        "                                                           │ JWT + Tenant\n"
        "                                                           ▼\n"
        "┌────────────────────────────────────────────────────────────────────────┐\n"
        "│            BACKEND SERVICIOS GO + POSTGRESQL MULTI-TENANT (RLS)        │\n"
        "└────────────────────────────────────────────────────────────────────────┘"
    )
    r_diag = p_box.add_run(diag_text)
    r_diag.font.name = 'Courier New'
    r_diag.font.size = Pt(8.5)
    
    doc.add_paragraph().paragraph_format.line_spacing = 2.0
    
    # ------------------ 7. PROPUESTA DE PATRONES DE DISEÑO ------------------
    add_apa_heading(doc, "Propuesta y Justificación de Patrones de Diseño", level=1)
    
    p = doc.add_paragraph()
    p.add_run("Para garantizar modularidad, extensibilidad y alta cohesión con bajo acoplamiento (Gamma et al., 1994), se han incorporado los siguientes patrones de diseño de software:")
    apply_apa_body_style(p)
    
    patterns = [
        ("Repository Pattern: ", "Estandariza el acceso y la mutación de entidades de negocio, ocultando la complejidad de consultar memoria volátil, almacenamiento local persistente o servicios REST remotos."),
        ("State / ChangeNotifier Pattern: ", "Permite una gestión de estado centralizada y reactiva, optimizando el redibujado de la interfaz de usuario en Flutter únicamente en los nodos que requieren actualización visual."),
        ("Outbox Pattern: ", "Resuelve la consistencia eventual en escenarios desconectados mediante una cola local transaccional que asegura la entrega At-Least-Once al servidor central al restablecer la conectividad."),
        ("Adapter / Factory Method: ", "Permite unificar la comunicación con periféricos de impresión térmica de diversos fabricantes e interfaces (Bluetooth BLE, Classic, USB OTG, Red Ethernet) bajo un contrato polimórfico común."),
        ("Observer Pattern: ", "Supervisa activamente el estado de conectividad a Internet del dispositivo para activar automáticamente los procesos de sincronización de datos en segundo plano."),
        ("Singleton / Service Locator: ", "Garantiza instancias únicas y eficientes para el cliente HTTP, los canales de almacenamiento cifrado y el contexto de seguridad del usuario autenticado.")
    ]
    for p_t, p_d in patterns:
        pb = doc.add_paragraph()
        pb.paragraph_format.line_spacing = 2.0
        pb.paragraph_format.first_line_indent = Inches(0.5)
        r1 = pb.add_run("• " + p_t)
        r1.bold = True
        r1.font.name = 'Times New Roman'
        r1.font.size = Pt(12)
        r2 = pb.add_run(p_d)
        r2.font.name = 'Times New Roman'
        r2.font.size = Pt(12)
        
    # ------------------ 8. JUSTIFICACIÓN DE FRAMEWORKS ------------------
    add_apa_heading(doc, "Justificación de los Frameworks de Desarrollo Móvil", level=1)
    
    p = doc.add_paragraph()
    p.add_run("La selección del framework de desarrollo móvil es un factor crítico de éxito. Para fundamentar la elección de Flutter (Google Developers, 2024), se elaboró una matriz de evaluación multicriterio contra las principales alternativas de la industria:")
    apply_apa_body_style(p)
    
    # Tabla 2: Comparativa Frameworks
    p_t2 = doc.add_paragraph()
    p_t2.paragraph_format.line_spacing = 2.0
    r_t2_lbl = p_t2.add_run("Tabla 2\n")
    r_t2_lbl.bold = True
    r_t2_lbl.font.name = 'Times New Roman'
    r_t2_lbl.font.size = Pt(12)
    r_t2_tit = p_t2.add_run("Evaluación Técnica Comparativa de Frameworks de Desarrollo Móvil")
    r_t2_tit.italic = True
    r_t2_tit.font.name = 'Times New Roman'
    r_t2_tit.font.size = Pt(12)
    
    fw_data = [
        ("Rendimiento Gráfico", "Excelente (AOT / 60-120 FPS)", "Bueno (JSI / Hermes)", "Regular (DOM Web)", "Excelente (Nativo Puro)"),
        ("Consistencia Multiplataforma", "100% Idéntica (Motor Propio)", "Variable (Widgets SO)", "Variable (CSS Web)", "0% (Doble Desarrollo)"),
        ("Acceso a Periféricos ESC/POS", "Directo (Sockets / Bytes RAW)", "Requiere Bridges Complejos", "Muy Limitado (Sandbox)", "Directo y Nativo"),
        ("Consumo de Memoria RAM", "Bajo (45 - 75 MB)", "Moderado (80 - 130 MB)", "Alto (120 - 200 MB)", "Mínimo (35 - 60 MB)"),
        ("Costo y Tiempo de Desarrollo", "Bajo (Base Única)", "Bajo (Base Única)", "Muy Bajo", "Muy Alto (Doble Equipo)")
    ]
    
    t_fw = doc.add_table(rows=1, cols=5)
    t_fw.alignment = WD_TABLE_ALIGNMENT.CENTER
    apply_apa_table_borders(t_fw)
    
    hdr2 = t_fw.rows[0].cells
    hdr2[0].text = "Criterio de Evaluación"
    hdr2[1].text = "Flutter"
    hdr2[2].text = "React Native"
    hdr2[3].text = "PWA / Ionic"
    hdr2[4].text = "Nativo (Swift/Kotlin)"
    hdr2[0].width = Inches(1.8)
    hdr2[1].width = Inches(1.2)
    hdr2[2].width = Inches(1.2)
    hdr2[3].width = Inches(1.1)
    hdr2[4].width = Inches(1.2)
    for c in hdr2:
        p = c.paragraphs[0]
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER if c != hdr2[0] else WD_ALIGN_PARAGRAPH.LEFT
        p.paragraph_format.line_spacing = 1.0
        for run in p.runs:
            run.bold = True
            run.font.name = 'Times New Roman'
            run.font.size = Pt(9.5)
        set_cell_margins(c, top=80, bottom=80, left=60, right=60)
        
    for crit, f_val, rn_val, pwa_val, nat_val in fw_data:
        row = t_fw.add_row()
        row.cells[0].text = crit
        row.cells[1].text = f_val
        row.cells[2].text = rn_val
        row.cells[3].text = pwa_val
        row.cells[4].text = nat_val
        row.cells[0].width = Inches(1.8)
        row.cells[1].width = Inches(1.2)
        row.cells[2].width = Inches(1.2)
        row.cells[3].width = Inches(1.1)
        row.cells[4].width = Inches(1.2)
        for c in row.cells:
            p = c.paragraphs[0]
            p.alignment = WD_ALIGN_PARAGRAPH.CENTER if c != row.cells[0] else WD_ALIGN_PARAGRAPH.LEFT
            p.paragraph_format.line_spacing = 1.15
            for run in p.runs:
                run.font.name = 'Times New Roman'
                run.font.size = Pt(9.0)
            set_cell_margins(c, top=60, bottom=60, left=60, right=60)
            
    doc.add_paragraph().paragraph_format.line_spacing = 2.0
    
    p = doc.add_paragraph()
    p.add_run("La elección de Flutter garantiza el control absoluto del flujo binario de datos indispensable para las impresoras térmicas, elimina discrepancias visuales entre fabricantes de hardware Android e iOS, y permite la ejecución fluida en terminales de bajo costo (2 GB RAM) habitualmente empleadas en operaciones de punto de venta.")
    apply_apa_body_style(p)
    
    # ------------------ 9. ESQUEMA DE PRUEBAS ------------------
    add_apa_heading(doc, "Esquema y Plan de Pruebas de Calidad", level=1)
    
    p = doc.add_paragraph()
    p.add_run("El aseguramiento de la calidad de software en OmniServ Mobile se fundamenta en una estrategia de pruebas multinivel:")
    apply_apa_body_style(p)
    
    test_levels = [
        ("Pruebas Unitarias (Unit Testing): ", "Verifican algoritmos de cálculo de totales, desglose de impuestos, parsing JSON de modelos y validación de reglas de negocio en AppState. Cobertura objetivo > 80% mediante flutter_test."),
        ("Pruebas de Componentes (Widget Testing): ", "Validan el comportamiento aislado de las pantallas táctiles, estados de carga, diálogos de error y soporte para temas claro/oscuro."),
        ("Pruebas de Integración y E2E: ", "Ejecutan el flujo transaccional completo en emuladores y dispositivos físicos: inicio de sesión, armado de pedido, cobro y despacho de ticket."),
        ("Pruebas de Resiliencia Offline: ", "Simulan desconexiones repentinas de red durante operaciones de venta masivas para certificar la integridad del motor Outbox."),
        ("Pruebas de Compatibilidad con Periféricos: ", "Validan la transmisión de bytes ESC/POS en modelos de impresoras térmicas de 58 mm y 80 mm vía Bluetooth y red Ethernet.")
    ]
    for tl_t, tl_d in test_levels:
        pb = doc.add_paragraph()
        pb.paragraph_format.line_spacing = 2.0
        pb.paragraph_format.first_line_indent = Inches(0.5)
        r1 = pb.add_run("• " + tl_t)
        r1.bold = True
        r1.font.name = 'Times New Roman'
        r1.font.size = Pt(12)
        r2 = pb.add_run(tl_d)
        r2.font.name = 'Times New Roman'
        r2.font.size = Pt(12)
        
    # ------------------ 10. ESTRATEGIA DE VERSIONAMIENTO ------------------
    add_apa_heading(doc, "Estrategia de Versionamiento y Control de Cambios", level=1)
    
    p = doc.add_paragraph()
    p.add_run("El código fuente del proyecto se gestiona mediante Git utilizando una adaptación de GitHub Flow estructurada en ramas principales (main protegida para producción, develop para integración continua) y ramas de características (feature/*). Las versiones se rigen estrictamente bajo el estándar de Versionamiento Semántico 2.0 (SemVer: vMAJOR.MINOR.PATCH+BUILD), garantizando trazabilidad total entre los commits del repositorio y los paquetes distribuidos en tiendas.")
    apply_apa_body_style(p)
    
    # ------------------ 11. CRONOGRAMA DE ACTIVIDADES ------------------
    add_apa_heading(doc, "Cronograma de Actividades y Mecanismos de Seguimiento", level=1)
    
    p = doc.add_paragraph()
    p.add_run("El desarrollo del proyecto se planificó en un horizonte temporal de 12 semanas dividido en seis iteraciones clave:")
    apply_apa_body_style(p)
    
    # Tabla 3: Cronograma
    p_t3 = doc.add_paragraph()
    p_t3.paragraph_format.line_spacing = 2.0
    r_t3_lbl = p_t3.add_run("Tabla 3\n")
    r_t3_lbl.bold = True
    r_t3_lbl.font.name = 'Times New Roman'
    r_t3_lbl.font.size = Pt(12)
    r_t3_tit = p_t3.add_run("Cronograma General de Actividades e Hitos del Proyecto OmniServ Mobile")
    r_t3_tit.italic = True
    r_t3_tit.font.name = 'Times New Roman'
    r_t3_tit.font.size = Pt(12)
    
    cron_data = [
        ("H1: Análisis, SRS y Diseño UI/UX", "Sem 1 - 2", "Ariel Miranda / UI Designer", "SRS Aprobado y Prototipo Figma"),
        ("H2: Arquitectura Base & Auth JWT", "Sem 3 - 4", "Ariel Miranda / Mobile Dev", "Login y Multi-Tenant Operativo"),
        ("H3: Core POS, Carrito y Catálogo", "Sem 5 - 6", "Desarrollador Móvil Flutter", "Módulo de Venta Rápida en Memoria"),
        ("H4: Motor Offline & Outbox Queue", "Sem 7 - 8", "Arquitecto / Mobile Dev", "Ventas Desconectadas y Sincronización"),
        ("H5: Impresión ESC/POS & Arqueo Caja", "Sem 9 - 10", "Mobile Dev / Hardware Spec", "Tickets Físicos y Cortes X / Z"),
        ("H6: QA Global, CI/CD y Release v1.0", "Sem 11 - 12", "Especialista QA / Todo el Equipo", "Compilación Release APK/AAB")
    ]
    
    t_cron = doc.add_table(rows=1, cols=4)
    t_cron.alignment = WD_TABLE_ALIGNMENT.CENTER
    apply_apa_table_borders(t_cron)
    
    hdr3 = t_cron.rows[0].cells
    hdr3[0].text = "Hito / Fase de Trabajo"
    hdr3[1].text = "Periodo"
    hdr3[2].text = "Responsable"
    hdr3[3].text = "Entregable de Control"
    hdr3[0].width = Inches(2.2)
    hdr3[1].width = Inches(1.0)
    hdr3[2].width = Inches(1.8)
    hdr3[3].width = Inches(2.0)
    for c in hdr3:
        p = c.paragraphs[0]
        p.alignment = WD_ALIGN_PARAGRAPH.LEFT
        p.paragraph_format.line_spacing = 1.0
        for run in p.runs:
            run.bold = True
            run.font.name = 'Times New Roman'
            run.font.size = Pt(9.5)
        set_cell_margins(c, top=80, bottom=80, left=80, right=80)
        
    for hito, per, resp, entr in cron_data:
        row = t_cron.add_row()
        row.cells[0].text = hito
        row.cells[1].text = per
        row.cells[2].text = resp
        row.cells[3].text = entr
        row.cells[0].width = Inches(2.2)
        row.cells[1].width = Inches(1.0)
        row.cells[2].width = Inches(1.8)
        row.cells[3].width = Inches(2.0)
        for c in row.cells:
            p = c.paragraphs[0]
            p.alignment = WD_ALIGN_PARAGRAPH.LEFT
            p.paragraph_format.line_spacing = 1.15
            for run in p.runs:
                run.font.name = 'Times New Roman'
                run.font.size = Pt(9.0)
            set_cell_margins(c, top=60, bottom=60, left=80, right=80)
            
    doc.add_paragraph().paragraph_format.line_spacing = 2.0
    
    # ------------------ 12. REFERENCIAS APA 7 ------------------
    doc.add_page_break()
    add_apa_heading(doc, "Referencias", level=1)
    
    references = [
        "Gamma, E., Helm, R., Johnson, R., & Vlissides, J. (1994). Design Patterns: Elements of Reusable Object-Oriented Software. Addison-Wesley.",
        "Google Developers. (2024). Flutter architectural overview and rendering pipeline. Flutter Documentation. https://docs.flutter.dev/resources/architectural-overview",
        "Ladas, C. (2009). Scrumban - Essays on Kanban Systems for Lean Software Development. Modus Cooperandi Press.",
        "Martin, R. C. (2018). Clean Architecture: A Craftsman's Guide to Software Structure and Design. Prentice Hall.",
        "Osterwalder, A., & Pigneur, Y. (2010). Business Model Generation: A Handbook for Visionaries, Game Changers, and Challengers. John Wiley & Sons.",
        "Schwaber, K., & Sutherland, J. (2020). The Scrum Guide: The Definitive Guide to Scrum: The Rules of the Game. Scrum.org."
    ]
    
    for ref in references:
        pref = doc.add_paragraph()
        pref.paragraph_format.line_spacing = 2.0
        pref.paragraph_format.left_indent = Inches(0.5)
        pref.paragraph_format.first_line_indent = Inches(-0.5)
        pref.paragraph_format.space_before = Pt(0)
        pref.paragraph_format.space_after = Pt(0)
        rref = pref.add_run(ref)
        rref.font.name = 'Times New Roman'
        rref.font.size = Pt(12)
        
    doc.save(output_path)
    print(f"Documento Formal guardado en: {output_path}")

def create_environment_report_doc(output_path):
    doc = Document()
    add_header_footer_apa(doc)
    
    # ------------------ PORTADA FORMAL APA 7 ------------------
    for _ in range(4):
        p_blank = doc.add_paragraph()
        p_blank.paragraph_format.line_spacing = 2.0
        
    p_title = doc.add_paragraph()
    p_title.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p_title.paragraph_format.line_spacing = 2.0
    r = p_title.add_run("Reporte Técnico de Configuración y Aprovisionamiento del Entorno de Desarrollo para la Aplicación Móvil OmniServ POS")
    r.bold = True
    r.font.name = 'Times New Roman'
    r.font.size = Pt(12)
    
    for _ in range(3):
        p_blank = doc.add_paragraph()
        p_blank.paragraph_format.line_spacing = 2.0
        
    meta = [
        "Ariel Miranda & OmniDev Core Team",
        "Departamento de Tecnologías de la Información e Infraestructura de Software",
        "Proyecto: OmniServ POS & Mobile Ops (omniserv_mobile)",
        "Ing. Ariel Miranda (Arquitecto de Software y Líder de Entorno)",
        "Septiembre 17, 2026"
    ]
    for m in meta:
        pm = doc.add_paragraph()
        pm.alignment = WD_ALIGN_PARAGRAPH.CENTER
        pm.paragraph_format.line_spacing = 2.0
        pm.paragraph_format.space_before = Pt(0)
        pm.paragraph_format.space_after = Pt(0)
        rm = pm.add_run(m)
        rm.font.name = 'Times New Roman'
        rm.font.size = Pt(12)
        
    doc.add_page_break()
    
    # ------------------ 1. INTRODUCCIÓN ------------------
    add_apa_heading(doc, "Introducción y Alcance del Reporte", level=1)
    p = doc.add_paragraph()
    p.add_run("El presente reporte técnico documenta de manera exhaustiva las herramientas, SDKs, lenguajes de programación, variables de configuración y parámetros de plataforma requeridos para inicializar, compilar y ejecutar de forma reproducible el entorno de desarrollo de la aplicación móvil OmniServ POS & Mobile Ops.")
    apply_apa_body_style(p)
    
    # ------------------ 2. HERRAMIENTAS Y TECNOLOGÍAS ------------------
    add_apa_heading(doc, "Lista de Herramientas, SDKs y Plataformas Utilizadas", level=1)
    
    add_apa_heading(doc, "Plataformas Base y SDKs de Compilación", level=2)
    sdk_items = [
        ("Flutter SDK: ", "Versión 3.24.x (Canal Estable). Framework de desarrollo de UI multiplataforma con compilación AOT nativa."),
        ("Dart SDK: ", "Versión ^3.12.2 con soporte estricto de Sound Null Safety y compilación a código máquina ARM64/x86_64."),
        ("Android SDK y Herramientas Nativas: ", "compileSdkVersion 34 (Android 14), minSdkVersion 26 (Android 8.0 Oreo), targetSdkVersion 34, Android NDK versión 26.1.10909125."),
        ("Java Development Kit (JDK): ", "OpenJDK 17 LTS de 64 bits para compatibilidad total con Gradle 8.3 y Android Gradle Plugin 8.2.0."),
        ("Entornos de Desarrollo (IDE): ", "Visual Studio Code 1.93+ y Android Studio Koala con extensiones oficiales de Dart Code y Flutter.")
    ]
    for s_t, s_d in sdk_items:
        pb = doc.add_paragraph()
        pb.paragraph_format.line_spacing = 2.0
        pb.paragraph_format.first_line_indent = Inches(0.5)
        r1 = pb.add_run("• " + s_t)
        r1.bold = True
        r1.font.name = 'Times New Roman'
        r1.font.size = Pt(12)
        r2 = pb.add_run(s_d)
        r2.font.name = 'Times New Roman'
        r2.font.size = Pt(12)
        
    add_apa_heading(doc, "Matriz de Dependencias y Paquetes de Software", level=2)
    
    p_t1 = doc.add_paragraph()
    p_t1.paragraph_format.line_spacing = 2.0
    r_t1_lbl = p_t1.add_run("Tabla 1\n")
    r_t1_lbl.bold = True
    r_t1_lbl.font.name = 'Times New Roman'
    r_t1_lbl.font.size = Pt(12)
    r_t1_tit = p_t1.add_run("Inventario de Dependencias de Producción y Desarrollo del Proyecto")
    r_t1_tit.italic = True
    r_t1_tit.font.name = 'Times New Roman'
    r_t1_tit.font.size = Pt(12)
    
    deps_data = [
        ("flutter", "sdk: flutter", "Core", "Framework base y widgets Material Design 3"),
        ("provider", "^6.1.2", "Estado", "Gestión reactiva de estado global (AppState)"),
        ("http", "^1.2.2", "Red", "Comunicación HTTP/REST con el backend Go"),
        ("shared_preferences", "^2.3.2", "Almacenamiento", "Persistencia local de sesión y cola Outbox"),
        ("intl", "^0.19.0", "Localización", "Formato de fechas, monedas e internacionalización"),
        ("google_fonts", "^6.2.1", "UI/UX", "Tipografía moderna de alta legibilidad (Outfit/Inter)"),
        ("cupertino_icons", "^1.0.8", "UI/UX", "Iconografía nativa complementaria"),
        ("flutter_lints", "^6.0.0", "Dev Tool", "Reglas estrictas de análisis estático de código")
    ]
    
    t_dep = doc.add_table(rows=1, cols=4)
    t_dep.alignment = WD_TABLE_ALIGNMENT.CENTER
    apply_apa_table_borders(t_dep)
    
    hdr = t_dep.rows[0].cells
    hdr[0].text = "Paquete"
    hdr[1].text = "Versión"
    hdr[2].text = "Tipo"
    hdr[3].text = "Propósito en OmniServ"
    hdr[0].width = Inches(1.8)
    hdr[1].width = Inches(1.2)
    hdr[2].width = Inches(1.2)
    hdr[3].width = Inches(2.8)
    for c in hdr:
        p = c.paragraphs[0]
        p.alignment = WD_ALIGN_PARAGRAPH.LEFT
        p.paragraph_format.line_spacing = 1.0
        for run in p.runs:
            run.bold = True
            run.font.name = 'Times New Roman'
            run.font.size = Pt(9.5)
        set_cell_margins(c, top=80, bottom=80, left=80, right=80)
        
    for pkg, ver, typ, prop in deps_data:
        row = t_dep.add_row()
        row.cells[0].text = pkg
        row.cells[1].text = ver
        row.cells[2].text = typ
        row.cells[3].text = prop
        row.cells[0].width = Inches(1.8)
        row.cells[1].width = Inches(1.2)
        row.cells[2].width = Inches(1.2)
        row.cells[3].width = Inches(2.8)
        for c in row.cells:
            p = c.paragraphs[0]
            p.alignment = WD_ALIGN_PARAGRAPH.LEFT
            p.paragraph_format.line_spacing = 1.15
            for run in p.runs:
                run.font.name = 'Times New Roman'
                run.font.size = Pt(9.0)
            set_cell_margins(c, top=60, bottom=60, left=80, right=80)
            
    doc.add_paragraph().paragraph_format.line_spacing = 2.0
    
    # ------------------ 3. PARÁMETROS DE CONFIGURACIÓN ------------------
    add_apa_heading(doc, "Parámetros de Configuración y Variables de Entorno", level=1)
    
    p = doc.add_paragraph()
    p.add_run("La parametrización del entorno de ejecución se gestiona mediante inyección de constantes en tiempo de compilación (--dart-define) y configuración de manifiestos nativos:")
    apply_apa_body_style(p)
    
    # Tabla 2: Variables
    p_t2 = doc.add_paragraph()
    p_t2.paragraph_format.line_spacing = 2.0
    r_t2_lbl = p_t2.add_run("Tabla 2\n")
    r_t2_lbl.bold = True
    r_t2_lbl.font.name = 'Times New Roman'
    r_t2_lbl.font.size = Pt(12)
    r_t2_tit = p_t2.add_run("Variables de Configuración y Parámetros del Sistema")
    r_t2_tit.italic = True
    r_t2_tit.font.name = 'Times New Roman'
    r_t2_tit.font.size = Pt(12)
    
    var_data = [
        ("API_BASE_URL", "http://10.0.2.2:8080", "https://api.omniserv.app", "Dirección base de la API REST del backend Go"),
        ("API_TIMEOUT_SEC", "10", "15", "Segundos de espera antes de conmutar al modo offline"),
        ("OUTBOX_RETRY_INTERVAL", "5", "10", "Intervalo en segundos para reintento de sincronización"),
        ("ENABLE_MOCK_PRINTER", "true", "false", "Habilita el emulador de impresión térmica en consola")
    ]
    
    t_var = doc.add_table(rows=1, cols=4)
    t_var.alignment = WD_TABLE_ALIGNMENT.CENTER
    apply_apa_table_borders(t_var)
    
    hdr_v = t_var.rows[0].cells
    hdr_v[0].text = "Variable"
    hdr_v[1].text = "Valor Dev"
    hdr_v[2].text = "Valor Prod"
    hdr_v[3].text = "Descripción de Uso"
    hdr_v[0].width = Inches(2.0)
    hdr_v[1].width = Inches(1.5)
    hdr_v[2].width = Inches(1.5)
    hdr_v[3].width = Inches(2.0)
    for c in hdr_v:
        p = c.paragraphs[0]
        p.alignment = WD_ALIGN_PARAGRAPH.LEFT
        p.paragraph_format.line_spacing = 1.0
        for run in p.runs:
            run.bold = True
            run.font.name = 'Times New Roman'
            run.font.size = Pt(9.5)
        set_cell_margins(c, top=80, bottom=80, left=80, right=80)
        
    for v_name, v_dev, v_prod, v_desc in var_data:
        row = t_var.add_row()
        row.cells[0].text = v_name
        row.cells[1].text = v_dev
        row.cells[2].text = v_prod
        row.cells[3].text = v_desc
        row.cells[0].width = Inches(2.0)
        row.cells[1].width = Inches(1.5)
        row.cells[2].width = Inches(1.5)
        row.cells[3].width = Inches(2.0)
        for c in row.cells:
            p = c.paragraphs[0]
            p.alignment = WD_ALIGN_PARAGRAPH.LEFT
            p.paragraph_format.line_spacing = 1.15
            for run in p.runs:
                run.font.name = 'Times New Roman'
                run.font.size = Pt(9.0)
            set_cell_margins(c, top=60, bottom=60, left=80, right=80)
            
    doc.add_paragraph().paragraph_format.line_spacing = 2.0
    
    # ------------------ 4. PROCEDIMIENTO DE INSTALACIÓN Y EJECUCIÓN ------------------
    add_apa_heading(doc, "Guía de Procedimiento para Instalación y Despliegue", level=1)
    
    steps = [
        ("Paso 1: Clonar el repositorio central:", "git clone https://github.com/arielXDD/OmniServ.git && cd OmniServ/omniserv-mobile"),
        ("Paso 2: Validar el entorno con Flutter Doctor:", "flutter doctor -v (Confirmar que Flutter SDK y Android Toolchain estén aprobados)"),
        ("Paso 3: Descargar dependencias del proyecto:", "flutter pub get"),
        ("Paso 4: Ejecutar análisis estático de calidad:", "flutter analyze (Asegurar 0 errores y 0 advertencias)"),
        ("Paso 5: Ejecución en emulador o dispositivo físico:", "flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080"),
        ("Paso 6: Compilación de paquetes Release para distribución:", "flutter build apk --release --split-per-abi (o flutter build appbundle --release)")
    ]
    for s_title, s_cmd in steps:
        pb = doc.add_paragraph()
        pb.paragraph_format.line_spacing = 2.0
        pb.paragraph_format.first_line_indent = Inches(0.5)
        r1 = pb.add_run("• " + s_title + " ")
        r1.bold = True
        r1.font.name = 'Times New Roman'
        r1.font.size = Pt(12)
        r2 = pb.add_run(s_cmd)
        r2.font.name = 'Courier New'
        r2.font.size = Pt(10.5)
        
    doc.save(output_path)
    print(f"Reporte de Entorno guardado en: {output_path}")

if __name__ == "__main__":
    base_dir = os.path.dirname(os.path.abspath(__file__))
    plan_path = os.path.join(base_dir, "PLAN_DESARROLLO_MOVIL.docx")
    report_path = os.path.join(base_dir, "REPORTE_CONFIGURACION_ENTORNO.docx")
    
    create_formal_plan_doc(plan_path)
    create_environment_report_doc(report_path)
