import sys, os, shutil, subprocess, glob
from playwright.sync_api import sync_playwright
import imageio_ffmpeg
OUT=sys.argv[1]; BASE="http://127.0.0.1:4173"
FF=imageio_ffmpeg.get_ffmpeg_exe()
CSS="""
#cap{position:fixed;left:12px;right:12px;bottom:18px;z-index:2147483647;background:rgba(15,23,42,.92);color:#fff;
font:600 17px/1.35 system-ui,sans-serif;padding:14px 16px;border-radius:16px;box-shadow:0 8px 30px rgba(0,0,0,.35);
transition:opacity .3s;pointer-events:none}
#cap small{display:block;font-weight:500;font-size:13px;opacity:.8;margin-top:4px}
#tap{position:fixed;width:44px;height:44px;margin:-22px 0 0 -22px;border-radius:50%;background:rgba(255,196,0,.55);
border:3px solid #ffb300;z-index:2147483646;pointer-events:none;transform:scale(.3);opacity:0;transition:all .35s}
"""
def prep(pg):
    pg.evaluate("""css=>{if(!document.getElementById('capcss')){const s=document.createElement('style');s.id='capcss';s.textContent=css;document.head.appendChild(s);
    const c=document.createElement('div');c.id='cap';c.style.opacity=0;document.body.appendChild(c);
    const t=document.createElement('div');t.id='tap';document.body.appendChild(t);}
    for(const b of document.querySelectorAll('button')){if(b.textContent.trim()==='Entendido')b.click()}}""",CSS)
def cap(pg,t,sub="",wait=2600):
    pg.evaluate("([t,s])=>{const c=document.getElementById('cap');c.innerHTML=t+(s?'<small>'+s+'</small>':'');c.style.opacity=1}",[t,sub]); pg.wait_for_timeout(wait)
def tap(pg,loc,wait=1300):
    loc.scroll_into_view_if_needed(); pg.wait_for_timeout(500)
    b=loc.bounding_box(); x=b['x']+b['width']/2; y=b['y']+b['height']/2
    pg.evaluate("([x,y])=>{const t=document.getElementById('tap');t.style.left=x+'px';t.style.top=y+'px';t.style.opacity=1;t.style.transform='scale(1)';setTimeout(()=>{t.style.opacity=0;t.style.transform='scale(.3)'},450)}",[x,y])
    pg.wait_for_timeout(250)
    try: loc.click(timeout=4000)
    except Exception: loc.click(force=True,timeout=4000)
    pg.wait_for_timeout(wait)
def scroll(pg,y,wait=900):
    pg.evaluate("y=>window.scrollTo({top:y,behavior:'smooth'})",y); pg.wait_for_timeout(wait)
def go(pg,url):
    pg.goto(BASE+url); pg.wait_for_timeout(1800); prep(pg)

def total(pg):
    el=pg.locator("text=Total al mes").first
    el.scroll_into_view_if_needed(); pg.evaluate("window.scrollBy({top:200,behavior:'smooth'})"); pg.wait_for_timeout(900)

