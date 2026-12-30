#!/usr/bin/env python3
"""HORNEA LOS CARTELES: dibuja los de carteles.js con Chrome, los junta en una sola textura y apunta dónde quedó cada uno.
Uso: python3 tools/letras/carteles.py [solo=CLAVE]      (pide playwright, pillow y Chrome)
Sale: assets/carteles/carteles.jpg y datos/rotulos.gd (no se edita a mano)."""
import io, json, os, sys, tempfile
from playwright.sync_api import sync_playwright
from PIL import Image

AQUI = os.path.dirname(os.path.abspath(__file__)); REPO = os.path.join(AQUI, "../..")
F = "file://" + os.path.realpath(os.path.join(REPO, "assets/fuentes"))
ANCHO, BORDE = 4096, 8
html = "<!DOCTYPE html><meta charset=utf-8><style>@font-face{font-family:PTN;font-weight:700;src:url(%s/PTSansNarrow-Bold.ttf)}@font-face{font-family:Yellowtail;src:url(%s/Yellowtail-Regular.ttf)}body{margin:0}svg{display:block}</style><body><script>%s</script>" % (
    F, F, "\n".join(open(os.path.join(AQUI, n)).read() for n in ("letras.js", "base.js", "carteles.js")))
solo = [a[5:] for a in sys.argv[1:] if a.startswith("solo=")]
hechos = []
with tempfile.TemporaryDirectory() as tmp, sync_playwright() as p:
    ruta = os.path.join(tmp, "c.html"); open(ruta, "w").write(html)
    b = p.chromium.launch(executable_path="/usr/bin/google-chrome" if os.path.exists("/usr/bin/google-chrome") else None, args=["--allow-file-access-from-files"])
    g = b.new_page(viewport={"width": 2100, "height": 1000}); g.on("pageerror", lambda e: print("ERROR", e)); g.goto("file://" + ruta)
    lista = g.evaluate("L.map(l=>l.slice(0,5))")
    for i, (clave, w, h, px, py) in enumerate(lista):
        if solo and clave not in solo: continue
        g.evaluate("""async i=>{document.body.innerHTML='<svg width=0 height=0 style="position:absolute">'+DEFS+'</svg><div id=c style="width:'+L[i][3]+'px;height:'+L[i][4]+'px;overflow:hidden">'+L[i][5]+'</div>';await document.fonts.load("700 20px PTN");await document.fonts.load("20px Yellowtail");
          for(const t of document.querySelectorAll('[data-mx]')){const m=+t.dataset.mx,w=t.getComputedTextLength();if(w>m)t.setAttribute('font-size',t.getAttribute('font-size')*m/w)}}""", i)
        hechos.append((clave, w, h, Image.open(io.BytesIO(g.locator("#c").screenshot())).convert("RGB")))
# hueco más alto posible para cada uno (línea del horizonte), de más ancho a más angosto
cielo = [0] * (ANCHO // 8); sitio = {}
for clave, w, h, im in sorted(hechos, key=lambda q: (-q[3].width, -q[3].height)):
    a, b_ = -(-(im.width + 2 * BORDE) // 8), -(-(im.height + 2 * BORDE) // 8) * 8
    y, x = min((max(cielo[i:i + a]), i) for i in range(len(cielo) - a + 1))
    sitio[clave] = (x * 8 + BORDE, y + BORDE); cielo[x:x + a] = [y + b_] * a
y, alto = 0, max(cielo)
total = (y + alto + 255) // 256 * 256
hoja = Image.new("RGB", (ANCHO, total), "#4a4438")
for clave, w, h, im in hechos:
    px, py = sitio[clave]; an, al = im.size
    # el borde se repite hacia afuera para que de lejos no se cuele el vecino
    hoja.paste(im.resize((an + 2 * BORDE, al + 2 * BORDE), Image.NEAREST), (px - BORDE, py - BORDE)); hoja.paste(im, (px, py))
sale = "/tmp/w/hoja.png" if solo else os.path.join(REPO, "assets/carteles/carteles.jpg")
os.makedirs(os.path.dirname(sale), exist_ok=True); hoja.save(sale, **({} if solo else dict(quality=93, subsampling=0))); print(sale, hoja.size, len(hechos))
if not solo:
    q = lambda s: json.dumps(s, ensure_ascii=False)
    with open(os.path.join(REPO, "datos/rotulos.gd"), "w") as f:
        f.write("extends RefCounted\n## Dónde está cada cartel pintado en assets/carteles/carteles.jpg. Lo escribe tools/letras/carteles.py: no editar a mano.\n\nconst HOJA := Vector2(%d, %d)\n\n## clave: [rectángulo en píxeles, tamaño real en metros]\nconst SITIO := {\n" % hoja.size)
        for clave, w, h, im in hechos:
            f.write("\t%s: [Rect2(%d, %d, %d, %d), Vector2(%g, %g)],\n" % (q(clave), *sitio[clave], *im.size, w, h))
        f.write("}\n")
