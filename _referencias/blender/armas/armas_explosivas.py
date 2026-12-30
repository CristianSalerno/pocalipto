"""Lo que tira paredes abajo: lanzacohetes, cohete, dinamita, granada, maza y carga de demolición."""
import math
from mathutils import Vector
from taller import *
import taller as T
N = T.N

BLANCO, ROJO, OLIVA, NEGRO = "e6d9b8", "a8261c", "4d5f45", "26282c"
Y = .095     # altura del tubo sobre la palma


def _cabeza(pz, f0, y, eje=None, k=1.0):
    """La cabeza del cohete, desde donde sale del tubo hacia delante."""
    eje = eje or ADELANTE
    pf = [(0, 0), (.0185, 0), (.0195, .012), (.0195, .050), (.024, .062), (.043, .125), (.0445, .140), (.0445, .165), (.041, .182), (.017, .262), (.0125, .272), (.0125, .292), (.0085, .300), (0, .303)]
    N.revolucion(pz, P(f0, y), eje, [(r * k, h * k) for r, h in pf], "verde", 24, ["acero"] * 3 + ["verde"] * 6 + ["laton"] * 4)
    N.revolucion(pz, P(f0, y), eje, [(.0447 * k, .146 * k), (.0452 * k, .147 * k), (.0452 * k, .160 * k), (.0447 * k, .161 * k)], color(ROJO), 24)


def lanzacohetes():
    a = N.pieza("arma")
    # tubo hueco, con la boca de atrás abierta como una trompeta
    N.revolucion(a, P(-.56, Y), ADELANTE, [(.026, .0), (.046, .0), (.047, .004), (.030, .075), (.0245, .11), (.0245, .30), (.0225, .31), (.0225, .90), (.0255, .905), (.0255, .935), (.0195, .936), (.0195, .30), (.026, .0)], "acero", 24)
    # madera que tapa el calor, en dos medias cañas con flejes
    N.revolucion(a, P(-.30, Y), ADELANTE, [(.0225, 0), (.0335, .004), (.0355, .02), (.0355, .235), (.0335, .251), (.0225, .255)], "madera_z", 22)
    for f in (-.275, -.19, -.075):
        N.revolucion(a, P(f, Y), ADELANTE, [(.0350, 0), (.0372, .001), (.0372, .013), (.0350, .014)], "acero_osc", 22)
        tornillo(a, f + .007, Y, .0372, .003)
    # empuñadura con gatillo, y otra atrás para la izquierda
    mango(a, [(-.075, -.018, .0125, .0175), (-.066, -.016, .0145, .0195), (-.02, -.006, .0135, .0175), (.030, .002, .0125, .0175), (.056, .004, .011, .020)], "baquelita", 16)
    N.caja(a, P(.012, .062), (.011, .013, .046), "acero", .003)
    guardamonte(a, .018, .060, .050, .034)
    gatillo("arma", .034, .050, .022)
    mango(a, [(-.055, .185, .0125, .0145), (-.046, .185, .0150, .0170), (.01, .185, .0130, .0150), (.058, .185, .0125, .0160)], "madera_y", 16)
    N.revolucion(a, P(.168, Y), ADELANTE, [(.0225, 0), (.0275, .001), (.0275, .033), (.0225, .034)], "acero_osc", 20)
    # mira de hierro y anteojo a la izquierda
    N.caja(a, P(.30, Y + .038), (.0016, .016, .004), "acero_osc", .0004)
    N.caja(a, P(-.015, Y + .040), (.010, .014, .0022), "acero_osc", .0005)
    N.caja(a, P(.03, Y + .012, -.035), (.012, .012, .024), "acero", .002)
    N.revolucion(a, P(-.05, Y + .048, -.046), ADELANTE, [(0, .003), (.013, .003), (.0165, 0), (.0165, .024), (.0125, .034), (.0125, .092), (.0185, .108), (.0185, .134), (.016, .134), (.015, .128), (0, .128)], "acero_osc", 18)
    N.caja(a, P(.02, Y + .030, -.044), (.006, .012, .014), "acero_osc", .001)
    # cartel del partido
    N.mallar_texto(a, "ГЛАСНОСТЬ", P(.10, Y + .004, .0229), ADELANTE, ARRIBA, .015, color(BLANCO), .0012, ancho_max=.13)
    # correa
    N.barrido(a, [P(-.36, Y - .026), P(-.24, Y - .100), P(-.10, Y - .115), P(0, Y - .075, .02)], .0055, "tela", 8, ovalo=(1, .35))
    c = N.pieza("cohete", P(.37, Y), "arma")
    _cabeza(c, .37, Y)
    N.marca("boca", P(.43, Y))
    N.marca("mano_izq", P(.185, .005))
    N.marca("escape", P(-.57, Y))