def abarrotes(pg):
    go(pg,"/")
    cap(pg,"👋 Ana tiene una tienda de abarrotes","Así arma su propia app de OmniServ",3000)
    go(pg,"/?plan")
    cap(pg,"Paso 1 · ¿Qué tan grande es tu negocio?","Ana elige el plan Emprendedor: 1 usuario, 1 sucursal")
    tap(pg,pg.locator("button.scale-btn",has_text="Emprendedor"))
    scroll(pg,pg.locator("text=Giro o paquete especializado").first.evaluate("e=>e.getBoundingClientRect().top+scrollY-90"))
    cap(pg,"Paso 2 · ¿A qué se dedica?","Elige el paquete Abarrotes: ya trae caja, inventario, caducidades y más")
    g=pg.get_by_role("button",name="Abarrotes Mostrador",exact=False).first
    g.evaluate("e=>e.scrollIntoView({inline:'center',block:'nearest',behavior:'smooth'})"); pg.wait_for_timeout(900)
    tap(pg,g,1800)
    inc=pg.locator("p.included").first; inc.scroll_into_view_if_needed(); pg.wait_for_timeout(600)
    cap(pg,"El paquete incluye estas funciones","…con 10 % de descuento por ser de su giro",3200)
    cap(pg,"Paso 3 · Agrega lo que te falte","Ana quiere avisar a sus clientes por WhatsApp")
    tap(pg,pg.locator("div.card.compact",has_text="Avisos por WhatsApp").first,1500)
    cap(pg,"✅ Agregado: Avisos por WhatsApp / SMS","Cada función suma su precio al mes",2400)
    total(pg)
    cap(pg,"💰 Así queda su membresía","Subtotal, IVA y total al mes, al momento",3500)
    tap(pg,pg.locator("button",has_text="Anual").first,1200)
    cap(pg,"Si paga anual, ve el precio con descuento","Puede cambiarlo cuando quiera",2800)
    go(pg,"/?t=pos-mostrador")
    cap(pg,"📱 Y esta es la app que recibe","Caja de mostrador: escanea, cobra y da cambio",3500)
    cap(pg,"Toca los productos que lleva el cliente","",1600)
    for n in ["Bolillo","Concha","Bolillo","Concha"]:
        l=pg.get_by_text(n,exact=True).first
        if l.count(): tap(pg,l,700)
    cap(pg,"El total se suma solo, con IVA","",2400)
    tap(pg,pg.get_by_role("button",name="Cobrar",exact=True).first,1500)
    cap(pg,"Efectivo, tarjeta o transferencia con QR","El cliente paga con un billete de $50",2400)
    l=pg.get_by_text("$50",exact=True).first
    if l.count(): tap(pg,l,1500)
    cap(pg,"La app le dice el cambio que debe dar","",3200)
    scroll(pg,0); cap(pg,"OmniServ · tu app, armada a tu medida","omniserv · Arma tu plan",3200)

def salon(pg):
    go(pg,"/")
    cap(pg,"✂️ Valeria tiene un salón de belleza","Así arma su app paso a paso",3000)
    go(pg,"/?plan")
    cap(pg,"Paso 1 · Tamaño del negocio","Tiene 2 estilistas: elige Estándar (2 usuarios)")
    tr=pg.locator("button.scale-btn",has_text="Estándar")
    tr.evaluate("e=>e.scrollIntoView({inline:'center',block:'nearest',behavior:'smooth'})"); pg.wait_for_timeout(800)
    tap(pg,tr)
    cap(pg,"Paso 2 · Arma su paquete a la carta","Escoge solo lo que usa un salón",2600)
    scroll(pg,pg.locator("text=Módulos y servicios adicionales").first.evaluate("e=>e.getBoundingClientRect().top+scrollY-80"))
    for name,msg in [("Agenda y citas","Agenda para las citas de cada estilista"),("Caja y mostrador","Cobrar los servicios"),("Clientes y CRM","La ficha de cada clienta")]:
        cap(pg,"➕ "+name,msg,1400)
        tap(pg,pg.locator("div.card.compact",has_text=name).first,1100)
    cap(pg,"Paso 3 · Funciones para sus clientas","Que reserven solas y les llegue el recordatorio",2200)
    for name in ["Avisos por WhatsApp","Reseñas y calificaciones"]:
        tap(pg,pg.locator("div.card.compact",has_text=name).first,1100)
    total(pg)
    cap(pg,"💰 Su membresía al mes","Solo paga lo que eligió",3500)
    go(pg,"/?t=agenda-salon")
    cap(pg,"📱 Y esta es la app de su salón","La agenda del día por estilista",3500)
    b=pg.locator("button",has_text="Nueva cita").first
    if b.count(): tap(pg,b,1800); cap(pg,"Agenda una cita en segundos","",2600)
    go(pg,"/?t=agenda-salon")
    cap(pg,"OmniServ · tu app, armada a tu medida","omniserv · Arma tu plan",3200)

with sync_playwright() as p:
    b=p.chromium.launch(channel="chrome")
    for name,fn in [("abarrotes",abarrotes),("salon",salon)]:
        d=os.path.join(OUT,"raw_"+name); shutil.rmtree(d,ignore_errors=True)
        ctx=b.new_context(viewport={"width":390,"height":844},device_scale_factor=2,is_mobile=True,has_touch=True,
            record_video_dir=d,record_video_size={"width":780,"height":1688},locale="es-MX")
        pg=ctx.new_page()
        try: fn(pg)
        finally: ctx.close()
        webm=glob.glob(d+"/*.webm")[0]
        mp4=os.path.join(OUT,f"video_{name}.mp4")
        subprocess.run([FF,"-y","-loglevel","error","-i",webm,"-ss","0.8","-c:v","libx264","-pix_fmt","yuv420p","-crf","20","-movflags","+faststart",mp4],check=True)
        print("ok",mp4)
    b.close()
