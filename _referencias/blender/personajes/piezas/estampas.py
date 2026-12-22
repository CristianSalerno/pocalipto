"""Estampas de las remeras: dibujos propios, serigrafía gastada y cuarteada.  python3 estampas.py   →  estampa_<nombre>.png (4:3, con transparencia)"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from ropa_textura import ruido, SALE
from ropa_tela import suave

LETRA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../../assets/fuentes/RussoOne-Regular.ttf")
AN, AL, X = 1024, 768, 2                    # se dibuja al doble y se achica


class Dibujo:
    def __init__(s): s.im = Image.new("RGBA", (AN * X, AL * X), (0, 0, 0, 0)); s.d = ImageDraw.Draw(s.im)
    def texto(s, t, y, ancho, alto, color, borde=None, arco=0., inclina=0.):
        """Renglón centrado, estirado a ancho x alto; arco = cuánto suben las puntas (px)."""
        f = ImageFont.truetype(LETRA, 300); m = 60 if borde else 0; c = f.getbbox(t) if hasattr(f, "getbbox") else (0, 0) + f.getsize(t); im = Image.new("RGBA", (c[2] - c[0] + 40, c[3] - c[1] + 40), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
        if borde: d.text((20 - c[0], 20 - c[1]), t, font=f, fill=borde, stroke_width=16, stroke_fill=borde)
        d.text((20 - c[0], 20 - c[1]), t, font=f, fill=color); im = im.resize((int(ancho * X), int(alto * X)), Image.LANCZOS); a = np.asarray(im).astype(float); h, w = a.shape[:2]; x0 = (AN * X - w) // 2; k = np.linspace(-1, 1, w); dy = (-arco * X * k ** 2 + inclina * X * k).astype(int); s_ = np.array(s.im).astype(float)
        for i in range(w):
            y0 = int(y * X) + dy[i]; q = a[max(0, -y0):, i]; y0 = max(y0, 0); q = q[:s_.shape[0] - y0]; z = s_[y0:y0 + len(q), x0 + i]; al = q[:, 3:] / 255.; na = al * 255 + z[:, 3:] * (1 - al); z[:, :3] = np.where(na > 0, (q[:, :3] * al * 255 + z[:, :3] * z[:, 3:] * (1 - al)) / np.maximum(na, 1), 0); z[:, 3:] = na
        s.im = Image.fromarray(np.clip(s_, 0, 255).astype(np.uint8)); s.d = ImageDraw.Draw(s.im)
    def ovalo(s, x, y, a, b, color, giro=0.):
        t = np.linspace(0, 2 * np.pi, 90); c, q = np.cos(giro), np.sin(giro); u, v = a * np.cos(t), b * np.sin(t); s.d.polygon([((x + i * c - j * q) * X, (y + i * q + j * c) * X) for i, j in zip(u, v)], fill=color)
    def linea(s, p, ancho, color):
        s.d.line([(a * X, b * X) for a, b in p], fill=color, width=int(ancho * X), joint="curve")
        for a, b in (p[0], p[-1]): s.ovalo(a, b, ancho / 2, ancho / 2, color)
    def caja(s, x, y, w, h, r, color): s.d.rounded_rectangle([x * X, y * X, (x + w) * X, (y + h) * X], r * X, fill=color)
    def guardar(s, nombre, semilla, gasto=.5):
        a = np.asarray(s.im.resize((AN, AL), Image.LANCZOS)).astype(float) / 255; n = lambda e, k, o=3: ruido(AN, e, semilla + k, o)[:AL]
        g1, g2 = np.abs(n(34, 1) - .5), np.abs(n(15, 2) - .5); zona = suave(.42, .68, n(170, 3)); grieta = np.maximum(suave(.020, .006, g1), .8 * suave(.026, .008, g2) * zona); pelado = suave(.60, .68, n(26, 4, 4) * .6 + zona * .28); trama = .5 + .5 * np.sin(np.arange(AN) * 2 * np.pi / 5)[None]
        al = a[..., 3] * (1 - gasto * 1.5 * np.clip(grieta, 0, .66)) * (1 - np.clip(gasto * 1.7, 0, .92) * pelado) * (.93 - .10 * trama * zona); c = a[..., :3] * (.93 + .14 * n(60, 5)[..., None])
        lleno = a[..., 3] < .02; c[lleno] = a[a[..., 3] > .5][:, :3].mean(0)               # el color sigue por fuera: sin borde oscuro al achicar
        Image.fromarray((np.clip(np.dstack([c, al]), 0, 1) * 255 + .5).astype(np.uint8), "RGBA").save(os.path.join(SALE, f"estampa_{nombre}.png")); print("estampa", nombre)


def critical():
    s = Dibujo(); ro, cr, os_ = (206, 58, 40, 255), (240, 226, 192, 255), (38, 30, 32, 255); c = np.array([AN / 2, 390]); r = np.random.RandomState(4); p = []
    for i in range(36): a = i * np.pi / 18 + r.uniform(-.05, .05); k = (1.0 if i % 2 == 0 else .66) * r.uniform(.9, 1.06); p.append(((c[0] + np.cos(a) * 490 * k) * X, (c[1] + np.sin(a) * 350 * k) * X))
    s.d.polygon(p, fill=(232, 164, 52, 255)); s.texto("CRITICAL", 270, 960, 235, ro, os_, arco=26, inclina=-26); s.texto("x2", 520, 170, 110, cr, os_, inclina=-5); s.guardar("critical", 3, .42)


def siesta():
    """Una papa dormida en un sillón: segundo puesto en el torneo de siesta."""
    s = Dibujo(); n, na, cr, pa, ps = (36, 34, 44, 255), (226, 122, 48, 255), (240, 226, 192, 255), (203, 156, 92, 255), (168, 118, 66, 255); s.texto("TORNEO DE SIESTA", 62, 940, 120, na, n, arco=-34)
    for m, co in ((9, n), (0, (74, 128, 122, 255))): s.caja(262 - m, 300 - m, 500 + 2 * m, 230 + 2 * m, 60, co); s.caja(200 - m, 400 - m, 120 + 2 * m, 180 + 2 * m, 46, co); s.caja(704 - m, 400 - m, 120 + 2 * m, 180 + 2 * m, 46, co); s.caja(262 - m, 480 - m, 500 + 2 * m, 100 + 2 * m, 26, co)
    s.ovalo(515, 435, 199, 122, n, -.12); s.ovalo(515, 435, 190, 113, pa, -.12); s.ovalo(540, 478, 150, 60, ps, -.12); s.ovalo(520, 452, 172, 78, pa, -.12)
    for x, y in ((390, 470), (640, 380), (600, 500), (460, 515), (655, 440)): s.ovalo(x, y, 9, 6, ps, .4)
    for x in (445, 540): s.linea([(x - 26, 412), (x - 12, 424), (x + 12, 424), (x + 26, 410)], 9, n)
    s.ovalo(500, 474, 30, 22, n); s.ovalo(500, 484, 18, 10, (190, 70, 62, 255)); s.linea([(524, 484), (534, 506), (532, 528)], 11, (150, 196, 214, 255)); s.linea([(345, 470), (300, 520), (290, 560)], 15, n); s.linea([(690, 415), (742, 440), (760, 400)], 15, n)
    for x, y, k in ((706, 338, 17), (764, 300, 23), (838, 256, 32)): s.linea([(x - k, y - k), (x + k, y - k), (x - k, y + k), (x + k, y + k)], 19, n); s.linea([(x - k, y - k), (x + k, y - k), (x - k, y + k), (x + k, y + k)], 9, cr)
    s.texto("SEGUNDO PUESTO", 612, 860, 112, (74, 128, 122, 255), n); s.guardar("siesta", 9, .28)


if __name__ == "__main__": critical(); siesta()
