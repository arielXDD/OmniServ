import sys,pathlib
from playwright.sync_api import sync_playwright
src=pathlib.Path(sys.argv[1]).resolve(); out=sys.argv[2]
with sync_playwright() as p:
    b=p.chromium.launch(channel="chrome"); pg=b.new_page()
    pg.goto(src.as_uri()); pg.wait_for_timeout(800)
    pg.pdf(path=out,format="A4",print_background=True,prefer_css_page_size=True)
    pg.set_viewport_size({"width":794,"height":1123}); b.close()
