"""Pintura de la ropa de abrigo (1024 px; claro, para que el color de la prenda la tiña).  python3 invierno_textura.py [nombres] --> CARPETA
Zonas: 0 (rojo) = color 2, 1 (verde) = color 3, 2 (azul) = sin teñir."""
import sys, os
from ropa_textura import *
CARPETA = "/private/tmp/ropa_cache/tex_inv"; os.makedirs(CARPETA, exist_ok=True); S = 1024
CREMA, TIZA, OXIDO, NEGRO = (.80, .72, .58), (.93, .90, .84), (.42, .25, .15), (.10, .10, .11)


def franja(y0, y1, x0=0, x1=S, n=60): return np.stack([np.linspace(x0, x1, n), np.linspace(y0, y1, n)], -1)
def linea(L, x0, y0, x1, y1): return np.stack([np.linspace(x0, x1, 40), np.linspace(y0, y1, 40)], -1)


def boton(L, c, metal=False, agujeros=4):
    d = np.hypot(L.x - 28, L.y - 992); m = suave(23, 21, d); L.zona(m, 2); L.mezclar(m, c); L.alto += m * (3 - 1.6 * suave(15, 12, d)); L.rug = L.rug * (1 - m) + m * (.35 if metal else .5); L.metal = np.maximum(L.metal, m * (.8 if metal else 0))
    if metal:   # estrella gastada
        a = np.arctan2(L.y - 992, L.x - 28); e = suave(1.5, -1.5, d - (7.5 + 5 * np.cos(5 * (a + np.pi / 2)))); L.alto += e * 2; L.multiplicar(e * .4, (.5, .4, .3)); return
    for k in range(agujeros): q = k * np.pi / 2 + .78; h = np.exp(-(np.hypot(L.x - 28 - 7 * np.cos(q), L.y - 992 - 7 * np.sin(q)) / 2.6) ** 2); L.alto -= h * 3; L.mezclar(h * .8, (.05, .05, .05))


def cordon(L, c, metal=0.):
    m = L.caja(60, 964, 128, 56); L.zona(m, 2); L.mezclar(m, c); L.alto += m * np.sin((L.x + L.y) * .9) * .7; L.rug = L.rug * (1 - m) + m * (.4 if metal else .8); L.metal = np.maximum(L.metal, m * metal)


def algodon(L, x, y, r, sem):
    """rasgón por el que asoma el relleno"""
    q = ruido(S, 9, sem, 3); d = np.hypot((L.x - x) / 1.5, L.y - y) + (q - .5) * r * 1.4; m = suave(r, r - 3, d); L.zona(m, 2); L.mezclar(m, (.86, .83, .75)); L.multiplicar(m * (1 - ruido(S, 4, sem + 2, 2)) * .8, (.7, .66, .58)); L.alto += m * 2.5 * ruido(S, 5, sem + 1, 2); b = np.exp(-((d - r) / 2.2) ** 2); L.multiplicar(b * .6, (.4, .35, .3)); L.alto -= b * 1.5


def remiendo(L, x, y, w, h, zona, sem, giro=.05):
    c, s = np.cos(giro), np.sin(giro); P_ = [np.array([x, y]) + np.array([a * c - b * s, a * s + b * c]) for a, b in ((-w, -h), (w, -h * .9), (w * .95, h), (-w, h * 1.05), (-w, -h))]; m = L.dentro(P_, .8); L.color = L.color * (1 - m[..., None]) + m[..., None] * (.80 + .16 * ruido(S, 4, sem, 2)[..., None]); L.zona(m, zona); L.alto += m * 2.2
    for a, b in zip(P_[:-1], P_[1:]): L.puntadas(np.linspace(a, b, 12), 7, 5, 1.8, (.90, .86, .74))