def cohete():
    """Munición: tumbado en el suelo, con la cola y las aletas plegadas."""
    a = N.pieza("arma")
    y = .046
    _cabeza(a, .10, y)
    N.revolucion(a, P(-.27, y), ADELANTE, [(0, 0), (.012, 0), (.0135, .004), (.0135, .10), (.0175, .11), (.0175, .345), (.0185, .37), (0, .371)], "carton", 18, ["acero"] * 3 + ["carton"] * 3 + ["acero"])
    for q in range(4):
        g = q * math.pi / 2 + math.pi / 4
        d = Vector((math.cos(g), math.sin(g), 0))
        n = Vector((-math.sin(g), math.cos(g), 0)) * .0008
        rej = []
        for f, r0, r1 in ((-.262, .012, .034), (-.215, .013, .040), (-.165, .013, .016)):
            c = P(f, y)
            rej.append([c + d * r0 - n, c + d * r1 - n, c + d * r1 + n, c + d * r0 + n])
        N.loft(a, rej, "acero_claro")
    N.mallar_texto(a, "НА ЗАПАД", P(-.02, y + .004, .0178), ADELANTE, ARRIBA, .012, color(ROJO), .0012, ancho_max=.12)
    N.marca("escape", P(-.275, y))


def _cartucho(a, x, f, y0=-.095, y1=.085, r=.0165):
    N.revolucion(a, P(f, 0, x), ARRIBA, [(0, y0), (r * .9, y0), (r, y0 + .003), (r, y1 - .003), (r * .9, y1), (0, y1 - .003)], color(ROJO), 18, [color("7d1c15")] + [color(ROJO)] * 3 + [color("cdb98d")])


def dinamita():
    a = N.pieza("arma")
    r = .0165
    for x, f in ((0, 0), *[(2.02 * r * math.cos(k * math.pi / 3), 2.02 * r * math.sin(k * math.pi / 3)) for k in range(6)]):
        _cartucho(a, x, f, -.095 + .003 * math.sin(x * 900 + f * 300), .085 + .003 * math.cos(x * 700), r)
    for y in (-.055, .045):
        pts = []
        for k in range(24):
            g = k * math.tau / 24
            R = r * 3.02 * (1 - .045 * (1 - math.cos(6 * g)))
            pts.append(P(R * math.sin(g), y, R * math.cos(g)))
        N.barrido(a, pts, .0052, color(NEGRO), 8, ovalo=(1, 1.5), cerrado=True)
    N.caja(a, P(0, -.004, .0505), (.0008, .020, .026), color(BLANCO), .0003)
    N.mallar_texto(a, "КОЛХОЗ", P(0, .003, .0514), ADELANTE, ARRIBA, .0095, color(ROJO), .0010, ancho_max=.044)
    N.mallar_texto(a, "SHARE EQUALLY", P(0, -.013, .0514), ADELANTE, ARRIBA, .005, color(NEGRO), .0008, ancho_max=.044)
    m = N.pieza("mecha", P(0, .08), "arma")
    N.barrido(m, N.codos([P(0, .078), P(.002, .105), P(-.012, .128), P(-.004, .150), P(.018, .160), P(.030, .178)], .010, 4), .0030, color("8d7b57"), 8)
    N.marca("llama", P(.030, .180))


def granada():
    """Limonka: gajos de hierro, cuello, palanca y anilla."""
    a = N.pieza("arma")
    # gajos: 8 columnas por 5 filas en relieve
    N.revolucion(a, P(0, -.012), ARRIBA, [(0, -.046), (.012, -.045), (.022, -.036), (.0272, -.018), (.0285, 0), (.0272, .018), (.022, .034), (.013, .042), (0, .043)], color("3a4432"), 24)
    filas = [(-.034, -.021), (-.0185, -.0065), (-.004, .008), (.0105, .0225), (.025, .034)]
    def radio(h): return .0312 * math.sqrt(max(.05, 1 - (h / .049) ** 2))
    for h0, h1 in filas:
        for k in range(8):
            rej = []
            for r_mas in (-.003, .0012):
                fila = []
                for h, u in ((h0, .10), (h0, .90), (h1, .90), (h1, .10)):
                    g = (k + u) * math.tau / 8
                    R = radio(h) + r_mas
                    fila.append(P(R * math.sin(g), h - .012, R * math.cos(g)))
                rej.append(fila)
            N.loft(a, rej, "verde")
    N.revolucion(a, P(0, .028), ARRIBA, [(.013, 0), (.013, .006), (.0095, .008), (.0095, .026), (.0065, .029), (0, .0295)], "acero", 16)
    b = N.pieza("palanca", P(0, .05), "arma")
    N.barrido(b, [P(-.006, .058), P(.012, .058), P(.026, .046), P(.034, .020), P(.036, -.012), P(.032, -.036)], .0052, "acero_claro", 8, ovalo=(1, .28))
    c = N.pieza("anilla", P(-.010, .045), "arma")
    pts = [P(-.026 + .0135 * math.sin(k * math.tau / 20), .040 + .0135 * math.cos(k * math.tau / 20), .006) for k in range(20)]
    N.barrido(c, pts, .0014, "acero_claro", 6, cerrado=True)
    N.tubo(c, P(-.013, .045, -.014), P(-.013, .045, .014), .0014, "acero_claro", 8)


