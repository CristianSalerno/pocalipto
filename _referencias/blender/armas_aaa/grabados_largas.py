"""Marcas, zigrinados y grabados de las dos armas largas, un lienzo por grupo de materiales (madera, acero, bascula, moleteado).
python3 grabados_largas.py <carpeta TALLER_TEMP>"""
import sys, os, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from grabados import Lienzo
D = sys.argv[1]
def guarda(l, clave, grupo): l.guardar("%s/%s_%s_%s.npy" % (D, clave, grupo, l.lado), "%s/g_%s_%s_%s.png" % (D, clave, grupo, l.lado))

# ---------------------------------------------------------------- cerrojo (eje del caño y = 48)
s = Lienzo("sup", -25, 25, 40, 300, 12)
s.estrella(0, 229, 5.2, .16); s.circulo(0, 229, 6.9, .35, .10); s.linea([(-3.4, 221), (0, 217.6), (3.4, 221)], .5, .12)
s.texto("1938", 0, 212, 5.2, .16); s.texto("г.", 9.2, 211, 3.4, .12)
s.texto("ТП 4417", 0, 250, 3.6, .13); s.linea([(-7, 246), (7, 246)], .3, .08)
s.texto("4417", 0, 126, 3.0, .10)                                      # número en el cerrojo
for i in range(3): s.huella(random.Random(i).uniform(-6, 6), 80 + 60 * i, 8, 20 * i, .8, i)
guarda(s, "cerrojo", "acero")
s = Lienzo("sup", -16, 16, 40, 62, 14); s.cuadricula([(-14, 46.8), (14, 46.8), (14, 56.2), (-14, 56.2)], 1.3, .4, 45); guarda(s, "cerrojo", "moleteado")
for lado in ("der", "izq"):
    d = Lienzo(lado, 40, 62, 34, 62, 14); d.cuadricula([(46.8, 35), (56.2, 35), (56.2, 61), (46.8, 61)], 1.3, .4, 45); guarda(d, "cerrojo", "moleteado")
    d = Lienzo(lado, -280, 240, -110, 75, 7)
    if lado == "der":
        d.circulo(-205, -36, 11, .6, .22); d.estrella(-205, -36, 6.2, .22); d.texto("1938", -205, -53, 5, .22)
        d.circulo(20, -2, 3.4, .5, .18); d.texto("К", 20, -2, 3.6, .18)
        for i in range(5): d.linea([(-232 + i * 5.5, -78), (-233.5 + i * 5.5, -92)], .9, .5)      # muescas de alguien que contaba
        d.linea([(-235, -89), (-203, -81)], .9, .5)
    else:
        d.texto("4417", 150, 26, 3.6, .14); d.texto("ВЕРА", -190, -62, 11, .45, giro=7)            # un nombre tallado a cuchillo
    guarda(d, "cerrojo", "madera")


# ---------------------------------------------------------------- doscanos (eje de los caños y = 48)
def Y(d): return 48 + d
def rulo(l, u, v, r, giro, sentido=1, vueltas=1.35, ancho=.42, hondo=.17):
    """Una voluta de grabador: espiral con hojas afuera."""
    p = []
    for k in range(46):
        t = k / 45; a = giro + sentido * t * vueltas * math.tau; q = r * (1 - .86 * t)
        p.append((u + q * math.cos(a), v + q * math.sin(a)))
    l.linea(p, ancho, hondo)
    for k in range(2, 26, 4):
        t = k / 45; a = giro + sentido * t * vueltas * math.tau; q = r * (1 - .86 * t); b = a - sentido * .55
        x, y = u + q * math.cos(a), v + q * math.sin(a); L = r * .42 * (1 - t)
        l.poligono([(x, y), (x + L * .55 * math.cos(b + .5), y + L * .55 * math.sin(b + .5)), (x + L * math.cos(b), y + L * math.sin(b)), (x + L * .5 * math.cos(b - .35), y + L * .5 * math.sin(b - .35))], hondo * .8)

def pato(l, u, v, e, s=1):
    """Pato en vuelo, el grabado típico de las escopetas de caza."""
    P = lambda pts: [(u + s * x * e, v + y * e) for x, y in pts]
    l.poligono(P([(-10, -1), (-6, 1.2), (0, 2), (5, 1.8), (9, 3.4), (11, 4.2), (13, 3.9), (15.6, 3.2), (13, 2.6), (11, 2), (8, .4), (4, -1.6), (-2, -2.2), (-7, -1.8)]), .13)
    l.poligono(P([(-1, 1.5), (-5, 6), (-9.5, 10), (-6, 9.2), (-2, 7.6), (2.5, 4.6), (4, 1.8)]), .16)
    l.poligono(P([(1, 1.7), (1.6, 6), (0, 10.4), (3.6, 7.6), (5, 4), (5, 1.8)]), .10)
    for i in range(4): l.linea(P([(-1 - i * 1.1, 3 + i * 1.1), (-3.2 - i * 1.6, 4.6 + i * 1.5)]), .22, -.10)