def marca(L, x, y, w, h, texto, color, sem=3):
    from PIL import ImageFont
    im = Image.new("L", (S, S), 0); f = ImageFont.truetype(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../../assets/fuentes/RussoOne-Regular.ttf"), h); ImageDraw.Draw(im).text((x, y), texto, fill=255, font=f, anchor="mm"); m = np.asarray(im) / 255. * suave(.30, .45, ruido(S, 7, sem, 3)); L.zona(m, 2); L.mezclar(m, color)


def telogreika():
    L = Lienzo(S, 5); L.color[:] = .84; L.sarga(.7, 4.); L.arrugar(1.6, (40, 14), 1.4); r = np.random.RandomState(4)
    for (x0, y0, w, h, n) in ((0, 0, 1024, 600, 28), (0, 612, 500, 246, 9), (512, 612, 500, 246, 9)):
        for k in range(n + 1):   # costuras verticales del acolchado, justo en los valles de la malla
            if n == 28 and k == 14: continue
            l = franja(y0, y0 + h - 1, x0 + w * k / n, x0 + w * k / n); d = np.abs(L.x - (x0 + w * k / n)); m = L.caja(x0, y0, w, h); L.alto -= m * 2.6 * np.exp(-(d / 3.) ** 2); L.multiplicar(m * .5 * np.exp(-(d / 3.) ** 2) + m * .2 * np.exp(-(d / 9.) ** 2), (.40, .36, .30)); L.puntadas(l, 6, 4, 1.6, (.88, .84, .70), alto=.5)
        L.alto += L.caja(x0, y0, w, h) * 1.5 * ruido(S, 12, 8, 3)
    for x in (492, 532): L.costura([franja(0, 600, x, x)], 1.5, 1.6); L.puntadas(franja(0, 600, x + 5, x + 5), 6, 3, 1.4)
    L.dobladillo(franja(598, 598), (0, -1), 15); L.dobladillo(franja(857, 857, 0, 500), (0, -1), 12); L.dobladillo(franja(857, 857, 512, 1012), (0, -1), 12)
    for x, y, q, s in ((250, 230, 13, 1), (690, 420, 17, 3), (180, 760, 12, 5), (820, 700, 10, 9)): algodon(L, x, y, q, s)
    remiendo(L, 330, 170, 34, 40, 1, 7); remiendo(L, 760, 760, 38, 30, 1, 8, -.1); remiendo(L, 120, 470, 40, 32, 0, 9, .12)
    c = L.caja(0, 866, 1024, 96); L.zona(c, 0); L.color = L.color * (1 - .3 * c[..., None]); L.alto += c * ruido(S, 3, 12, 2) * 1.5
    b = L.caja(196, 964, 360, 58); L.alto += b * 1.; [L.puntadas(np.array([(x + 5, 973), (x + 165, 973), (x + 165, 1014), (x + 5, 1014), (x + 5, 973)]), 6, 3, 1.4) for x in (200, 380)]
    marca(L, 300, 60, 0, 30, "ОТРЯД № 6", TIZA); boton(L, (.24, .20, .15)); cordon(L, (.3, .28, .2)); L.usar(.75); L.manchas(16, 60, .55, (.40, .32, .22), 5); L.salpicar(40, 4); L.guardar("torso_telogreika", 1.5, CARPETA)


def tapado():
    L = Lienzo(S, 9); L.color[:] = .82; a, b = ruido(S, 2.2, 3, 2), ruido(S, 7, 4, 2); esp = np.sin((L.x + np.abs(((L.y / 14) % 2) - 1) * 14) * .9); L.color *= (1 + .16 * (a - .5) + .14 * (b - .5) + .035 * esp)[..., None]; L.alto += 1.4 * a + 1.2 * b + .25 * esp
    pel = nd.gaussian_filter((np.random.RandomState(2).rand(S, S) > .9988).astype(float), 1.3) * 9; L.mezclar(pel * .35, (1, 1, 1)); L.alto += pel * 1.5
    for x in (486, 538): L.costura([franja(0, 600, x, x)], 1.8, 1.8); L.puntadas(franja(0, 600, x + 7, x + 7), 7, 4, 1.5, (.75, .74, .74))
    for x in (4, 256, 768, 1020): L.costura([franja(0, 600, x, x)], 1.3, 1.8)
    L.dobladillo(franja(598, 598), (0, -1), 18, False); L.dobladillo(franja(857, 857, 0, 500), (0, -1), 12, False); L.dobladillo(franja(857, 857, 512, 1012), (0, -1), 12, False); L.costura([franja(806, 806, 0, 500), franja(806, 806, 512, 1012)], 2, 2)
    m = L.caja(192, 962, 572, 27); L.zona(m, 1); L.color = L.color * (1 - m[..., None]) + m[..., None] * (.80 + .2 * ruido(S, 6, 7, 3)[..., None]); L.rug -= .35 * m; L.puntadas(franja(968, 968, 196, 756), 6, 3, 1.4); L.puntadas(franja(985, 985, 196, 756), 6, 3, 1.4)
    m = L.caja(766, 962, 70, 30); L.zona(m, 2); L.mezclar(m, (.55, .47, .30)); L.metal = np.maximum(L.metal, m * .8); L.rug = L.rug * (1 - m) + .38 * m
    m = L.caja(192, 990, 366, 34); L.zona(m, 0); c = L.caja(0, 866, 1024, 96); L.zona(c, 0)
    remiendo(L, 210, 440, 30, 36, 1, 7); remiendo(L, 380, 720, 34, 26, 1, 8, .1); boton(L, (.60, .50, .28), True); cordon(L, (.3, .3, .3))
    for x, y, q in ((640, 330, 7), (880, 500, 9), (610, 130, 6), (90, 260, 7)): d = np.hypot(L.x - x, L.y - y) + 4 * ruido(S, 6, 9, 2); k = suave(q, q - 3, d - 2); L.mezclar(k, (.06, .06, .06)); L.zona(k, 2); L.alto -= 3 * k   # polillas
    L.usar(.6, (.60, .55, .50)); L.manchas(10, 80, .4, (.6, .55, .46), 12); L.manchas(6, 40, .5, (.92, .92, .95), 3); L.salpicar(30, 8); L.guardar("torso_tapado", 1.6, CARPETA)


def pelaje(L, m, largo=1., sem=3, claro=.25):
    """mechones que caen: líneas verticales torcidas"""
    r = np.random.RandomState(sem).rand(S // 2, S); w = ruido(S, 60, sem, 3); u = L.x + (w - .5) * 60; v = L.y / (11 * largo) + (ruido(S, 26, sem + 1, 2) - .5) * 2
    h = nd.map_coordinates(nd.gaussian_filter(r, (0, .9), mode="wrap"), [v % (S // 2), u % S], order=1, mode="wrap"); h2 = nd.map_coordinates(nd.gaussian_filter(np.random.RandomState(sem + 9).rand(S // 2, S), (0, 3.5), mode="wrap"), [v * .6 % (S // 2), u % S], order=1, mode="wrap"); h2 = (h2 - .5) * 3.2 + .5; g = np.clip((h - .5) * 1.7 + .5, 0, 1) * .5 + np.clip(h2, 0, 1) * .5
    L.color *= (1 - m * (1 - (.50 + .62 * g)))[..., None]; L.mezclar(m * claro * suave(.62, .95, g), (.98, .94, .86)); L.alto += m * 7 * g; return g


def piel():
    L = Lienzo(S, 13); L.color[:] = .88; pelaje(L, np.ones((S, S)), 1.6, 5); pelada = suave(.66, .73, ruido(S, 70, 41, 3)) * (L.y < 860); L.color = L.color * (1 - pelada[..., None]) + pelada[..., None] * (.72 + .2 * ruido(S, 4, 3, 3)[..., None]); L.zona(pelada, 1); L.alto *= 1 - .8 * pelada
    c = L.caja(0, 866, 1024, 96); L.zona(c, 0); L.multiplicar(np.exp(-((L.x - 512) / 6) ** 2) * (L.y < 600) * .8, (.3, .25, .2))
    for x0, y0, x1, y1 in ((130, 210, 260, 250), (720, 330, 850, 300), (100, 700, 210, 740)):   # tajos cosidos a mano
        l = linea(L, x0, y0, x1, y1); L.costura([l], 4, 3); n = 9
        for k in range(n): p = l[int(k * 39 / (n - 1))]; L.puntadas(np.linspace(p + [-3, -11], p + [3, 11], 6), 30, 5, 2.6, (.85, .78, .62), 2, 2.)
    boton(L, (.33, .21, .12)); cordon(L, (.3, .25, .2)); L.usar(.6, (.5, .43, .35)); L.manchas(14, 60, .5, (.42, .34, .26), 6); L.guardar("torso_piel", 1.15, CARPETA)


def deportiva():
    L = Lienzo(S, 17); L.color[:] = .90; t = np.sin(L.x * 2.1) * np.sin(L.y * 1.05); L.color *= (1 + .03 * t)[..., None]; L.alto += .15 * t; L.arrugar(2.2, (70, 18), .9); L.arrugar(1.6, (50, 14), -.7, 3); L.rug[:] = .52
    hombros = suave(170, 164, L.y + 46 * np.abs(np.sin((L.x - 512) / 1024 * np.pi * 2)) * 0 + 0) * (L.y < 600); L.zona(hombros, 0); L.costura([franja(167, 167)], 1.4, 1.6)
    for x0, cuantas in ((0, 2), (512, 4)):   # dos tiras en una manga y cuatro en la otra: tres, nunca
        cx = x0 + 250; an, sep = (15, 32) if cuantas == 2 else (10, 21)
        for k in range(cuantas): x = cx + (k - (cuantas - 1) / 2) * sep; m = L.caja(x - an / 2, 612, an, 224); L.zona(m, 0); L.mezclar(m, (.97, .97, .95)); L.alto += m * .8; [L.puntadas(franja(612, 834, x + s * (an / 2 - 1.5), x + s * (an / 2 - 1.5)), 4, 2.5, .9) for s in (-1, 1)]
    for y0, h, a, b in ((552, 48, 0, 1024), (834, 24, 0, 1012), (866, 96, 0, 1024)):   # puños, cintura y cuello tejidos
        m = L.caja(a, y0, b - a, h); L.zona(m, 1); L.color = L.color * (1 - m[..., None]) + m[..., None] * (.70 + .24 * (np.sin(L.x * .8) > 0)[..., None] * 1.); L.alto += m * 1.2 * np.sin(L.x * .8); L.rug = L.rug * (1 - m) + .9 * m
    L.costura([franja(0, 600, 512, 512)], 2.4, 2.2); m = L.caja(500, 0, 24, 600) * (np.abs(L.x - 512) > 3); L.multiplicar(m * .2, (.5, .5, .5))
    marca(L, 640, 235, 0, 26, "СПОРТ", TIZA); marca(L, 0 + 130, 210, 0, 62, "ТРУД", TIZA); boton(L, (.62, .60, .55), True); cordon(L, (.60, .58, .52), .7)
    for x, y in ((420, 420), (860, 250)): d = np.hypot(L.x - x, L.y - y); k = suave(8, 6, d + 3 * ruido(S, 5, 4, 2)); L.mezclar(k, (.05, .04, .04)); L.zona(k, 2); L.multiplicar(np.exp(-((d - 8) / 4) ** 2) * .7, (.3, .22, .15))   # quemaduras de cigarrillo
    L.usar(.45); L.manchas(12, 50, .5, (.55, .44, .30), 15); L.salpicar(30, 9); L.guardar("torso_deportiva", 1.5, CARPETA)


def acolchado():
    """pantalón: cajas PIERNA derecha (0..500) e izquierda (512..1012), fila 0 = cintura, 600 = tobillo"""
    L = Lienzo(S, 21); L.color[:] = .85; L.sarga(.6, 4.); L.arrugar(1.6, (40, 14), 1.3)
    for x0 in (0, 512):
        m = L.caja(x0, 0, 500, 960)
        for k in range(1, 16):   # acolchado a lo ancho: las filas coinciden con los rollos de la malla
            y = 60 + k * 56; d = np.abs(L.y - y); L.alto -= m * 2.4 * np.exp(-(d / 3) ** 2); L.multiplicar(m * (.45 * np.exp(-(d / 3) ** 2) + .18 * np.exp(-(d / 10) ** 2)), (.4, .36, .3)); L.puntadas(franja(y, y, x0, x0 + 499), 6, 4, 1.5, (.88, .84, .7), alto=.5)
        L.alto += m * 1.4 * ruido(S, 12, 9, 3); c = L.caja(x0, 0, 500, 44); L.zona(c, 0); L.puntadas(franja(40, 40, x0, x0 + 499), 6, 3, 1.4); L.dobladillo(franja(958, 958, x0, x0 + 500), (0, -1), 14)
    remiendo(L, 245, 560, 62, 50, 1, 3, .04); remiendo(L, 770, 590, 54, 44, 0, 5, -.08); algodon(L, 640, 300, 13, 6); algodon(L, 120, 760, 14, 8); boton(L, (.2, .17, .13)) ; L.usar(.7); L.manchas(16, 60, .55, (.4, .32, .22), 25); L.salpicar(60, 3); L.guardar("piernas_acolchado", 1.5, CARPETA)


def valenki():
    """caña y pie en (0,0,1024,700); galocha en (0,716,1024,300)"""
    L = Lienzo(S, 23); L.color[:] = .84; a, b, c = ruido(S, 2.5, 3, 2), ruido(S, 12, 4, 3), ruido(S, 46, 5, 3); L.color *= (1 + .20 * (a - .5) + .22 * (b - .5) + .16 * (c - .5))[..., None]; L.alto += 1.5 * a + 3 * b
    pel = nd.gaussian_filter((np.random.RandomState(2).rand(S, S) > .998).astype(float), (2.4, .8)) * 9; L.mezclar(pel * .3, (1, 1, 1)); L.alto += pel * 1.5
    m = L.caja(0, 708, 1024, 316); L.zona(m, 0); L.color = L.color * (1 - m[..., None]) + m[..., None] * (.80 + .2 * ruido(S, 20, 7, 3)[..., None]); L.rug = L.rug * (1 - m) + .34 * m; L.alto = L.alto * (1 - m) + m * (1.5 * np.sin(L.x * .35) * suave(940, 950, L.y) + 2 * np.exp(-((L.y - 760) / 5) ** 2))
    remiendo(L, 300, 420, 60, 46, 1, 3); L.usar(.5, (.6, .52, .42)); L.multiplicar(suave(520, 700, L.y) * (L.y < 708) * .45, (.5, .42, .34)); L.multiplicar(m * suave(.45, .75, ruido(S, 40, 8, 4)) * .8, (1, 1, 1)); k = m * suave(.55, .75, ruido(S, 30, 9, 4)); L.mezclar(k * .45, (.80, .66, .50)); L.manchas(10, 50, .5, (.45, .36, .26), 5); L.salpicar(50, 6); L.guardar("pies_valenki", 1.5, CARPETA)


def ojotas():
    """media (0,0,1024,700): canalé gris con dedos gastados; suela y tira de goma en (0,716,1024,300)"""
    L = Lienzo(S, 27); L.color[:] = .90; rib = np.sin(L.x * 2 * np.pi / 14); alto = suave(470, 440, L.y); L.alto += 1.4 * rib * (.25 + .75 * alto) + .5 * np.sin(L.y * 1.6); L.color *= (1 + .08 * rib * (.3 + .7 * alto) + .10 * (ruido(S, 5, 3, 2) - .5))[..., None]
    for y in (46, 78): m = L.caja(0, y, 1024, 17); L.zona(m, 0); L.mezclar(m, (.95, .95, .95))
    d = L.y + (ruido(S, 30, 4, 3) - .5) * 60; L.multiplicar(suave(520, 690, d) * .55, (.55, .47, .38)); m = L.caja(0, 708, 1024, 316); L.zona(m, 1); L.color = L.color * (1 - m[..., None]) + m[..., None] * (.86 + .14 * ruido(S, 20, 7, 3)[..., None]); L.rug = L.rug * (1 - m) + .45 * m; L.alto = L.alto * (1 - m) + m * (1.2 * (np.sin(L.x * .5) * np.sin(L.y * .5) > .3))
    k = np.hypot((L.x - 512) / 1.2, L.y - 640); h = suave(26, 22, k + 5 * ruido(S, 8, 5, 2)); L.zona(h, 2); L.mezclar(h, (.80, .55, .44)); L.alto -= 3 * h; L.usar(.55); L.manchas(12, 50, .5, (.62, .55, .38), 8); L.salpicar(40, 5); L.guardar("pies_ojotas", 1.4, CARPETA)


def bufanda():
    L = Lienzo(S, 31); L.color[:] = .90; c = (L.x % 16) / 16; v = ((L.y + np.abs(c - .5) * 20) % 14) / 14; p = np.sin(v * np.pi) ** .7 * np.clip(1 - (np.abs(c - .5) * 2) ** 2.4, 0, 1); L.color *= (.62 + .42 * p)[..., None]; L.alto += 3.2 * p
    # rollo en (0,0,1024,470): u da la vuelta; cola en (0,500,1024,524): v baja
    for x in range(64, 1024, 170): m = L.caja(x, 0, 46, 480); L.zona(m, 0); m = L.caja(x + 58, 0, 14, 480); L.zona(m, 1)
    for y in range(560, 1010, 96): m = L.caja(0, y, 1024, 30); L.zona(m, 0); m = L.caja(0, y + 38, 1024, 10); L.zona(m, 1)
    pel = nd.gaussian_filter((np.random.RandomState(4).rand(S, S) > .9985).astype(float), 1.4) * 9; L.mezclar(pel * .5, (1, 1, 1)); L.alto += pel * 2; L.usar(.5); L.manchas(8, 60, .5, (.6, .5, .36), 3); L.guardar("cuello_bufanda", 1.3, CARPETA)


if __name__ == "__main__":
    T = {k: globals()[k] for k in ("telogreika", "tapado", "piel", "deportiva", "acolchado", "valenki", "ojotas", "bufanda")}
    for n in (sys.argv[1:] or T): T[n]()
