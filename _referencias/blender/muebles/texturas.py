# TEXTURAS DE LOS MUEBLES (23/12/2026), todas hechas por código: chapa de madera barnizada, tela y la
# lámina "impresos" (alfombras, hules, lomos de libros, diales, carteles, formularios, etiquetas...).
# Uso: python3 texturas.py <repo>. Escribe assets/muebles/texturas/*.jpg y regiones.json (dónde está cada dibujo).
import json, math, os, random, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageChops
from scipy.ndimage import gaussian_filter
R = sys.argv[1]
S = os.path.join(R, "assets/muebles/texturas/")
g = np.random.default_rng(5)
rnd = random.Random(5)


def ruido(n, sx, sy):
    a = gaussian_filter(g.standard_normal((n, n)), (sy, sx), mode="wrap")
    return (a - a.mean()) / a.std()


def guardar(a, nombre):
    Image.fromarray(np.clip(a, 0, 255).astype("uint8")).save(S + nombre, quality=90)


# --- chapa barnizada: clara y neutra (el tinte la hace nogal, cerezo o roble)
n = 1024
veta = ruido(n, 2.2, 90) * 9 + ruido(n, 9, 160) * 11 + ruido(n, 40, 120) * 8
y = np.arange(n) / n
x = np.arange(n) / n
onda = np.sin((x[None, :] * 9 + 0.05 * ruido(n, 60, 160)) * 2 * math.pi) * 7
gris = 205 + veta + onda
rayas = (ruido(n, 14, 0.7) > 2.9) * 30.0 + (ruido(n, 0.7, 14) > 3.0) * 25.0
mug = np.clip(ruido(n, 40, 40) - 0.6, 0, 2) * 14
gris = gris + rayas - mug
guardar(np.dstack([gris, gris * 0.955, gris * 0.89]), "chapa.jpg")
rug = np.clip(88 + ruido(n, 30, 30) * 22 + rayas * 2 + mug * 3, 50, 230)
guardar(np.dstack([np.full((n, n), 255), rug, np.zeros((n, n))]), "chapa_orm.jpg")
# --- tela: trama gruesa gastada
n = 512
u, v = np.meshgrid(np.arange(n), np.arange(n))
tr = np.sin(u * 2 * math.pi / 8) * np.sin(v * 2 * math.pi / 8) * 13 + np.where(((u // 8) + (v // 8)) % 2, 7, -7)
t = 205 + tr + ruido(n, 1, 1) * 6 + ruido(n, 30, 30) * 7 - np.clip(ruido(n, 22, 22) - 1.1, 0, 2) * 38
guardar(np.dstack([t, t * 0.985, t * 0.95]), "tela.jpg")
h = tr + ruido(n, 1, 1) * 3
gx, gy = np.roll(h, -1, 1) - np.roll(h, 1, 1), np.roll(h, -1, 0) - np.roll(h, 1, 0)
nn = np.dstack([-gx * 0.035, gy * 0.035, np.ones((n, n))])
nn /= np.linalg.norm(nn, axis=2, keepdims=True)
guardar(nn * 127 + 128, "tela_relieve.jpg")

# --- esmalte: la pintura blanca del juego (también nuestra) con el óxido más escaso, para lo que vivió bajo techo
en = np.asarray(Image.open(os.path.join(R, "assets/energia/texturas/pintura_blanca.jpg")).convert("RGB")).astype(float)
base = np.median(en.reshape(-1, 3), axis=0)
lejos = np.clip(np.abs(en - base).sum(2) / 260.0, 0, 1)
k = np.where(lejos > 0.62, 0.8, 0.45)[..., None]
k = np.asarray(Image.fromarray((k[..., 0] * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(2))).astype(float)[..., None] / 255
Image.fromarray(np.clip(base * (1 - k) + en * k, 0, 255).astype("uint8")).save(S + "esmalte.jpg", quality=90)

# ---------------------------------------------------------------- impresos
L = 4096
ALTO = 3072
lam = Image.new("RGB", (L, L), (120, 110, 95))
REG = {}
F = os.path.join(R, "assets/fuentes/")
ROJO, CREMA, OCRE, VERDE, CEL, HORM, OXI, NEG = "#a8261c", "#e6d9b8", "#c98f2b", "#5f7a63", "#8fb0b5", "#8d8a82", "#7a4426", "#1d1a18"


def f(t, cual="Pocalipto-Plan.ttf"):
    return ImageFont.truetype(F + cual, int(t * (1.18 if "Pocalipto-" in cual else 1)))   # la nuestra es más angosta: entra más grande


# La fuente del juego no trae letras rusas: las que se parecen a las nuestras se toman de ella y el resto se dibuja
# aquí a golpe de bloque (alto 1, ancho propio, trazo G), con el mismo peso.
IGUALES = dict(zip("АВЕКМНОРСТХУЁ", "ABEKMHOPCTXYE"))
G = 0.24
def lienzo(im):
    d = ImageDraw.Draw(im)
    d._image = im
    return d


def _r(x0, y0, x1, y1): return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
PROPIAS = {
    "Л": (0.86, [[(0.2, 0), (0.86, 0), (0.86, 1), (0.62, 1), (0.62, 0.2), (0.42, 0.2), (0.3, 0.86), (0.18, 1), (0, 1), (0, 0.8), (0.08, 0.8)]]),
    "Д": (0.96, [[(0.24, 0), (0.82, 0), (0.82, 0.8), (0.96, 0.8), (0.96, 1.16), (0.76, 1.16), (0.76, 1), (0.2, 1), (0.2, 1.16), (0, 1.16), (0, 0.8), (0.12, 0.8)], "-", [(0.44, 0.2), (0.6, 0.2), (0.6, 0.8), (0.34, 0.8)]]),
    "Б": (0.8, [_r(0, 0, G, 1), _r(0, 0, 0.74, 0.2), _r(0, 0.4, 0.7, 0.58), _r(0, 0.8, 0.7, 1), _r(0.56, 0.44, 0.8, 0.96)]),
    "Г": (0.68, [_r(0, 0, G, 1), _r(0, 0, 0.68, 0.2)]),
    "И": (0.86, [_r(0, 0, G, 1), _r(0.62, 0, 0.86, 1), [(0.62, 0.08), (0.62, 0.42), (G, 0.92), (G, 0.58)]]),
    "Ч": (0.8, [_r(0.56, 0, 0.8, 1), _r(0, 0, G, 0.52), _r(0.05, 0.42, 0.7, 0.62)]),
    "Ь": (0.78, [_r(0, 0, G, 1), _r(0, 0.4, 0.7, 0.58), _r(0, 0.8, 0.7, 1), _r(0.54, 0.44, 0.78, 0.96)]),
    "П": (0.84, [_r(0, 0, G, 1), _r(0.6, 0, 0.84, 1), _r(0, 0, 0.84, 0.2)]),
    "Ш": (1.12, [_r(0, 0, 0.22, 1), _r(0.45, 0, 0.67, 1), _r(0.9, 0, 1.12, 1), _r(0, 0.8, 1.12, 1)]),
    "З": (0.76, [_r(0, 0, 0.68, 0.2), _r(0.18, 0.4, 0.66, 0.58), _r(0, 0.8, 0.68, 1), _r(0.52, 0.05, 0.76, 0.95)]),
    "Ф": (1.0, [_r(0.38, -0.06, 0.62, 1.06), _r(0.04, 0.14, 0.96, 0.32), _r(0.04, 0.66, 0.96, 0.84), _r(0, 0.18, 0.22, 0.8), _r(0.78, 0.18, 1, 0.8)]),
    "№": (1.3, [_r(0, 0, 0.2, 1), _r(0.55, 0, 0.75, 1), [(0.2, 0.05), (0.2, 0.4), (0.55, 0.95), (0.55, 0.6)], _r(0.88, 0.2, 1.3, 0.62), "-", _r(1.0, 0.32, 1.18, 0.5)]),
}
PROPIAS["Щ"] = (1.24, PROPIAS["Ш"][1] + [_r(1.02, 0.8, 1.24, 1.16)])
PROPIAS["Ы"] = (1.1, PROPIAS["Ь"][1] + [_r(0.88, 0, 1.1, 1)])
PROPIAS["Ъ"] = (0.96, [[(x_ + 0.18, y_) for (x_, y_) in q] for q in PROPIAS["Ь"][1]] + [_r(0, 0, 0.3, 0.2)])
PROPIAS["Й"] = (0.86, PROPIAS["И"][1] + [_r(0.22, -0.24, 0.64, -0.1)])


def _ruso(d, xy, s, t, c, an, ancho):
    while True:
        cap = t * 0.72
        fu = f(t)
        w = [PROPIAS[q][0] * cap if q in PROPIAS else d.textlength(IGUALES.get(q, q), fu) for q in s]
        total = sum(w) + sum(0.13 * cap for q in s if q in PROPIAS)
        if not ancho or total <= ancho or t < 7:
            break
        t -= 1
    k = 4
    im = Image.new("L", (int((total + 8) * k), int(cap * 1.7 * k)), 0)
    dd = lienzo(im)
    x0, y0, fg = 4 * k, cap * 0.35 * k, f(t * k)
    for q, a in zip(s, w):
        if q in PROPIAS:
            v = 255
            for poli in PROPIAS[q][1]:
                if poli == "-":
                    v = 0
                    continue
                dd.polygon([(x0 + (px + 0.05) * cap * k, y0 + py * cap * k) for (px, py) in poli], fill=v)
            x0 += (a + 0.13 * cap) * k
        else:
            dd.text((x0, y0 + cap * k), IGUALES.get(q, q), 255, fg, "ls")
            if q == "Ё":
                for u_ in (0.12, 0.4):
                    dd.rectangle((x0 + u_ * cap * k, y0 - 0.26 * cap * k, x0 + (u_ + 0.2) * cap * k, y0 - 0.08 * cap * k), fill=255)
            x0 += a * k
    im = im.resize((im.width // k, im.height // k), Image.LANCZOS)
    x = xy[0] - (total / 2 + 4 if an[0] == "m" else 4)
    d._image.paste(Image.new("RGB", im.size, c), (int(x), int(xy[1] - cap * 0.85)), im)


def estrella(d, x, y, r, c, **k):
    d.polygon([(x + r * (1 if i % 2 == 0 else 0.4) * math.sin(i * math.pi / 5), y - r * (1 if i % 2 == 0 else 0.4) * math.cos(i * math.pi / 5)) for i in range(10)], fill=c)


def txt(d, xy, s, t, c=NEG, an="mm", cual="Pocalipto-Plan.ttf", ancho=None):
    if "Pocalipto-" not in cual and any("Ѐ" <= q <= "ӿ" or q == "№" for q in s):   # las nuestras ya traen ruso
        return _ruso(d, xy, s, t, c, an, ancho)
    if ancho:
        while t > 6 and max(d.textlength(q, f(t, cual)) for q in s.split("\n")) > ancho:
            t -= 1
    if "\n" in s:
        d.multiline_text(xy, s, c, f(t, cual), an, align="center" if an[0] == "m" else "left", spacing=t * 0.22)
    else:
        d.text(xy, s, c, f(t, cual), an)


estante = {"x": 0, "y": 0, "h": 0}


def gastar(im, k):
    a = np.asarray(im).astype(float)
    hh, ww = a.shape[:2]
    m = gaussian_filter(g.standard_normal((hh, ww)), 14)
    m = m / (m.std() + 1e-6)
    m2 = gaussian_filter(g.standard_normal((hh, ww)), 1.1)
    m2 /= m2.std()
    yy, xx = np.mgrid[0:hh, 0:ww]
    borde = np.minimum(np.minimum(xx, ww - xx), np.minimum(yy, hh - yy)) / (0.08 * min(hh, ww))
    s = 1 - k * (0.085 * np.clip(m, 0, 1.6) + 0.05 * np.abs(m2) + 0.25 * np.clip(1 - borde, 0, 1) ** 2)
    a = a * s[..., None] * np.array([1, 0.985, 0.95]) ** k
    lunar = (m2 > 2.6 - 0.3 * k)[..., None]
    a = np.where(lunar, a * 0.7 + 40, a)
    return Image.fromarray(np.clip(a, 0, 255).astype("uint8"))


def poner(clave, im, k=1.0):
    w, h_ = im.size
    if estante["x"] + w + 8 > L:
        estante.update(x=0, y=estante["y"] + estante["h"] + 8, h=0)
    if estante["y"] + h_ > L:
        raise SystemExit("no cabe " + clave)
    im = gastar(im.convert("RGB"), k)
    lam.paste(im, (estante["x"], estante["y"]))
    REG[clave] = ["impresos", estante["x"] / L, estante["y"] / L, (estante["x"] + w) / L, (estante["y"] + h_) / L, w / h_]
    estante["x"] += w + 8
    estante["h"] = max(estante["h"], h_)


def nuevo(w, h, c):
    im = Image.new("RGB", (w, h), c)
    return im, lienzo(im)


# --- alfombras (720x480)
def alfombra(c0, c1, c2, c3, sem):
    w, h = 720, 480
    im, d = nuevo(w, h, c0)
    for (m, c) in ((14, c2), (24, c0), (34, c1), (78, c3), (86, c0)):
        d.rectangle((m, m, w - m, h - m), fill=c)
    r = random.Random(sem)
    for i in range(20):                       # greca del borde
        for (yy) in (56, h - 56):
            xx = 62 + i * (w - 124) / 19
            d.polygon([(xx, yy - 17), (xx + 15, yy), (xx, yy + 17), (xx - 15, yy)], fill=c2 if i % 2 else c3)
            d.ellipse((xx - 5, yy - 5, xx + 5, yy + 5), fill=c0)
    for i in range(12):
        for xx in (56, w - 56):
            yy = 92 + i * (h - 184) / 11
            d.polygon([(xx, yy - 15), (xx + 17, yy), (xx, yy + 15), (xx - 17, yy)], fill=c2 if i % 2 else c3)
    cx, cy = w / 2, h / 2
    for (rx, ry, c) in ((250, 140, c1), (232, 126, c2), (205, 108, c0), (150, 84, c1), (120, 64, c3), (70, 40, c2), (34, 22, c0)):
        d.polygon([(cx + rx * math.cos(a) * (1 + 0.09 * math.cos(8 * a)), cy + ry * math.sin(a) * (1 + 0.09 * math.cos(8 * a))) for a in [i * math.pi / 60 for i in range(120)]], fill=c)
    for i in range(16):
        a = i * math.pi / 8
        xx, yy = cx + 178 * math.cos(a), cy + 96 * math.sin(a)
        d.ellipse((xx - 11, yy - 11, xx + 11, yy + 11), fill=c3)
        d.ellipse((xx - 5, yy - 5, xx + 5, yy + 5), fill=c1)
    for (sx, sy) in ((1, 1), (1, -1), (-1, 1), (-1, -1)):
        for k in range(5):
            xx, yy = cx + sx * (258 - k * 18), cy + sy * (136 - abs(k - 2) * 12)
            d.ellipse((xx - 12, yy - 12, xx + 12, yy + 12), fill=(c2, c3)[k % 2])
    a = np.asarray(im).astype(float)          # nudos
    yy, xx = np.mgrid[0:h, 0:w]
    a *= (0.86 + 0.14 * ((xx // 3 + yy // 3) % 2))[..., None] * (0.95 + 0.05 * np.sin(yy / 1.6))[..., None]
    return Image.fromarray(np.clip(a, 0, 255).astype("uint8"))


poner("alfombra_roja", alfombra("#5e1512", "#8d2019", "#d3b06a", "#23303d", 1), 1.2)
poner("alfombra_verde", alfombra("#26382f", "#43604c", "#cfae6c", "#7c241b", 2), 1.2)
poner("alfombra_azul", alfombra("#1f2c42", "#35506e", "#c9b98e", "#8a2b20", 3), 1.2)


# alfombra de los ciervos... con un oso que hace cola
im, d = nuevo(720, 480, "#4a1a14")
d.rectangle((30, 30, 690, 450), fill="#b98d4a")
d.rectangle((44, 44, 676, 436), fill="#31452f")
d.rectangle((44, 44, 676, 210), fill="#7f8f7a")
for i in range(26):
    x0 = 50 + i * 25
    hh = rnd.randint(70, 150)
    d.polygon([(x0 - 22, 250), (x0, 250 - hh), (x0 + 22, 250)], fill=("#22331f", "#2b4028")[i % 2])
d.ellipse((420, 60, 480, 120), fill="#d9b765")
for (bx, e) in ((170, 1.0), (330, 0.85), (480, 0.7)):
    d.ellipse((bx - 60 * e, 250, bx + 70 * e, 250 + 110 * e), fill="#5b3218")
    d.ellipse((bx + 30 * e, 210, bx + 95 * e, 210 + 65 * e), fill="#6b3d1f")
    d.ellipse((bx + 34 * e, 202, bx + 54 * e, 222), fill="#5b3218")
    d.ellipse((bx + 72 * e, 202, bx + 92 * e, 222), fill="#5b3218")
    d.ellipse((bx + 78 * e, 240, bx + 102 * e, 262), fill="#94643c")
    for q in (-45, -15, 25, 50):
        d.rectangle((bx + q * e, 330, bx + (q + 18) * e, 330 + 60 * e), fill="#4d2a14")
d.rectangle((585, 240, 655, 400), fill="#7a4426")
d.rectangle((597, 260, 643, 310), fill="#1d1a18")
txt(d, (620, 226), "ХЛЕБ", 24, CREMA)
poner("alfombra_osos", im, 1.3)
im, d = nuevo(560, 480, "#d8cdb4")
poner("hule_base", im.crop((0, 0, 40, 40)), 0.2)


def hule(c1, c2, tipo):
    im, d = nuevo(560, 480, c1)
    if tipo == "cuadros":
        for i in range(0, 560, 40):
            d.rectangle((i, 0, i + 19, 480), fill=c2)
        im2, d2 = nuevo(560, 480, c1)
        for j in range(0, 480, 40):
            d2.rectangle((0, j, 560, j + 19), fill=c2)
        im = Image.blend(im, im2, 0.5)
    else:
        for i in range(8):
            for j in range(7):
                x0, y0 = 35 + i * 70 + (35 if j % 2 else 0), 35 + j * 70
                for q in range(6):
                    a = q * math.pi / 3
                    d.ellipse((x0 + 13 * math.cos(a) - 9, y0 + 13 * math.sin(a) - 9, x0 + 13 * math.cos(a) + 9, y0 + 13 * math.sin(a) + 9), fill=c2)
                d.ellipse((x0 - 8, y0 - 8, x0 + 8, y0 + 8), fill=OCRE)
    d = lienzo(im)
    for _ in range(5):
        x0, y0 = rnd.randint(60, 480), rnd.randint(60, 400)
        d.ellipse((x0, y0, x0 + 62, y0 + 62), outline="#8a6a45", width=3)
    return im


poner("hule_rojo", hule("#e4dac2", ROJO, "cuadros"), 1.2)
poner("hule_azul", hule("#dfe0d6", "#4e7384", "cuadros"), 1.2)
poner("hule_flores", hule("#d9cda8", "#a8483a", "flores"), 1.2)


# --- lomos de libros: filas (720x170)
def lomos(iguales, sem):
    r = random.Random(sem)
    im, d = nuevo(720, 170, "#120e0b")
    x0, i = 0, 0
    while x0 < 716:
        w = 36 if iguales else r.randint(18, 46)
        hh = 8 if iguales else r.randint(4, 44)
        c = "#6e1b16" if iguales else r.choice(["#5b2018", "#2f4a42", "#6b5530", "#29384d", "#8a7a55", "#472b1c", "#7a6f63", "#20352a"])
        d.rectangle((x0 + 1, hh, x0 + w - 1, 170), fill=c)
        d.rectangle((x0 + 1, hh, x0 + 5, 170), fill="#1d0c0a")
        oro = "#cda44f"
        for yy in (hh + 14, hh + 19, 150):
            d.rectangle((x0 + 5, yy, x0 + w - 3, yy + 1), fill=oro)
        if iguales:
            txt(d, (x0 + w / 2 + 1, 62), "QUOTA", 9, oro)
            txt(d, (x0 + w / 2 + 1, 92), str(i + 1), 17, oro)
        else:
            t = Image.new("L", (110, 16), 0)
            lienzo(t).text((55, 8), r.choice(["PATIENCE", "FORMS", "TRACTOR", "QUEUES", "POTATO", "NORMS", "CEMENT", "BEETS", "SILENCE"]), 255, f(11), "mm")
            t = t.rotate(90, expand=True)
            im.paste(Image.new("RGB", t.size, oro), (int(x0 + w / 2 - 6), hh + 26), t)
        x0 += w
        i += 1
    return im


poner("lomos_iguales", lomos(True, 1), 0.8)
poner("lomos_varios", lomos(False, 2), 0.8)
poner("lomos_varios2", lomos(False, 3), 0.8)
for (k, c, a, b) in (("tapa_manual", "#6e1b16", "THE COMPLETE\nQUOTA", "VOL. 1 OF 58"), ("tapa_cocina", "#4d6a55", "100 DISHES\nOF POTATO", "(99 missing)"),
                     ("tapa_paciencia", "#2b3b52", "PATIENCE\nFOR BEGINNERS", "PART II: DELAYED")):
    im, d = nuevo(170, 240, c)
    d.rectangle((10, 10, 160, 230), outline="#cda44f", width=2)
    txt(d, (85, 88), a, 20, "#d9b565", ancho=140)
    estrella(d, 85, 150, 17, "#cda44f")
    txt(d, (85, 205), b, 13, "#d9b565", ancho=140)
    poner(k, im, 1)

# --- pantallas y diales
im, d = nuevo(400, 300, "#8b918c")
for i, c in enumerate(["#d8d8d0", "#b9b9a8", "#93a3a0", "#7f8c7b", "#6d6a72", "#5a4a4a", "#33343c", "#151515"]):
    d.rectangle((i * 50, 0, i * 50 + 50, 300), fill=c)
d.ellipse((90, 40, 310, 260), fill="#9da39c", outline="#e8e8e0", width=5)
d.rectangle((110, 95, 290, 145), fill="#151515")
txt(d, (200, 120), "PLEASE WAIT", 25, "#e8e8e0")
txt(d, (200, 170), "SINCE 1974", 21, "#151515")
estrella(d, 200, 215, 20, "#a8261c")
poner("carta_ajuste", im, 0.4)
im, d = nuevo(400, 300, "#26302f")
for i in range(0, 300, 5):
    d.line((0, i, 400, i), fill="#303c3a")
d.ellipse((120, 60, 280, 270), fill="#6f7a76")
d.rectangle((60, 220, 340, 300), fill="#4e5856")
d.ellipse((150, 80, 250, 200), fill="#a9b3ac")
d.rectangle((150, 70, 250, 100), fill="#39423f")
d.rectangle((0, 246, 400, 300), fill="#a8261c")
txt(d, (200, 273), "NOTHING HAPPENED. DETAILS AT NINE", 20, "#f0e6cc", ancho=380)
poner("noticiero", im, 0.3)
im, d = nuevo(420, 110, "#e0c88a")
for i in range(41):
    xx = 20 + i * 9.5
    d.line((xx, 60, xx, 60 - (22 if i % 5 == 0 else 11)), fill=NEG, width=2)
for i, s in enumerate(["ГИМН", "NEWS", "HYMN", "NOISE", "HYMN II"]):
    txt(d, (58 + i * 78, 80), s, 16)
txt(d, (210, 20), "ОЧЕРЕДЬ-3 · 5 WAVES · 1 STATION", 15, ROJO)
d.rectangle((280, 8, 283, 100), fill=ROJO)
poner("dial_radio", im, 0.6)
im, d = nuevo(300, 60, "#d9d2c0")
for i in range(4):
    txt(d, (40 + i * 73, 14), "0 · 1", 15, ROJO)
    d.ellipse((26 + i * 73, 26, 54 + i * 73, 54), outline=NEG, width=2)
poner("perillas_cocina", im, 0.8)


def reloj(marca, c):
    im, d = nuevo(256, 256, c)
    d.ellipse((4, 4, 252, 252), fill="#ece3cb", outline=NEG, width=5)
    for i in range(12):
        a = i * math.pi / 6 - math.pi / 2
        txt(d, (128 + 96 * math.cos(a), 128 + 96 * math.sin(a)), str(i or 12), 25)
    for i in range(60):
        a = i * math.pi / 30
        d.line((128 + 113 * math.cos(a), 128 + 113 * math.sin(a), 128 + 119 * math.cos(a), 128 + 119 * math.sin(a)), fill=NEG, width=2)
    txt(d, (128, 165), marca, 15, ROJO)
    d.line((128, 128, 82, 104), fill=NEG, width=9)
    d.line((128, 128, 165, 58), fill=NEG, width=6)
    d.ellipse((119, 119, 137, 137), fill=ROJO)
    return im


poner("reloj_pared", reloj("LATE", "#ece3cb"), 0.8)
poner("reloj_despertador", reloj("ПОДЪЁМ", "#ece3cb"), 0.8)
im, d = nuevo(256, 256, "#161412")
d.ellipse((6, 6, 250, 250), fill="#24211e", outline="#6b655c", width=4)
for i in range(10):
    a = math.radians(-60 - i * 30)
    xx, yy = 128 + 88 * math.cos(a), 128 + 88 * math.sin(a)
    d.ellipse((xx - 21, yy - 21, xx + 21, yy + 21), fill="#e6d9b8")
    txt(d, (xx, yy), str((i + 1) % 10), 24)
d.ellipse((78, 78, 178, 178), fill="#e6d9b8")
txt(d, (128, 128), "THEY\nLISTEN", 19, ROJO)
poner("disco_telefono", im, 0.5)
im, d = nuevo(256, 256, "#141210")
for r_ in range(124, 44, -4):
    d.ellipse((128 - r_, 128 - r_, 128 + r_, 128 + r_), fill="#1b1917" if r_ % 8 else "#0e0d0c")
d.ellipse((84, 84, 172, 172), fill=ROJO)
txt(d, (128, 110), "HYMN", 16, CREMA)
txt(d, (128, 146), "EXTENDED", 11, CREMA)
poner("disco_vinilo", im, 0.3)
im, d = nuevo(320, 320, "#5a3a20")
for i in range(8):
    for j in range(8):
        d.rectangle((16 + i * 36, 16 + j * 36, 51 + i * 36, 51 + j * 36), fill="#d9c394" if (i + j) % 2 == 0 else "#4a2c17")
poner("tablero", im, 0.8)
im, d = nuevo(256, 180, "#d8d2c2")
d.rectangle((8, 8, 248, 172), outline=NEG, width=3)
for i in range(11):
    a = math.radians(200 + i * 14)
    d.line((128 + 96 * math.cos(a), 140 + 96 * math.sin(a), 128 + 110 * math.cos(a), 140 + 110 * math.sin(a)), fill=NEG, width=3)
d.line((128, 140, 70, 62), fill=ROJO, width=5)
txt(d, (128, 158), "kg (approx.)", 17)
poner("dial_balanza", im, 0.7)


# --- carteles de pared (300x420)
def cartel(clave, fondo, hacer, arriba, abajo, ct=CREMA):
    im, d = nuevo(300, 420, fondo)
    hacer(d)
    if arriba:
        txt(d, (150, 42), arriba, 40, ct, ancho=270)
    if abajo:
        txt(d, (150, 372), abajo, 27, ct, ancho=276)
    d.rectangle((5, 5, 294, 414), outline=ct, width=3)
    poner(clave, im, 1.5)


def rayos(d, c1, cy=210):
    for i in range(0, 24, 2):
        a, b = i * math.pi / 12, (i + 1) * math.pi / 12
        d.polygon([(150, cy), (150 + 500 * math.cos(a), cy + 500 * math.sin(a)), (150 + 500 * math.cos(b), cy + 500 * math.sin(b))], fill=c1)


def persona(d, x0, y0, e, c, cara="#d8b48a"):
    d.rounded_rectangle((x0 - 34 * e, y0, x0 + 34 * e, y0 + 110 * e), 16 * e, fill=c)
    d.ellipse((x0 - 21 * e, y0 - 46 * e, x0 + 21 * e, y0 + 2 * e), fill=cara)
    d.pieslice((x0 - 26 * e, y0 - 58 * e, x0 + 26 * e, y0 - 8 * e), 180, 360, fill="#2b2420")


def c_cola(d):
    rayos(d, "#b8372a")
    for k in range(6):
        persona(d, 46 + k * 42, 220 - k * 9, 0.85, ("#33424a", "#5f7a63", "#7a4426")[k % 3])


cartel("cartel_cola", ROJO, c_cola, "JOIN THE LINE", "THEN ASK\nWHAT IT IS FOR")


def c_puno(d):
    rayos(d, "#d9a544")
    d.rounded_rectangle((105, 150, 200, 235), 20, fill=ROJO)
    for k in range(4):
        d.rounded_rectangle((104 + k * 24, 132, 126 + k * 24, 182), 9, fill=ROJO, outline="#6e1712", width=3)
    d.rectangle((120, 230, 185, 330), fill=ROJO)
    d.rounded_rectangle((192, 175, 216, 225), 9, fill=ROJO, outline="#6e1712", width=3)
    d.rectangle((90, 112, 215, 128), fill="#e8e2d0")


cartel("cartel_formulario", OCRE, c_puno, "FORM 27-B", "FILL IT IN.\nIT FULFILS YOU", "#3a130f")


def c_calla(d):
    d.ellipse((75, 100, 225, 300), fill="#d8b48a")
    d.pieslice((60, 80, 240, 240), 180, 360, fill=ROJO)
    d.ellipse((108, 175, 130, 187), fill=NEG)
    d.ellipse((170, 175, 192, 187), fill=NEG)
    d.rectangle((130, 247, 172, 254), fill="#7d2b22")
    d.rounded_rectangle((141, 212, 160, 330), 9, fill="#c79c72", outline="#7d5a3c", width=2)


cartel("cartel_calla", "#2d3f45", c_calla, "QUIET!", "THE WALLS ARE\nALSO TIRED")


def c_planta(d):
    rayos(d, "#7d9a80", 260)
    for x0 in (90, 200):
        d.polygon([(x0 - 42, 310), (x0 - 24, 170), (x0 + 24, 170), (x0 + 42, 310)], fill="#d9d2bf")
        d.ellipse((x0 - 40, 95, x0 + 36, 175), fill="#b9e07a")
    d.rectangle((0, 306, 300, 420), fill="#334536")


cartel("cartel_planta", VERDE, c_planta, "OUR ATOM", "IT GLOWS BECAUSE\nIT IS PROUD")


def c_papa(d):
    rayos(d, "#b8372a")
    d.ellipse((75, 130, 225, 310), fill="#9b7343")
    for (a, b) in ((110, 180), (180, 170), (150, 240), (120, 270), (190, 255)):
        d.ellipse((a, b, a + 12, b + 7), fill="#5c4022")
    estrella(d, 150, 100, 26, "#d9b04a")


cartel("cartel_papa", ROJO, c_papa, "POTATO", "BREAKFAST. LUNCH.\nCOUNTRY.")


def c_moneda(d):
    rayos(d, "#7ba0a6")
    d.ellipse((80, 130, 220, 270), fill="#d0a044", outline="#6b4c16", width=7)
    txt(d, (150, 200), "1", 92, "#6b4c16")
    persona(d, 60, 260, 0.7, ROJO)
    persona(d, 242, 260, 0.7, "#33424a")


cartel("cartel_moneda", CEL, c_moneda, "ONE COIN", "IT BELONGS TO ALL.\nHAND IT OVER.", "#25353a")


def c_dientes(d):
    d.rounded_rectangle((80, 130, 220, 270), 40, fill="#ece6d6")
    d.polygon([(95, 260), (125, 330), (145, 262)], fill="#ece6d6")
    d.polygon([(205, 260), (175, 330), (155, 262)], fill="#ece6d6")
    d.ellipse((112, 175, 128, 195), fill=NEG)
    d.ellipse((172, 175, 188, 195), fill=NEG)
    d.arc((118, 190, 182, 240), 20, 160, fill=NEG, width=5)


cartel("cartel_dientes", CEL, c_dientes, "ONE TOOTH", "IS ENOUGH\nFOR SOUP", "#25353a")


def c_escuela(d):
    rayos(d, "#e8c26d")
    d.rectangle((70, 130, 230, 300), fill="#22382c", outline="#6b4424", width=8)
    txt(d, (150, 195), "2 + 2 =", 34, "#e8e4d4")
    txt(d, (150, 250), "ASK", 40, "#e8e4d4")


cartel("cartel_escuela", OCRE, c_escuela, "LEARN", "THE ANSWER IS\nPROVIDED", "#3a130f")
# retrato oficial sin cara
im, d = nuevo(260, 340, "#6d5a3c")
d.rectangle((16, 16, 244, 324), fill="#c9b88f")
d.pieslice((40, 200, 220, 420), 180, 360, fill="#3d463f")
d.ellipse((85, 80, 175, 210), fill="#d8c49a")
d.pieslice((78, 62, 182, 160), 180, 360, fill="#4b433a")
txt(d, (130, 145), "FACE\nPENDING", 17, ROJO)
for k in range(4):
    estrella(d, 80 + k * 18, 262, 8, "#c98f2b")
txt(d, (130, 306), "LEADER (TBC)", 22, "#e6d9b8")
poner("retrato", im, 1.3)
im, d = nuevo(260, 340, "#8c7a55")
d.rectangle((12, 12, 248, 328), fill="#cdbf9c")
for (x0, e, c) in ((85, 0.9, "#4b4a42"), (165, 1.0, "#5b3b30"), (125, 0.6, "#7a705b")):
    persona(d, x0, 175 if e > 0.7 else 220, e, c, "#c4a884")
txt(d, (130, 304), "The family, minus 2", 24, "#1c120a", cual="PatrickHand-Regular.ttf")
poner("foto_familia", im, 1.6)
im, d = nuevo(300, 220, "#6d4c2c")
d.rectangle((16, 16, 284, 204), fill="#97a89f")
d.rectangle((16, 130, 284, 204), fill="#b99f55")
d.rectangle((60, 90, 120, 135), fill="#8d8a82")
d.rectangle((90, 60, 100, 92), fill="#7a4426")
d.rectangle((180, 100, 240, 128), fill=ROJO)
d.ellipse((172, 112, 200, 140), fill=NEG)
d.ellipse((226, 118, 248, 140), fill=NEG)
poner("cuadro_tractor", im, 1.3)
im, d = nuevo(300, 220, "#4d3a28")
d.rectangle((16, 16, 284, 204), fill="#5f7f8c")
d.rectangle((16, 110, 284, 204), fill="#335260")
for k in range(9):
    d.polygon([(20 + k * 32, 125), (36 + k * 32, 40 + (k * 37) % 40), (52 + k * 32, 125)], fill="#24392c")
d.polygon([(130, 150), (180, 150), (170, 165), (140, 165)], fill="#7a4426")
poner("cuadro_lago", im, 1.3)
im, d = nuevo(240, 330, CREMA)
d.rectangle((0, 0, 240, 90), fill=ROJO)
txt(d, (120, 32), "ДЕКАБРЬ", 30, CREMA)
txt(d, (120, 66), "MONTH 13", 22, CREMA)
for i in range(35):
    a, b = 24 + (i % 7) * 32, 120 + (i // 7) * 36
    txt(d, (a, b), str(i + 1), 16, ROJO if i % 7 == 6 else NEG)
    if i < 23:
        d.line((a - 9, b - 9, a + 9, b + 9), fill="#39506b", width=2)
txt(d, (120, 312), "WORK SATURDAY: ALL", 14, ROJO)
poner("calendario", im, 1.1)


# --- papeles (200x270)
def papel(clave, titulo, renglones, sello=None, c="#e2d8bd"):
    im, d = nuevo(200, 270, c)
    txt(d, (100, 24), titulo, 21, ancho=184)
    d.line((14, 40, 186, 40), fill=NEG, width=2)
    yy = 56
    for r_ in renglones:
        if r_ == "":
            d.line((16, yy + 6, 184, yy + 6), fill="#8a7f68")
        elif r_ == "[]":
            d.rectangle((18, yy, 30, yy + 12), outline=NEG, width=2)
            d.line((38, yy + 10, 180, yy + 10), fill="#8a7f68")
        else:
            txt(d, (16, yy + 6), r_, 14, an="lm", ancho=170)
        yy += 19
    if sello:
        t = Image.new("RGBA", (170, 60), (0, 0, 0, 0))
        dd = lienzo(t)
        dd.rectangle((3, 3, 166, 56), outline=(168, 38, 28, 230), width=4)
        dd.text((85, 30), sello, (168, 38, 28, 230), f(21), "mm")
        t = t.rotate(14, expand=True)
        im.paste(t, (12, 180), t)
    poner(clave, im, 1.2)


papel("form_27b", "FORM 27-B", ["Request to request", "", "Reason (none valid):", "", "", "[]", "[]", "[]", "Copies: 9", ""], "DENIED")
papel("form_muerte", "FORM 0", ["Declaration of", "being alive", "Bring 2 witnesses", "(also alive)", "", "[]", "[]", "", ""], "EXPIRED")
papel("form_cuota", "QUOTA SHEET", ["Potatoes ....... 140%", "Bolts ............. 212%", "Hope .............. n/a", "Shoes (left) .. 100%", "Shoes (right) .... 0%", "", "", ""], "FULFILLED")
papel("carta", "Dear comrade", ["", "", "", "", "", "", "", "", "", ""], None, "#ddd3b4")
papel("receta", "PRESCRIPTION", ["1. Tea", "2. More tea", "3. Stop asking", "", "", "", "Dr. ..............."], "NO STOCK", "#dfe4d8")
papel("lista_cola", "QUEUE LIST", ["1. Me", "2. Behind me", "3. Left for tea", "4. Dead (keep place)", "5.", "6.", "7.", "8.", "9."], None)
im, d = nuevo(300, 400, "#cfc6ac")
txt(d, (150, 34), "THE TRUTHISH", 36)
d.line((12, 60, 288, 60), fill=NEG, width=3)
txt(d, (150, 84), "PLANT HAS NOT EXPLODED AGAIN", 17, ROJO, ancho=272)
d.rectangle((20, 104, 180, 214), fill="#8c866f")
d.ellipse((60, 118, 120, 180), fill="#b6ae92")
for yy in range(108, 390, 9):
    for (a, b) in ((192, 284),) if yy < 220 else ((20, 100), (110, 190), (200, 284)):
        d.line((a, yy, b - rnd.randint(0, 14), yy), fill="#57513f", width=3)
poner("diario", im, 1.4)


# --- etiquetas de envases (260x130)
def etiqueta(clave, c, a, b, ct=CREMA, dib=None):
    im, d = nuevo(260, 130, c)
    d.rectangle((0, 8, 260, 14), fill=ct)
    d.rectangle((0, 116, 260, 122), fill=ct)
    if dib:
        estrella(d, 34, 65, 21, ct)
    txt(d, (146 if dib else 130, 52), a, 33, ct, ancho=190 if dib else 240)
    txt(d, (146 if dib else 130, 90), b, 16, ct, ancho=190 if dib else 240)
    poner(clave, im, 1.2)


etiqueta("et_pepinos", VERDE, "ПИКУЛИ", "PICKLES · 3 per family")
etiqueta("et_remolacha", "#6e1f33", "БОРЩ", "BEETS · again")
etiqueta("et_carne", ROJO, "MEAT?", "contents under review", dib=1)
etiqueta("et_leche", "#3f6f8c", "МОЛОКО", "MILK, IN THEORY", dib=1)
etiqueta("et_jabon", OCRE, "МЫЛО", "SOAP · do not eat", "#3a130f")
etiqueta("et_te", "#3c4a35", "ЧАЙ №36", "TEA · third use", dib=1)
etiqueta("et_vacio", HORM, "NOTHING", "NET WT. 0 g · STATE BRAND", "#1d1a18")
etiqueta("et_peligro", "#c9a02b", "ОПАСНО", "DANGER · probably", "#1d1a18")
etiqueta("et_pastillas", "#dcdccf", "ТАБЛЕТКИ", "for everything", ROJO)
etiqueta("et_nafta", "#5a5f45", "БЕНЗИН", "FUEL · NOT A DRINK")
etiqueta("et_cajon", "#8a6a42", "FRAGILE", "ALREADY BROKEN", "#1d1a18")
etiqueta("et_cajon2", "#8a6a42", "ПОМОЩЬ", "AID (to be returned)", "#1d1a18", dib=1)
# --- frentes grandes
im, d = nuevo(300, 480, "#93352a")
d.rectangle((18, 18, 282, 110), fill=CREMA)
txt(d, (150, 50), "ГАЗ-ВОДА", 40, ROJO, ancho=250)
txt(d, (150, 88), "SODA · ONE GLASS FOR ALL", 16, NEG, ancho=250)
for (i, s) in enumerate(["WATER ....... 1 kop.", "WITH SYRUP . 3 kop.", "WITH GLASS .. NO"]):
    d.rectangle((40, 135 + i * 50, 260, 172 + i * 50), fill="#d6cbb0")
    txt(d, (150, 154 + i * 50), s, 19)
d.rectangle((70, 310, 230, 440), fill="#1b1714")
txt(d, (150, 460), "WASH IT YOURSELF", 15, CREMA)
poner("frente_soda", im, 1.3)
im, d = nuevo(560, 100, ROJO)
txt(d, (280, 40), "КИОСК · KIOSK", 46, CREMA)
txt(d, (280, 80), "NEWSPAPERS · YESTERDAY'S AND OLDER", 17, CREMA)
poner("rotulo_kiosco", im, 1.2)
im, d = nuevo(360, 80, CREMA)
txt(d, (180, 40), "ТЕЛЕФОН", 48, ROJO)
poner("rotulo_telefono", im, 1.2)
im, d = nuevo(360, 120, "#39505a")
txt(d, (180, 42), "SOLD OUT", 48, CREMA)
txt(d, (180, 92), "COME BACK YESTERDAY", 22, CREMA)
poner("letrero_agotado", im, 1.2)
im, d = nuevo(360, 120, "#5f7a63")
txt(d, (180, 42), "ОБЕД", 48, CREMA)
txt(d, (180, 92), "LUNCH BREAK 9:00 - 17:00", 22, CREMA)
poner("letrero_almuerzo", im, 1.2)
im, d = nuevo(360, 120, ROJO)
txt(d, (180, 42), "NEXT WINDOW", 42, CREMA)
txt(d, (180, 92), "(there is one window)", 22, CREMA)
poner("letrero_ventanilla", im, 1.2)
im, d = nuevo(260, 380, "#ece8da")
yy, s, t = 52, ["Ш", "Б Ы", "Q U E", "W A I T", "C O M R A D", "I F Y O U R E A D", "T H I S Y O U W O R K"], 74
for q in s:
    txt(d, (130, yy), q, t, ancho=232)
    yy += t * 0.62 + 22
    t = max(13, t * 0.72)
poner("carta_ojos", im, 0.9)
im, d = nuevo(300, 400, "#e6dfc8")
txt(d, (150, 28), "THE COMRADE", 26, ROJO)
d.ellipse((120, 50, 180, 120), fill="#c98d72")
d.rounded_rectangle((95, 122, 205, 250), 24, fill="#c98d72")
d.rectangle((108, 250, 142, 380), fill="#b97a60")
d.rectangle((158, 250, 192, 380), fill="#b97a60")
for (x0, y0, a, s) in ((150, 85, 236, "ORDERS"), (135, 160, 40, "TEA"), (165, 200, 246, "POTATO"), (122, 320, 44, "QUEUEING")):
    d.line((x0, y0, a, y0 - 8), fill=NEG, width=2)
    txt(d, (a, y0 - 18), s, 16)
poner("lamina_cuerpo", im, 1)
im, d = nuevo(560, 300, "#25382d")
for _ in range(26):
    a, b = rnd.randint(0, 500), rnd.randint(0, 270)
    d.line((a, b, a + rnd.randint(30, 120), b + rnd.randint(-6, 6)), fill="#33493c", width=9)
im = im.filter(ImageFilter.GaussianBlur(5))
d = lienzo(im)
P = "PatrickHand-Regular.ttf"
txt(d, (280, 40), "Today's lesson: who asked?", 34, "#dfe2d6", cual=P)
txt(d, (170, 110), "2 + 2 = 4*", 46, "#dfe2d6", cual=P)
txt(d, (180, 160), "* 5 during campaign months", 20, "#dfe2d6", cual=P)
txt(d, (400, 215), "Ivan: 1 potato\nEveryone: 1 Ivan", 28, "#e0c98a", cual=P)
txt(d, (130, 250), "HOMEWORK: queue", 26, "#dfe2d6", cual=P)
poner("pizarra", im, 0.5)
im, d = nuevo(480, 320, "#a9bcbb")
r = random.Random(4)
for (cx, cy, e, c) in ((250, 140, 120, ROJO), (120, 200, 50, OCRE), (400, 230, 60, VERDE), (380, 70, 40, OCRE)):
    d.polygon([(cx + e * r.uniform(0.7, 1.25) * math.cos(a), cy + 0.7 * e * r.uniform(0.7, 1.2) * math.sin(a)) for a in [i * math.pi / 9 for i in range(18)]], fill=c, outline=NEG)
txt(d, (250, 140), "OURS", 44, CREMA)
txt(d, (120, 200), "ALSO OURS", 15, NEG)
txt(d, (400, 230), "OURS SOON", 15, CREMA)
txt(d, (380, 70), "NOT YET", 14, NEG)
txt(d, (240, 300), "MAP OF THE KNOWN WORLD", 20)
poner("mapa", im, 1.3)
im, d = nuevo(360, 260, "#cbbf9f")          # tablón de avisos
for (k, (a, b)) in enumerate([(12, 12), (128, 20), (244, 10), (18, 138), (134, 130), (246, 142)]):
    c = ["#e7dfc8", "#d9c98f", "#cfdcd6", "#e2c5b4", "#e7dfc8", "#d9d0b0"][k]
    d.rectangle((a, b, a + 102, b + 104), fill=c, outline="#9a8c6c")
    d.ellipse((a + 47, b + 4, a + 55, b + 12), fill=ROJO)
    txt(d, (a + 51, b + 44), ["LOST:\nmy place\nin line", "CHESS CLUB\none queen\nshared", "SMILE\ninspection\nTuesday", "SWAP: left\nboot for\nleft boot", "MEETING\nabout\nmeetings", "DO NOT\nREAD\nTHIS"][k], 15)
poner("tablon", im, 1)
im, d = nuevo(256, 64, "#c8b890")
for i in range(26):
    d.line((i * 10 + 3, 0, i * 10 + 3, 20 if i % 5 else 34), fill=NEG)
txt(d, (128, 48), "OBEDIENCE cm", 14)
poner("regla", im, 1)
for (k, c, s) in (("lata_a", ROJO, "СТАНДАРТ"), ("lata_b", "#466b7a", "RATION B")):
    etiqueta(k, c, s, "best before: yes", dib=1)
im, d = nuevo(200, 200, "#d8cfb9")
estrella(d, 100, 92, 62, ROJO)
txt(d, (100, 178), "MODEL WORKER", 17)
poner("diploma", im, 1)
im, d = nuevo(128, 128, "#b98a4a")
d.ellipse((3, 3, 125, 125), fill="#c99a55", outline="#6d4a1c", width=5)
txt(d, (64, 52), "1", 62, "#6d4a1c")
txt(d, (64, 98), "КОПЕЙКА", 15, "#6d4a1c")
poner("kopek", im, 1)
im, d = nuevo(64, 64, "#ffffff")
poner("blanco", im, 0)

for q in REG.values():
    q[2], q[4] = q[2] * L / ALTO, q[4] * L / ALTO
lam.crop((0, 0, L, ALTO)).save(S + "impresos.jpg", quality=90)
json.dump(REG, open(os.path.join(R, "_referencias/blender/muebles/regiones.json"), "w"), indent=0)
print("impresos: usado hasta y =", estante["y"] + estante["h"], "dibujos", len(REG))
