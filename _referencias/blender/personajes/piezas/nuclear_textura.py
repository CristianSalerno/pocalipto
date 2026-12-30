"""Dibujos del traje para la planta: tela blanca engomada, cinta amarilla, cierre negro y tréboles de radiación.
python3 nuclear_textura.py [torso piernas pies]"""
from invierno_textura import *
from PIL import Image, ImageDraw, ImageFont
AMARILLA, NEGRA = (.99, .99, .97), (.86, .86, .86)   # casi blancas: el color de verdad lo pone hornear()
TINTES = ("#eceae0", "#ffe000", "#26272a")   # tela, zona 0, zona 1


def hornear(L):
    """Pasa los colores de las zonas a la textura de color y se queda sin zonas. Un trébol chico en la textura de zonas
    (rojo, verde y nada en cuatro puntos) se rompía en cuadraditos al comprimirla, y el amarillo salía beige."""
    li = lambda c: np.where(c <= .04045, c / 12.92, ((np.clip(c, 0, None) + .055) / 1.055) ** 2.4)
    t = [li(np.array([int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)])) for h in TINTES]; r, g = L.zonas[..., :1], L.zonas[..., 1:2]
    c = li(np.clip(L.color, 0, 1)) * ((t[0] * (1 - r) + t[1] * r) * (1 - g) + t[2] * g); L.color = np.where(c <= .0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - .055); L.zonas[:] = 0


def trebol(L, cx, cy, r, disco=True, gira=0., aplasta=1.):
    """trébol de radiación: disco amarillo con aro y tres aspas negras. Da la vuelta por el costado del dibujo."""
    k = 3; n = int(r * 2.6); im = Image.new("L", (n * k, n * k), 0); d = ImageDraw.Draw(im); c = n * k / 2; R = r * k
    aro = Image.new("L", im.size, 0); ImageDraw.Draw(aro).ellipse([c - R, c - R, c + R, c + R], fill=255)
    d.ellipse([c - R * .97, c - R * .97, c + R * .97, c + R * .97], fill=255); d.ellipse([c - R * .87, c - R * .87, c + R * .87, c + R * .87], fill=0)
    for a in (30, 150, 270): d.pieslice([c - R * .75, c - R * .75, c + R * .75, c + R * .75], a - 30 + gira + 0, a + 30 + gira, fill=255)
    d.ellipse([c - R * .26, c - R * .26, c + R * .26, c + R * .26], fill=0); d.ellipse([c - R * .16, c - R * .16, c + R * .16, c + R * .16], fill=255)
    def pone(i):
        g = np.zeros((S, S)); h = int(n * aplasta); q = np.asarray(i.resize((n, h), Image.LANCZOS)) / 255.; xs = (np.arange(n) + int(cx - n / 2)) % S; ys = np.arange(h) + int(cy - h / 2); ok = (ys >= 0) & (ys < S); g[np.ix_(ys[ok], xs)] = q[ok]; return g
    gasta = 1 - .18 * suave(.62, .80, ruido(S, 26, int(cx + cy) + 3, 4)); a, b = pone(aro) * gasta, pone(im) * gasta
    if disco: L.zona(a, 0); L.mezclar(a, AMARILLA); L.alto += .8 * a
    L.zona(b, 1); L.mezclar(b, NEGRA); L.rug -= .15 * a


def tela(L, giro=.9):
    """tela plástica: lisa, con quiebres finos como papel arrugado"""
    L.color[:] = .95; q = ruido(S, 70, L.sem + 1, 4); g = np.abs(ruido(S, 90, L.sem + 2, 4) - .5); h = np.abs(ruido(S, 48, L.sem + 3, 3) - .5); L.alto += 1.8 * suave(.10, 0, g) + 1.1 * suave(.09, 0, h); L.arrugar(1.0, (80, 14), giro); L.arrugar(.6, (46, 12), -.6, 3)
    L.multiplicar(.16 * suave(.05, 0, g) + .10 * suave(.05, 0, h), (.62, .66, .72)); L.color *= (1 + .05 * (q - .5))[..., None]; L.rug[:] = .60 + .10 * q


