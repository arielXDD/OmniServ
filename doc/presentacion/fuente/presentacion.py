"""Video de presentación de OmniServ (1440x900): un cliente arma su paquete en la web y ve su app.
Uso: python presentacion.py SALIDA.mp4 [BASE_URL]   (BASE_URL por defecto http://127.0.0.1:5173, con la API)."""
import sys, os, glob, shutil, subprocess, tempfile, math, time
from playwright.sync_api import sync_playwright
import imageio_ffmpeg
OUT=sys.argv[1]; BASE=sys.argv[2] if len(sys.argv)>2 else "http://127.0.0.1:5173"
W,H=1440,900
INIT=r"""
(()=>{const add=()=>{if(document.getElementById('__cur'))return;
const st=document.createElement('style');st.textContent=`
#__cur{position:fixed;left:0;top:0;width:26px;height:26px;z-index:2147483647;pointer-events:none;transform:translate(-3px,-2px)}
#__rip{position:fixed;width:46px;height:46px;margin:-23px 0 0 -23px;border-radius:50%;border:3px solid #14b8a6;background:rgba(20,184,166,.25);
 z-index:2147483646;pointer-events:none;opacity:0;transform:scale(.3)}
#__rip.go{animation:__r .55s ease-out}
@keyframes __r{0%{opacity:1;transform:scale(.3)}100%{opacity:0;transform:scale(1.4)}}
#__cap{position:fixed;left:50%;bottom:28px;transform:translate(-50%,20px);z-index:2147483645;background:#1d7a6b;color:#fff;
 font:700 22px/1.3 "Segoe UI",Arial,sans-serif;padding:12px 26px;border-radius:12px;box-shadow:0 10px 30px rgba(0,0,0,.28);
 opacity:0;transition:opacity .35s,transform .35s;pointer-events:none;max-width:1100px;text-align:center}
#__cap.on{opacity:1;transform:translate(-50%,0)}
#__cap small{display:block;font-weight:500;font-size:16px;opacity:.9;margin-top:2px}`;
document.documentElement.appendChild(st);
const c=document.createElement('div');c.id='__cur';c.innerHTML='<svg width="26" height="26" viewBox="0 0 24 24"><path d="M3 2l7.5 19 2.6-7.9L21 10.5z" fill="#111" stroke="#fff" stroke-width="1.6" stroke-linejoin="round"/></svg>';
const p=JSON.parse(sessionStorage.getItem('__pos')||'[720,450]');c.style.left=p[0]+'px';c.style.top=p[1]+'px';
const r=document.createElement('div');r.id='__rip';const k=document.createElement('div');k.id='__cap';
document.documentElement.append(c,r,k);
window.__mv=(x,y)=>{c.style.left=x+'px';c.style.top=y+'px';sessionStorage.setItem('__pos',JSON.stringify([x,y]))};
window.__clk=(x,y)=>{r.style.left=x+'px';r.style.top=y+'px';r.classList.remove('go');void r.offsetWidth;r.classList.add('go')};
window.__cap=(t,s)=>{if(!t){k.classList.remove('on');return}k.innerHTML=t+(s?'<small>'+s+'</small>':'');k.classList.add('on')};
for(const b of document.querySelectorAll('button')) if(b.textContent.trim()==='Entendido') b.click();
};
if(document.readyState==='loading')document.addEventListener('DOMContentLoaded',add);else add();
setInterval(()=>{add();for(const b of document.querySelectorAll('button')) if(b.textContent.trim()==='Entendido') b.click()},400);})();
"""
TITLE="""<!DOCTYPE html><html><body style="margin:0;background:#0a2a2a;height:100vh;display:flex;flex-direction:column;align-items:center;justify-content:center;font-family:'Segoe UI',Arial,sans-serif">
<div id=t style="opacity:0;transform:translateY(12px);transition:all .6s;text-align:center">
<h1 style="color:#fff;font-size:56px;margin:0 0 14px;font-weight:800">%s</h1>
<p style="color:#7fe3c9;font-size:25px;margin:0">%s</p></div>
<script>setTimeout(()=>{const t=document.getElementById('t');t.style.opacity=1;t.style.transform='none'},150)</script></body></html>"""

