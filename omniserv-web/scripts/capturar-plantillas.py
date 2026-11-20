"""Captura cada plantilla real abierta y la guarda como miniatura para el catálogo de la galería.

Uso (con `pnpm dev` corriendo): python scripts/capturar-plantillas.py [id ...]
Salida: public/plantillas/<id>.webp. Vuelve a correrlo cuando cambie el diseño de una plantilla.
"""
import io, sys
from pathlib import Path
from PIL import Image
from playwright.sync_api import sync_playwright

URL = 'http://localhost:5173'
OUT = Path(__file__).resolve().parent.parent / 'public' / 'plantillas'
# Tamaño de pantalla con que se abre cada tipo y ancho final de la miniatura (2x lo que ocupa en la tarjeta).
VIEW = {'phone': ({'width': 390, 'height': 760}, 240), 'web': ({'width': 1280, 'height': 780}, 520)}


def open_gallery(pg):
    pg.goto(URL)
    pg.get_by_text('Ver Plantillas').first.click()
    pg.wait_for_selector('.card[data-id]')


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    only = set(sys.argv[1:])
    with sync_playwright() as p:
        b = p.chromium.launch()
        pg = b.new_page(viewport=VIEW['web'][0])
        open_gallery(pg)
        cards = pg.eval_on_selector_all('.card[data-id]', "els => els.map(e => [e.dataset.id, e.querySelector('.card-dev').textContent.includes('Teléfono') ? 'phone' : 'web'])")
        b.close()
        for tid, surface in cards:
            if only and tid not in only:
                continue
            vp, width = VIEW[surface]
            b = p.chromium.launch()
            pg = b.new_page(viewport=vp, device_scale_factor=1)
            pg.add_init_script("localStorage.setItem('omniserv-galeria-tema','light');localStorage.setItem('omniserv-aviso-cookies','1')")
            pg.add_init_script("localStorage.setItem('omniserv.app.%s', JSON.stringify({splashOnOpen:false}))" % tid)  # sin pantalla de arranque en la miniatura
            open_gallery(pg)
            pg.locator(f'.card[data-id="{tid}"]').click()
            pg.wait_for_selector('.gal', state='detached')
            pg.wait_for_timeout(1200)  # fuentes, imágenes y animaciones de entrada
            demo = pg.get_by_text('Ver demostración: Inventario')
            if demo.count():  # el inventario móvil arranca sin módulos: se abre su demo
                demo.first.click()
                pg.wait_for_timeout(9000)  # instalación simulada (~3 s) y que se cierre su aviso (5 s)
            # Fuera de la miniatura: el botón flotante del editor y el marco/barra de estado propios
            # (la tarjeta ya dibuja su celular).
            pg.add_style_tag(content='.studio-launcher,.launcher{display:none!important}'
                             '.device-frame{border:0!important;border-radius:0!important;box-shadow:none!important}'
                             '.device-frame>.status-bar{display:none!important}')
            pg.wait_for_timeout(200)
            # Si la plantilla trae su propio editor, solo se captura la app (no el panel de ajustes).
            app = pg.locator('.canvas-content, .device-frame').first
            png = app.screenshot() if app.count() else pg.screenshot()
            img = Image.open(io.BytesIO(png)).convert('RGB')
            img = img.resize((width, round(img.height * width / img.width)), Image.LANCZOS)
            img.save(OUT / f'{tid}.webp', 'WEBP', quality=78, method=6)
            print(f'{tid:20} {surface:5} {img.size} {(OUT / f"{tid}.webp").stat().st_size // 1024} KB')
            b.close()


main()