def cinta(L, x, y, w, h):
    """cinta amarilla pegada, con los bordes levantados y arrugas a lo ancho"""
    m = L.caja(x, y, w, h); L.zona(m, 0); L.mezclar(m, AMARILLA); n = ruido(S, 7, int(y) + 2, 3); L.alto += m * (1.6 + 1.8 * (n - .5)); L.rug = L.rug * (1 - m) + .42 * m
    L.multiplicar(m * .28 * suave(.5, .3, n), (.6, .55, .45))
    for yy in (y, y + h): L.multiplicar(.40 * np.exp(-((L.y - yy) / 2.2) ** 2) * (L.x >= x) * (L.x < x + w), (.45, .42, .40))


def costura_sellada(L, l, ancho=7):
    """costura tapada con una tira al calor: una banda lisa apenas más gris"""
    d = L.lejos(*l); m = suave(ancho + 1, ancho - 1, d); L.alto += 1.2 * m; L.multiplicar(m * .14, (.62, .68, .76)); L.multiplicar(.30 * np.exp(-((d - ancho) / 1.4) ** 2), (.5, .52, .56)); L.rug -= .12 * m


def torso():
    L = Lienzo(S, 41); tela(L)
    costura_sellada(L, [franja(118, 118)]); costura_sellada(L, [linea(L, 250, 0, 250, 600)]); costura_sellada(L, [linea(L, 774, 0, 774, 600)])
    # elástico de la cintura: fruncido parejo
    e = np.exp(-((L.y - 478) / 13) ** 2) * (L.y < 600); L.alto += e * 2.2 * np.sin(L.x * .55); L.multiplicar(e * .22, (.55, .56, .6)); L.dobladillo(franja(598, 598), (0, -1), 14)
    # cierre bajo la tapa: tira negra con cinta amarilla a cada lado
    m = L.caja(478, 0, 68, 600); L.alto += m * 1.2; c = L.caja(506, 0, 12, 600); L.zona(c, 1); L.mezclar(c, NEGRA); L.metal += c * .35; L.rug = L.rug * (1 - c) + .4 * c; L.alto += c * 2.2 * np.sign(np.sin(L.y * .9)) * np.sign(L.x - 512 + 3 * np.sin(L.y * .9))
    for x in (482, 542): L.puntadas(linea(L, x, 0, x, 600), 6, 3, 1.3, (.75, .75, .72)); L.multiplicar(.35 * np.exp(-((L.x - (474 if x < 512 else 550)) / 3.) ** 2) * (L.y < 600), (.5, .5, .52))
    # bolsillo del pecho con el dosímetro de papel y los dos tréboles
    trebol(L, 660, 205, 46); trebol(L, 0, 232, 92)
    b = L.caja(322, 176, 104, 74); L.alto += 2 * b; L.multiplicar(.4 * np.exp(-(np.abs(L.lejos(linea(L, 322, 176, 426, 176), linea(L, 426, 176, 426, 250), linea(L, 426, 250, 322, 250), linea(L, 322, 250, 322, 176))) / 2.) ** 2), (.5, .5, .54)); marca(L, 334, 192, 0, 30, "ГИДО", (.16, .16, .18)); marca(L, 334, 224, 0, 15, "СМЕНА 4", (.16, .16, .18))
    for x0 in (0, 512): cinta(L, x0, 806, 500, 25); L.dobladillo(franja(856, 856, x0, x0 + 500), (0, -1), 12); costura_sellada(L, [linea(L, x0 + 250, 612, x0 + 250, 804)], 5)
    m = L.caja(0, 866, 1024, 96); L.alto += m * .8; L.puntadas(franja(876, 876), 6, 3, 1.2, (.75, .75, .72)); m = L.caja(0, 936, 1024, 26); L.zona(m, 1); L.mezclar(m, NEGRA)
    L.usar(.22, (.72, .70, .62)); L.manchas(10, 46, .30, (.70, .66, .54), 9); L.multiplicar(.35 * suave(520, 600, L.y) * (L.y < 604) * ruido(S, 40, 6, 4), (.62, .56, .45)); L.salpicar(26, 5, tam=(1, 3), fuerza=.45); hornear(L); L.guardar("torso_nuclear", 1.5, CARPETA)


