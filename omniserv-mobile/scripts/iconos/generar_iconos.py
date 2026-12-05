"""Íconos de la app por plantilla (D.16): un color y un dibujo por giro.
Genera android/app/src/main/res/mipmap-*/ic_launcher[_<plantilla>].png.
Uso (desde omniserv-mobile, con Python + playwright y Chrome):  python scripts/iconos/generar_iconos.py
Los dibujos son de Lucide (licencia ISC), los mismos que usa la web."""
import base64, pathlib, re
from playwright.sync_api import sync_playwright

RAIZ = pathlib.Path(__file__).resolve().parents[2]
WEB = RAIZ.parent / "omniserv-web"
RES = RAIZ / "android/app/src/main/res"
DENS = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}

def lucide(nombre):
    f = next(WEB.glob(f"node_modules/.pnpm/lucide-svelte@*/node_modules/lucide-svelte/dist/icons/{nombre}.svelte"))
    nodos = re.search(r"const iconNode = (\[.*?\]);", f.read_text(encoding="utf-8"), re.S).group(1)
    import json
    out = ""
    for tag, attrs in json.loads(nodos):
        out += "<%s %s/>" % (tag, " ".join(f'{k}="{v}"' for k, v in attrs.items()))
    return out

# plantilla: (fondo, color del dibujo, dibujo)
ICONOS = {
    "salon": ("#8a6a3f", "#ffffff", "scissors"),
    "mostrador": ("#f2c40f", "#14161a", "store"),
    "restaurante": ("#1f2421", "#f0a33a", "utensils-crossed"),
    "inventario": ("#9be16a", "#14161a", "package"),
}

def html(fondo, cuerpo):
    return f"""<html><body style="margin:0;background:transparent">
<div style="width:512px;height:512px;border-radius:112px;background:{fondo};display:flex;align-items:center;justify-content:center;overflow:hidden">{cuerpo}</div></body></html>"""

with sync_playwright() as p:
    b = p.chromium.launch(channel="chrome")
    pg = b.new_page(viewport={"width": 512, "height": 512})
    trabajos = {}
    for k, (fondo, tinta, dibujo) in ICONOS.items():
        svg = f'<svg width="300" height="300" viewBox="0 0 24 24" fill="none" stroke="{tinta}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">{lucide(dibujo)}</svg>'
        trabajos["ic_launcher_" + k] = html(fondo, svg)
    # App general: el logo de OmniServ en blanco sobre azul marino.
    logo = base64.b64encode((WEB / "public/apple-touch-icon.png").read_bytes()).decode()
    trabajos["ic_launcher"] = html("#0f172a", f'<img src="data:image/png;base64,{logo}" style="width:360px;height:360px;filter:invert(1);mix-blend-mode:screen">')
    for nombre, doc in trabajos.items():
        for dens, px in DENS.items():
            pg.set_viewport_size({"width": 512, "height": 512})
            pg.set_content(doc)
            pg.evaluate(f"document.body.style.zoom={px/512}")
            d = RES / f"mipmap-{dens}"
            d.mkdir(parents=True, exist_ok=True)
            pg.screenshot(path=str(d / f"{nombre}.png"), clip={"x": 0, "y": 0, "width": px, "height": px}, omit_background=True)
        print("ok", nombre)
    b.close()
