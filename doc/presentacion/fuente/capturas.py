import sys
from playwright.sync_api import sync_playwright
OUT=sys.argv[1]; B="http://127.0.0.1:4173"
def ok(pg):
    pg.evaluate("()=>{for(const b of document.querySelectorAll('button')) if(b.textContent.trim()==='Entendido') b.click()}")
with sync_playwright() as p:
    br=p.chromium.launch(channel="chrome")
    pg=br.new_page(viewport={"width":390,"height":844},device_scale_factor=2,is_mobile=True,has_touch=True,locale="es-MX")
    def shot(n): pg.wait_for_timeout(700); pg.screenshot(path=f"{OUT}/{n}.png")
    def go(u): pg.goto(B+u); pg.wait_for_timeout(1800); ok(pg)
    go("/"); shot("galeria")
    go("/?plan"); pg.locator("button.scale-btn",has_text="Emprendedor").click(); shot("plan1")
    g=pg.get_by_role("button",name="Abarrotes Mostrador").first; g.scroll_into_view_if_needed(); g.click()
    pg.locator("text=Giro o paquete especializado").first.evaluate("e=>scrollTo(0,e.getBoundingClientRect().top+scrollY-70)"); shot("plan2")
    c=pg.locator("div.card.compact",has_text="Avisos por WhatsApp").first; c.click(); c.evaluate("e=>scrollTo(0,e.getBoundingClientRect().top+scrollY-300)"); shot("plan3")
    pg.locator("text=Total al mes").first.evaluate("e=>scrollTo(0,e.getBoundingClientRect().top+scrollY-560)"); shot("plan4")
    for n,u in [("salon","/?t=agenda-salon"),("mostrador","/?t=pos-mostrador"),("restaurante","/?t=pos-restaurante"),("inventario","/?t=inventario-movil")]:
        go(u); shot(n)
    go("/?t=agenda-salon"); pg.get_by_role("button",name="Nueva cita").first.click(); shot("salon2")
    go("/?t=pos-mostrador")
    for n in ["Bolillo","Concha","Concha"]: pg.get_by_text(n,exact=True).first.click(); pg.wait_for_timeout(300)
    pg.get_by_role("button",name="Cobrar",exact=True).first.click(); pg.wait_for_timeout(500)
    pg.get_by_text("Transferencia",exact=True).first.click(); shot("mostrador2")
    go("/?t=pos-restaurante"); 
    try: pg.get_by_text("5",exact=True).first.click(timeout=4000)
    except Exception: pass
    shot("restaurante2")
    go("/?t=inventario-movil")
    pg.evaluate("()=>{for(const b of document.querySelectorAll('button,a')) if(b.textContent.includes('Ver demostraci')){b.click();return}}")
    pg.wait_for_timeout(4000); pg.evaluate("scrollTo(0,560)"); shot("inventario2")
    br.close()