class Demo:
    def __init__(s,pg): s.pg=pg; s.x,s.y=720,450
    def wait(s,ms): s.pg.wait_for_timeout(ms)
    def title(s,t,sub,ms=3600):
        s.pg.set_content(TITLE%(t,sub)); s.wait(ms)
    def go(s,url,ms=1800,clear=False):
        if clear:
            s.pg.goto(BASE+"/"); s.pg.evaluate("localStorage.clear();sessionStorage.setItem('__pos',JSON.stringify(["+str(s.x)+","+str(s.y)+"]))")
        s.pg.goto(BASE+url); s.wait(ms); s.pg.evaluate("([x,y])=>window.__mv&&__mv(x,y)",[s.x,s.y])
    def cap(s,t,sub="",ms=2400):
        s.pg.evaluate("([t,s])=>__cap(t,s)",[t,sub]); s.wait(ms)
    def nocap(s): s.pg.evaluate("__cap('')")
    def move(s,x,y,dur=650):
        n=max(8,int(dur/16)); x0,y0=s.x,s.y
        for i in range(1,n+1):
            t=i/n; e=t*t*(3-2*t)
            xi=x0+(x-x0)*e; yi=y0+(y-y0)*e - math.sin(math.pi*t)*25
            s.pg.evaluate("([x,y])=>__mv(x,y)",[xi,yi]); s.pg.mouse.move(xi,yi); s.wait(16)
        s.x,s.y=x,y
    def center(s,loc,scroll=True):
        if scroll:
            loc.evaluate("e=>e.scrollIntoView({block:'center',inline:'center',behavior:'smooth'})"); s.wait(800)
        b=loc.bounding_box(); return b['x']+b['width']/2, b['y']+b['height']/2
    def click(s,loc,ms=900,scroll=True):
        x,y=s.center(loc,scroll); s.move(x,y); s.wait(150)
        s.pg.evaluate("([x,y])=>__clk(x,y)",[x,y]); s.pg.mouse.click(x,y); s.wait(ms)
    def type(s,loc,text):
        s.click(loc,300); loc.fill(""); loc.press_sequentially(text,delay=55); s.wait(400)
    def scroll_to(s,loc,offset=110):
        loc.evaluate(f"e=>scrollTo({{top:e.getBoundingClientRect().top+scrollY-{offset},behavior:'smooth'}})"); s.wait(1100)
    def smooth(s,dy,ms=1200):
        s.pg.evaluate(f"scrollBy({{top:{dy},behavior:'smooth'}})"); s.wait(ms)

def card(pg,name): return pg.locator("div.card.compact",has_text=name).first

