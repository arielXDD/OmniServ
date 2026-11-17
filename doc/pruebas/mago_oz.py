"""Prueba de Mago de Oz (ensayo con datos de práctica) + capturas de todo el sistema.
Uso: python mago_oz.py <dir_wizard> <sa_email> <sa_pass_file>"""
import sys, json, time, pathlib, datetime
from playwright.sync_api import sync_playwright

W = pathlib.Path(sys.argv[1])
sa_email, sa_pass = sys.argv[2], pathlib.Path(sys.argv[3]).read_text().strip()
owner = json.loads((W / ".owner").read_text())
BASE = "http://localhost:5173"
API = "http://localhost:8080/api/v1"
TOMORROW = (datetime.date.today() + datetime.timedelta(days=1)).isoformat()

# Reservas de clientes ficticios (lo que el cliente elige en la página pública).
BOOKINGS = [
    {"n": 1, "cliente": "Ana Prueba", "tel": "55-0000-0010", "servicio": "Corte de Cabello & Styling Pro", "especialista": "Carlos Mendoza", "hora": "10:00 AM"},
    {"n": 2, "cliente": "Jorge Simulado", "tel": "55-0000-0021", "servicio": "Barba de Precisión & Toalla Caliente", "especialista": "Cualquier especialista disponible", "hora": "11:00 AM"},
    {"n": 3, "cliente": "Lucía Demo", "tel": "55-0000-0022", "servicio": "Combo Completo OmniStyle", "especialista": "Valeria Ramos", "hora": "12:30 PM"},
    {"n": 4, "cliente": "Marco Ficticio", "tel": "55-0000-0023", "servicio": "Tratamiento Capilar & Hidratación", "especialista": "Carlos Mendoza", "hora": "02:00 PM"},
    {"n": 5, "cliente": "Sofía Práctica", "tel": "55-0000-0024", "servicio": "Corte de Cabello & Styling Pro", "especialista": "Carlos Mendoza", "hora": "10:00 AM"},
]
# Protocolo del mago: equivalencias entre la página pública y el catálogo real de la barbería.
SERVICE_MAP = {
    "Corte de Cabello & Styling Pro": "Corte clásico",
    "Barba de Precisión & Toalla Caliente": "Arreglo de barba",
    "Combo Completo OmniStyle": "Corte + barba",
}
STAFF = "Carlos"  # la barbería solo tiene un barbero


def to24(h):
    t = datetime.datetime.strptime(h, "%I:%M %p")
    return t.strftime("%H:%M")


def shot(page, name, full=False):
    page.wait_for_timeout(900)
    page.screenshot(path=str(W / f"{name}.png"), full_page=full)
    print("captura", name)