def maza():
    """Stajánov: dos manos, cabeza de seis kilos."""
    a = N.pieza("arma")
    mango(a, [(-.21, 0, .013, .016), (-.195, 0, .0175, .021), (-.15, 0, .0150, .0180), (0, 0, .0145, .0172), (.28, 0, .0140, .0168), (.52, 0, .0150, .0190)], "madera_y", 16)
    N.revolucion(a, P(0, -.13), ARRIBA, [(.0150, 0), (.0195, .002), (.0195, .118), (.0150, .120)], "goma", 14)
    y = .475
    N.revolucion(a, P(-.105, y), ADELANTE, [(0, 0), (.030, 0), (.0375, .006), (.0385, .030), (.0345, .045), (.0345, .165), (.0385, .180), (.0375, .204), (.030, .210), (0, .210)], "acero", 8, ["acero_claro"] * 3 + ["acero"] * 3 + ["acero_claro"] * 3)
    N.revolucion(a, P(0, y - .052), ARRIBA, [(.0160, 0), (.0215, .002), (.0215, .016), (.0160, .018)], "rojo", 14)
    N.caja(a, P(0, .521), (.003, .002, .012), "acero_claro", .0004)
    N.mallar_texto(a, "СТАХАНОВ", P(0, y, .0325), ADELANTE, ARRIBA, .017, color(BLANCO), .0025, ancho_max=.10)
    N.mallar_texto(a, "+300%", P(0, y, -.0325), -ADELANTE, ARRIBA, .017, color(BLANCO), .0025, ancho_max=.08)
    N.marca("mano_izq", P(0, -.165))  # las dos manos abajo, como las demás armas largas


def carga():
    """La cartera del urbanista: lona, cuatro panes de explosivo, reloj de cocina y cables."""
    a = N.pieza("arma")
    y = -.155
    N.caja(a, P(0, y), (.050, .098, .125), "tela", .010)
    N.caja(a, P(0, y + .035, .052), (.006, .068, .120), color(OLIVA), .004)
    for f in (-.075, .075):
        N.caja(a, P(f, y - .010, .058), (.003, .075, .010), color("6b4a2c"), .001)
        N.caja(a, P(f, y - .030, .0615), (.002, .012, .013), "laton", .0008)
    N.barrido(a, [P(-.055, y + .095), P(-.045, -.012), P(-.018, 0), P(.018, 0), P(.045, -.012), P(.055, y + .095)], .0085, color("6b4a2c"), 10, ovalo=(1, .7))
    for f in (-.062, 0, .062):
        N.caja(a, P(f, y + .108, -.008), (.026, .018, .027), color("cdb98d"), .003)
    # reloj
    N.revolucion(a, P(0, y + .042, .057), DERECHA, [(0, 0), (.036, 0), (.038, .003), (.038, .013), (.034, .015), (.033, .012), (0, .012)], "laton", 26, ["laton"] * 5 + [color(BLANCO)])
    for k in range(12):
        g = k * math.tau / 12
        N.caja(a, P(.027 * math.sin(g), y + .042 + .027 * math.cos(g), .0695), (.0004, .0022, .0022), color(NEGRO), .0002)
    N.barrido(a, [P(0, y + .042, .071), P(.012, y + .060, .071)], .0013, color(NEGRO), 6)
    N.barrido(a, [P(0, y + .042, .0715), P(-.004, y + .065, .0715)], .0010, color(ROJO), 6)
    N.barrido(a, [P(-.03, y + .055, .060), P(-.055, y + .085, .066), P(-.062, y + .118, .030), P(-.062, y + .124, 0)], .0022, color(ROJO), 7)
    N.barrido(a, [P(.03, y + .055, .060), P(.055, y + .080, .068), P(.060, y + .118, .030), P(.062, y + .124, 0)], .0022, color("d1a92f"), 7)
    N.revolucion(a, P(0, y + .087, .060), DERECHA, [(0, .008), (.004, .007), (.005, .003), (.0055, 0), (0, 0)][::-1], "rojo", 10)
    N.mallar_texto(a, "GOSPLAN", P(0, y - .017, .0565), ADELANTE, ARRIBA, .016, color(BLANCO), .0015, ancho_max=.10)
    N.marca("llama", P(0, y + .080, .072))