def run(d):
    pg=d.pg
    d.title("OmniServ — Arma tu plan","Así pide un cliente su app: elige su paquete, paga y recibe su aplicación",4200)
    d.title("Prueba 1","Una tienda de abarrotes arma su paquete completo y lo paga",3000)
    d.go("/",clear=True)
    d.cap("Ana entra a la web de OmniServ","Ve las plantillas listas para su negocio",2600)
    d.smooth(700,1400); d.cap("Hay plantillas para cada giro: caja, agenda, mesas, inventario…","",2600)
    d.smooth(-700,900)
    d.click(pg.get_by_role("link",name="Arma tu plan").first if pg.get_by_role("link",name="Arma tu plan").count() else pg.get_by_role("button",name="Arma tu plan").first,1800,scroll=False)
    d.cap("Paso 1 · Elige el tamaño de su negocio","Tiene una sola caja: elige Emprendedor (1 usuario, 1 sucursal)",2200)
    d.click(pg.locator("button.scale-btn",has_text="Emprendedor"),1200)
    d.cap("El total de la derecha se actualiza al momento","",2200)
    d.scroll_to(pg.locator("text=Giro o paquete especializado").first)
    d.cap("Paso 2 · Elige su giro","Abarrotes: ya trae caja, inventario, caducidades y conteos",2000)
    nxt=pg.locator("#plan-giro button.carousel-nav-btn.next, button[aria-label='Ver más giros']").first
    if nxt.count(): d.click(nxt,900,scroll=False)
    d.click(pg.get_by_role("button",name="Abarrotes Mostrador").first,1500)
    d.cap("El paquete incluye estas funciones con 10 % de descuento","",2800)
    d.scroll_to(pg.locator("text=Módulos y servicios adicionales").first)
    d.cap("Paso 3 · Agrega lo que le falte","Las funciones del paquete ya aparecen marcadas",2600)
    d.scroll_to(card(pg,"Avisos por WhatsApp"),300)
    d.cap("Quiere avisarles a sus clientes por WhatsApp","",1600)
    d.click(card(pg,"Avisos por WhatsApp"),1200,scroll=False)
    d.cap("✓ Agregado: Avisos por WhatsApp / SMS","Si una función necesita otra, se agrega sola",2600)
    d.cap("Paso 4 · Revisa su cotización","Desglose, descuento del giro, IVA y total al mes",3200)
    an=pg.get_by_role("button",name="Anual").first
    d.click(an,1300,scroll=False); d.cap("Si paga anual, obtiene 15 % de descuento","",2600)
    d.click(pg.get_by_role("button",name="Mensual").first,1000,scroll=False)
    d.click(pg.get_by_role("button",name="Continuar al pago").first,1800,scroll=False)
    pg.evaluate("scrollTo({top:0,behavior:'smooth'})"); d.wait(700)
    d.cap("Paso 5 · Datos para activar su negocio","Resumen del plan a la izquierda",2400)
    stamp=time.strftime("%H%M%S")
    d.type(pg.locator("#pay-email"),f"ana.abarrotes{stamp}@demo.com")
    d.type(pg.locator("#pay-owner"),"Ana López")
    d.type(pg.locator("#pay-business-name"),"Abarrotes La Esquina")
    d.click(pg.locator("form.pay-card button[type=submit]").first,2200)
    if pg.locator("text=Pasarela simulada").count():
        d.cap("Pago (en la demo, pasarela simulada)","En producción aquí se paga con Mercado Pago",2600)
        d.click(pg.get_by_role("button",name="Aprobar pago").first,3500)
    pg.evaluate("""()=>{for(const e of document.querySelectorAll('p.ref')) if(e.textContent.includes('temporal')){const b=e.querySelector('strong'); if(b){b.textContent='••••••••••••'}}}""")
    d.cap("✓ ¡Listo! Su negocio queda activo","Recibe su correo de acceso y su contraseña temporal",3200)
    code=pg.locator("text=/OMNI-[A-Z0-9]{4}-/").first
    if code.count():
        x,y=d.center(code,False); d.move(x,y)
    d.cap("Con este código activa la app en su teléfono","La app descarga solas las funciones que pagó",3400)
    d.smooth(520,1400)
    d.cap("Y descarga la app de su plantilla para Android","",3000)
    d.cap("Y esta es la app que recibe…","",1800)
    d.go("/?t=pos-mostrador")
    d.cap("Su caja de mostrador","Escanea o toca los productos",2200)
    for n in ["Bolillo","Concha","Bolillo","Concha"]:
        d.click(pg.get_by_text(n,exact=True).first,450,scroll=False)
    d.cap("El total se suma solo, con IVA incluido","",2200)
    d.click(pg.get_by_role("button",name="Cobrar").first,1500,scroll=False)
    d.cap("Cobra en efectivo, tarjeta o transferencia con QR","El cliente paga con un billete de $50",2400)
    b50=pg.get_by_text("$50",exact=True).first
    if b50.count(): d.click(b50,1400,scroll=False)
    d.cap("La app le dice el cambio que debe dar","",3200)

    d.title("Prueba 2","Un salón de belleza arma su paquete a la carta",3000)
    d.go("/?plan",clear=True)
    d.cap("Valeria tiene un salón con 2 estilistas","Elige el nivel Estándar: 2 usuarios",2200)
    d.click(pg.locator("button.scale-btn",has_text="Estándar"),1200)
    d.scroll_to(pg.locator("text=Giro o paquete especializado").first)
    d.cap("Elige «Personalizado»","Le pone nombre a su plan y escoge cada función",2000)
    d.click(pg.locator("button.giro",has_text="Personalizado").first,1200)
    d.type(pg.locator("#plan-name"),"Salón Valeria")
    d.type(pg.locator("#plan-business"),"Estética Valeria")
    d.type(pg.locator("#plan-sells"),"Cortes, tintes y uñas")
    d.scroll_to(pg.locator("text=Módulos y servicios adicionales").first)
    d.cap("Arma su paquete a la carta","Escoge solo lo que usa un salón",2200)
    for name,msg in [("Agenda y citas","Agenda para cada estilista"),("Caja y mostrador","Para cobrar los servicios"),("Clientes y CRM","La ficha de cada clienta")]:
        d.cap("+ "+name,msg,900); d.click(card(pg,name),900)
    d.scroll_to(card(pg,"Avisos por WhatsApp"),300)
    d.cap("Y funciones para sus clientas","Recordatorios por WhatsApp y reseñas",1400)
    d.click(card(pg,"Avisos por WhatsApp"),900,scroll=False)
    d.click(card(pg,"Reseñas y calificaciones"),1000)
    d.cap("Su membresía queda armada a su medida","Solo paga lo que eligió",3200)
    d.cap("Y esta es la app de su salón…","",1600)
    d.go("/?t=agenda-salon")
    d.cap("La agenda del día por estilista","La línea roja marca la hora actual",3000)
    d.click(pg.get_by_role("button",name="Nueva cita").first,1500,scroll=False)
    d.cap("Agenda una cita en segundos","Elige estilista, hora y servicio",2200)
    dlg=pg.locator("[role=dialog], .modal, dialog").first
    for t in ["Renata","Corte de dama"]:
        l=pg.get_by_text(t,exact=False).last
        if l.count() and l.is_visible(): d.click(l,800,scroll=False)
    nm=pg.get_by_placeholder("Cliente nueva").first
    if nm.count() and nm.is_visible():
        d.type(nm,"Sofía Ramírez")
        ag=pg.get_by_role("button",name="Agendar").last
        if ag.count() and ag.is_enabled(): d.click(ag,1800,scroll=False)
    d.cap("✓ La cita queda en la agenda de Renata","",3000)
    d.title("Fin de la demostración","OmniServ · tu app, armada a la medida de tu negocio",3800)

with sync_playwright() as p:
    br=p.chromium.launch(channel="chrome")
    tmp=tempfile.mkdtemp()
    ctx=br.new_context(viewport={"width":W,"height":H},record_video_dir=tmp,record_video_size={"width":W,"height":H},locale="es-MX")
    ctx.add_init_script(INIT)
    pg=ctx.new_page()
    try: run(Demo(pg))
    finally:
        ctx.close(); br.close()
    webm=glob.glob(tmp+"/*.webm")[0]
    subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(),"-y","-loglevel","error","-i",webm,"-ss","0.5","-c:v","libx264","-preset","slow","-crf","18","-pix_fmt","yuv420p","-r","30","-movflags","+faststart",OUT],check=True)
    print("ok",OUT)