for lado, m in (("der", 1), ("izq", -1)):
    b = Lienzo(lado, 20, 185, -15, 70, 14)
    filete = [(41, Y(-28)), (47, Y(-20)), (63, Y(-15.5)), (84, Y(-15)), (99.5, Y(-15)), (103.8, Y(-20)), (103.8, Y(-32)), (97, Y(-36.4)), (70, Y(-39)), (51, Y(-39.8)), (43, Y(-35.5))]
    b.linea(filete, .35, .16, cerrada=True); b.linea([(u + (72 - u) * .045, v + (Y(-27) - v) * .07) for u, v in filete], .18, .10, cerrada=True)
    pato(b, 84, Y(-29.6), .82, 1); rulo(b, 50.5, Y(-30.5), 5.2, 2.2, 1); rulo(b, 58, Y(-34.6), 3.2, .4, -1); rulo(b, 99, Y(-32.4), 3.0, 3.6, -1); rulo(b, 98.6, Y(-20.6), 3.2, 3.0, 1); rulo(b, 56, Y(-21.4), 3.4, 1.2, -1)
    for i in range(7): b.linea([(74 + i * 3.4, Y(-35.5)), (75.4 + i * 3.4, Y(-32.8 - .5 * (i % 2)))], .22, .13)          # juncos
    # adelante de la platina: volutas grandes y borde punteado
    rulo(b, 120, Y(-28), 7.2, 3.3, 1); rulo(b, 133, Y(-31), 5.0, .5, -1); rulo(b, 143, Y(-25.6), 4.0, 2.0, 1); rulo(b, 127, Y(-20.4), 3.2, 4.4, -1)
    for i in range(27): b.circulo(111 + i * 1.55, Y(-16.6), .42, None, .14)
    guarda(b, "doscanos", "bascula")
    w = Lienzo(lado, -300, 420, -130, 62, 6)
    # picado de la empuñadura y del guardamanos, con filete doble y punta de rombo
    z = [(-78, Y(-39)), (-58, Y(-41)), (-30, Y(-38.5)), (4, Y(-33)), (22, Y(-29)), (28, Y(-37)), (18, Y(-45)), (12, Y(-56)), (-8, Y(-64.5)), (-30, Y(-71)), (-52, Y(-76)), (-70, Y(-78)), (-76, Y(-70)), (-70, Y(-58))]
    w.cuadricula(z, 1.45, .42, 32); w.linea(z, .7, .34, cerrada=True)
    c = (sum(p[0] for p in z) / len(z), sum(p[1] for p in z) / len(z)); w.linea([(c[0] + (p[0] - c[0]) * 1.055, c[1] + (p[1] - c[1]) * 1.075) for p in z], .4, .2, cerrada=True)
    z = [(196, Y(-9)), (352, Y(-9)), (364, Y(-15)), (352, Y(-24)), (330, Y(-30)), (196, Y(-30)), (207, Y(-19.5))]
    w.cuadricula(z, 1.45, .42, 32, fuera=[(287, Y(-28)), (301, Y(-19)), (315, Y(-28)), (301, Y(-37))]); w.linea(z, .7, .34, cerrada=True)
    if lado == "der":
        w.texto("Н.З.", -232, Y(-96), 9, .4, giro=-6); w.linea([(-246, Y(-105)), (-217, Y(-108))], .8, .4)
    else: w.texto("16К", -225, Y(-105), 5, .2); w.circulo(-225, Y(-105), 8, .5, .2)
    guarda(w, "doscanos", "madera")
    a = Lienzo(lado, 180, 400, 30, 66, 8)
    if lado == "izq": a.texto("12 × 70", 250, Y(4), 3.4, .13); a.texto("ЗАРЯ · 1962 · СДЕЛАНО В СССР", 330, Y(4), 3.4, .13)
    else: a.texto("№ 60417", 250, Y(4), 3.4, .13); a.estrella(268, Y(4), 2.6, .13)
    guarda(a, "doscanos", "acero")
t = Lienzo("sup", -30, 30, -50, 180, 12)
for x in (-1, 1): rulo(t, x * 16, 68, 4.6, 1.6, x); rulo(t, x * 19, 79, 3.4, 4.0, -x)
for i in range(14): t.linea([(-3.4, 14 + i * 1.0 + 4), (3.4, 14 + i * 1.0 + 4)], .3, .2)          # estrías del seguro
guarda(t, "doscanos", "bascula")