def piernas():
    """cada pierna en su caja de 500 x 960; la rodillera cae entre las filas 518 y 634"""
    L = Lienzo(S, 43); tela(L, 1.2)
    for x0 in (0, 512):
        costura_sellada(L, [linea(L, x0 + 375, 0, x0 + 375, 960)], 6); m = L.caja(x0, 0, 500, 40); L.alto += m * 1.6 * np.sin(L.x * .6)
        r = L.dentro([(x0 + 172, 524), (x0 + 328, 524), (x0 + 340, 576), (x0 + 322, 634), (x0 + 178, 634), (x0 + 160, 576)], 1.); L.zona(r, 1); L.mezclar(r, (.92, .92, .92)); L.alto += r * (3 + 1.4 * np.sin(L.x * .42) * np.sin(L.y * .42)); L.rug = L.rug * (1 - r) + .8 * r; b = nd.gaussian_filter(r, 5) * (1 - r); L.multiplicar(b * .5, (.5, .5, .52))
        L.dobladillo(franja(958, 958, x0, x0 + 500), (0, -1), 12)
    trebol(L, 345, 330, 50); trebol(L, 512 + 155, 330, 50)
    L.usar(.26, (.72, .70, .62)); L.manchas(14, 50, .32, (.68, .62, .50), 25); L.multiplicar(.42 * suave(560, 940, L.y) * ruido(S, 44, 8, 4), (.60, .53, .42)); L.salpicar(50, 3, tam=(1, 3), fuerza=.5); hornear(L); L.guardar("piernas_nuclear", 1.5, CARPETA)


def pies():
    """caña y pie en (0,0,1024,700); suela en (0,716,1024,300)"""
    L = Lienzo(S, 47); L.color[:] = .93; q = ruido(S, 60, 4, 4); L.color *= (1 + .05 * (q - .5))[..., None]; L.rug[:] = .30 + .16 * q; L.alto += .8 * q
    cinta(L, 0, 0, 1024, 46); L.alto += 2.5 * np.exp(-((L.y - 62) / 5) ** 2); L.alto += 1.6 * np.exp(-((L.y - 420) / 4) ** 2)
    m = L.caja(0, 560, 1024, 148); L.alto += 1.5 * m * (np.sin(L.x * .3) > .2)   # puntera con estrías
    s = L.caja(0, 708, 1024, 316); L.zona(s, 1); L.mezclar(s, (.90, .90, .90)); L.rug = L.rug * (1 - s) + .75 * s; L.alto = L.alto * (1 - s) + s * 3 * (np.sin(L.x * .20) > 0) * suave(884, 892, L.y) * 1.
    a = L.caja(0, 776, 1024, 74); L.zona(a, 0); L.mezclar(a, AMARILLA)
    trebol(L, 512, 150, 125, aplasta=.45); trebol(L, 0, 150, 105, aplasta=.45)   # la caña estira el dibujo a lo alto
    L.usar(.25, (.72, .68, .6)); L.multiplicar(.55 * suave(380, 690, L.y) * (L.y < 708) * suave(.35, .7, ruido(S, 40, 9, 4)), (.60, .50, .38)); L.manchas(10, 46, .4, (.60, .52, .40), 5); L.salpicar(60, 6, tam=(1, 4), fuerza=.55); hornear(L); L.guardar("pies_nuclear", 1.4, CARPETA)


if __name__ == "__main__":
    T = {"torso": torso, "piernas": piernas, "pies": pies}
    for n in (sys.argv[1:] or T): T[n]()