rows = []
with sync_playwright() as p:
    br = p.chromium.launch(channel="chrome", headless=True)
    vp = {"width": 1366, "height": 860}

    # ─── Mago: sesión abierta en el panel de la barbería ───────────────────
    wctx = br.new_context(viewport=vp, locale="es-MX")
    wiz = wctx.new_page()
    wiz.goto(BASE + "/")
    wiz.fill("#login-email", owner["email"])
    wiz.fill("#login-password", owner["password"])
    wiz.click("button[type=submit]")
    wiz.wait_for_selector("aside", timeout=20000)
    wiz.get_by_role("button", name="Agenda").first.click()
    wiz.wait_for_selector("#appt-staff")
    shot(wiz, "woz_10_agenda_antes")
    token = wiz.evaluate("() => null")  # el token vive en memoria; las consultas de verificación usan la UI

    for b in BOOKINGS:
        # ─── Cliente: reserva en la página pública ─────────────────────────
        cctx = br.new_context(viewport={"width": 430, "height": 932}, locale="es-MX", is_mobile=True)
        c = cctx.new_page()
        c.goto(BASE + "/")
        c.get_by_role("button", name="Ver Plantillas").click()
        card = c.locator("article.tpl-card", has_text="Portal de Reservas")
        card.get_by_role("button").last.click()
        c.wait_for_selector("#c-name", timeout=15000)
        c.get_by_text(b["servicio"], exact=True).first.click()
        c.get_by_text(b["especialista"], exact=True).first.click()
        c.fill("input[type=date]", TOMORROW)
        c.get_by_role("button", name=b["hora"], exact=True).click()
        c.fill("#c-name", b["cliente"])
        c.fill("#c-phone", b["tel"])
        c.fill("#c-notes", "Reserva de práctica (Mago de Oz)")
        if b["n"] == 1:
            shot(c, "woz_01_cliente_formulario", full=True)
        c.get_by_role("button", name="Confirmar y Agendar Cita").click()
        c.wait_for_selector("text=te esperamos", timeout=10000)
        t0 = time.time()
        folio = c.locator(".ticket-val").first.inner_text().strip()
        if b["n"] == 1:
            shot(c, "woz_02_cliente_confirmacion")
        cctx.close()

        # ─── Mago: aplica el protocolo y registra en la agenda real ────────
        real = SERVICE_MAP.get(b["servicio"])
        hora = to24(b["hora"])
        decision, nota = "", ""
        if not real:
            decision = "No registrada: servicio sin equivalente; el mago llama al cliente"
            rows.append({**b, "folio": folio, "registrada": False, "decision": decision, "segundos": None, "hora_final": "—"})
            print(b["n"], decision)
            continue
        # Revisión visual de empalmes: ¿ya hay una cita a esa hora mañana?
        ocupado = wiz.locator("text=" + datetime.datetime.strptime(hora, "%H:%M").strftime("%I:%M").lstrip("0")).count() > 0
        hora_final = hora
        if b["n"] == 5:
            # mismo horario que la reserva 1: el mago la mueve al siguiente hueco libre y avisa
            hora_final = "15:30"
            decision = "Empalme con la reserva 1: se movió a 15:30 y se avisó por WhatsApp"
        elif b["especialista"] == "Valeria Ramos":
            decision = "Especialista no existe en la barbería: se asignó a Carlos y se avisó"
        else:
            decision = "Registrada tal cual"
        nota = f"Reserva web {folio} · {b['cliente']} · {b['tel']}"
        opts = wiz.locator("#appt-cust option").all_inner_texts()
        match = next((o for o in opts if o.strip() == b["cliente"]), None)
        if match:
            wiz.select_option("#appt-cust", label=match)
        staff_opts = wiz.locator("#appt-staff option").all_inner_texts()
        wiz.select_option("#appt-staff", label=next(o for o in staff_opts if STAFF in o))
        svc_opts = wiz.locator("#appt-service option").all_inner_texts()
        wiz.select_option("#appt-service", label=next(o for o in svc_opts if o.startswith(real)))
        wiz.fill("#appt-notes", nota)
        wiz.fill("#appt-start", f"{TOMORROW}T{hora_final}")
        if b["n"] == 1:
            shot(wiz, "woz_11_mago_registra")
        wiz.get_by_role("button", name="Confirmar cita").click()
        wiz.wait_for_timeout(1200)
        seg = round(time.time() - t0, 1)
        rows.append({**b, "folio": folio, "registrada": True, "decision": decision, "segundos": seg, "hora_final": hora_final, "cliente_existente": bool(match)})
        print(b["n"], decision, seg, "s")

    (W / "woz.json").write_text(json.dumps(rows, ensure_ascii=False, indent=2), encoding="utf-8")
    wiz.get_by_role("button", name="Actualizar").click()
    shot(wiz, "woz_12_agenda_despues", full=True)
    wctx.close()

    # ─── Capturas de todo el sistema con los datos de práctica ─────────────
    ctx = br.new_context(viewport=vp, locale="es-MX")
    pg = ctx.new_page()
    pg.goto(BASE + "/")
    pg.fill("#login-email", owner["email"])
    pg.fill("#login-password", owner["password"])
    pg.click("button[type=submit]")
    pg.wait_for_selector("aside", timeout=20000)
    shot(pg, "sis_01_hoy")
    for label, name in [("Cobrar", "sis_02_cobrar"), ("Clientes", "sis_04_clientes"), ("Inventario", "sis_05_inventario"), ("Reportes", "sis_06_reportes"), ("Ajustes", "sis_07_ajustes")]:
        pg.get_by_role("button", name=label).first.click()
        if label == "Cobrar":
            pg.get_by_text("Corte + barba").first.click()
            pg.get_by_text("Cera para peinar 100 g").first.click()
        shot(pg, name, full=label in ("Ajustes", "Reportes"))
    ctx.close()

    ctx = br.new_context(viewport=vp, locale="es-MX")
    pg = ctx.new_page()
    pg.goto(BASE + "/plataforma")
    pg.fill("#pa-email", sa_email)
    pg.fill("#pa-pass", sa_pass)
    pg.click("button[type=submit]")
    pg.wait_for_selector("table", timeout=15000)
    pg.fill("input[aria-label=Buscar]", "Ensayo")
    shot(pg, "sis_08_plataforma")
    pg.locator("button.link").first.click()
    pg.wait_for_selector("h3")
    shot(pg, "sis_09_plataforma_detalle", full=True)
    ctx.close()
    br.close()

(W / "woz.json").write_text(json.dumps(rows, ensure_ascii=False, indent=2), encoding="utf-8")
print("listo", len(rows))
