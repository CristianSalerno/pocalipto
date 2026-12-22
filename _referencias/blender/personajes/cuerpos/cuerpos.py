"""Los seis cuerpos: qué objetivos usa cada uno y qué se le esculpe encima."""
import sys, os, pickle
import numpy as np
A = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(A, "comun"))
from malla_base import *
from escultura import Barro, escalon
from caras import CARAS as ROSTROS, GESTO

NC = 13380  # vértices del cuerpo (el resto son ayudas: ojos, pestañas, dientes, mallas para ropa)
Q = [CARAS[i] for i in GRUPOS["body"]]


def topologia():
    """La subdivisión es igual para todos los cuerpos: se calcula una sola vez y se guarda."""
    f = os.path.join(BASE, "_subdivision.pkl")
    if os.path.exists(f):
        with open(f, "rb") as h: return pickle.load(h)
    S, Q1 = subdividir(Q, NC)
    M = vecinos(Q1, S.shape[0])
    with open(f, "wb") as h: pickle.dump((S, Q1, M), h)
    return S, Q1, M


def extremo(k, d):
    """Peso más allá del máximo de la base (d=1 es el máximo)."""
    a = dict(k); a["peso"] = .5; m = armar(**a); a["peso"] = 1.0
    M = armar(**a); c = cubo(M, "neck")[1]
    # en el cuello la base se pliega sobre sí misma si se exagera: ahí queda en su máximo
    en = np.exp(-(np.maximum(np.abs(M[:, 1] - c) - .05, 0) / .05) ** 2) * (np.abs(M[:, 0]) < .30)
    en *= 1 - escalon(np.abs(M[:, 0]), .09, .2)
    return m + (M - m) * (d + (.8 - d) * en)[:, None]


def empezar(v, **pose):
    p, art = ponerse(v, **pose)
    S, Q1, M = topologia()
    W = S @ pesos()[:NC]
    b = Barro(S @ p[:NC], Q1, M, {h: W[:, i] for i, h in enumerate(HUESOS)})
    b.ayudas = p; b.art = art
    return b


def cabeza_grande(b, k):
    """Cabeza apenas más grande que la real: estilo del juego."""
    c = b.art["Cabeza"]
    y0 = c[1] - .06
    m = escalon(b.v[:, 1], y0 - .05, y0 + .09) * b.alisar_mascara(escalon(b.z["Cabeza"], .02, .5), 8)
    b.v = c + (b.v - c) * (1 + (k - 1) * m)[:, None]
    ay = b.ayudas; m = np.zeros(len(ay)); m[NC:] = (ay[NC:, 1] > c[1] + .03) & (np.abs(ay[NC:, 0]) < .12)
    b.ayudas = c + (ay - c) * (1 + (k - 1) * m)[:, None]


BRAZOS = ("HombroIzq", "HombroDer", "CodoIzq", "CodoDer")
PIERNAS = ("MusloIzq", "MusloDer", "RodillaIzq", "RodillaDer")


def papada(b, a, f=1.0):
    """Bolsa debajo del mentón, con su pliegue, y rollo en la nuca. El cuello de la base no se toca."""
    y = a["Cabeza"][1]; m = np.ones(len(b.v))
    b.globo((0, y - .040, -.072), (.074, .042, .058), m, .04, fuerza=.75 * f)
    b.bulto((0, y - .036, -.12), (.055, .024, .05), .004 * f, (0, -.5, -.86), m)
    b.suave(5, np.exp(-((b.v[:, 1] - y + .045) / .035) ** 2) * (b.v[:, 2] < .0) * (np.abs(b.v[:, 0]) < .12))
    b.pliegue([(-.072, y + .022, -.075), (-.045, y - .004, -.118), (0, y - .012, -.135), (.045, y - .004, -.118), (.072, y + .022, -.075)], .003 * f, .007, .001, m)
    b.bulto((0, y - .015, .06), (.06, .020, .04), .009 * f, (0, 0, 1), m)
    b.bulto((0, y + .022, .055), (.06, .016, .04), .007 * f, (0, 0, 1), m)
    b.pliegue([(-.055, y + .006, .03), (0, y + .003, .055), (.055, y + .006, .03)], .004 * f, .006, .001, m)


def gordo(cara="redonda"):
    d = {"neck/neck-double-incr": .3, "torso/torso-vshape-decr": .8, "torso/measure-shoulder-dist-decr": .7}
    d.update(ROSTROS[cara]); d.update(GESTO)
    b = empezar(extremo(dict(musculo=.2, edad=.62, detalles=d), 1.75),
        brazo=(.66, -1, .02), antebrazo=(.187, -1, -.09), sep_pie=.045)
    a = b.art; tor = b.zona("Cadera", "Tronco", "Pecho")
    sinb = 1 - b.alisar_mascara(b.zona(*BRAZOS))
    tp = np.clip(tor + b.zona("MusloIzq", "MusloDer") * .5, 0, 1) * sinb
    # panza: una bola alta y otra más abajo que cuelga sobre el pantalón
    b.globo((0, 1.10, -.04), (.262, .20, .275), tp, .05)
    b.globo((0, .985, -.075), (.285, .150, .285), tp, .035)
    # rollos de los costados y de la espalda
    b.globo((.160, 1.030, .005), (.130, .085, .125), tp, .035, dos=True)
    b.globo((.125, 1.195, .025), (.130, .075, .105), tp, .035, dos=True)
    # pechos caídos
    b.globo((.108, 1.255, -.125), (.098, .078, .082), sinb, .022, dos=True)
    # cola y muslos
    b.globo((.092, .895, .085), (.128, .125, .115), None, .04, dos=True)
    for s in ("Izq", "Der"):
        b.grosor(a["Muslo" + s], a["Rodilla" + s], [(-.1, 1), (.15, 1.10), (.55, 1.16), (.9, 1.05), (1, 1)], b.zona("Muslo" + s))
        b.grosor(a["Rodilla" + s], a["Tobillo" + s], [(0, 1), (.3, 1.10), (.75, 1.04), (.93, 1.0)], b.zona("Rodilla" + s))
        b.grosor(a["Hombro" + s], a["Codo" + s], [(-.2, 1), (.25, 1.08), (.7, 1.13), (1, 1.04)], b.zona("Hombro" + s))
    b.suave(3, tp)
    t = np.clip(tor + b.zona("MusloIzq", "MusloDer"), 0, 1) * sinb
    # pliegues: debajo de la panza, de los pechos, costados y espalda
    b.pliegue([(-.27, .955, .0), (-.2, .885, -.13), (0, .865, -.2), (.2, .885, -.13), (.27, .955, .0)], .016, .013, .006, t)
    b.pliegue([(.02, 1.21, -.27), (.09, 1.185, -.25), (.17, 1.20, -.19), (.21, 1.25, -.1)], .010, .009, .003, t, dos=True)
    b.pliegue([(.30, 1.115, -.03), (.27, 1.115, .09), (.15, 1.12, .17), (.05, 1.125, .19)], .012, .012, .005, t, dos=True)
    b.pliegue([(.25, 1.245, .02), (.2, 1.24, .12), (.10, 1.25, .17)], .007, .010, .003, t, dos=True)
    b.bulto((0, 1.0, -.36), (.016, .013, .05), -.03, (0, 0, -1), t)       # ombligo
    b.suave(1)
    papada(b, a)
    b.ancho([(.95, 1), (1.04, .80), (1.12, .76), (1.22, .88), (1.32, 1)], tp * escalon(b.v[:, 2], .0, .08), 2, .0)
    cabeza_grande(b, 1.09)
    return b


def flaco(cara="huesuda"):
    d = {"torso/measure-shoulder-dist-decr": .55, "neck/neck-scale-vert-incr": .45, "hip/hip-scale-horiz-decr": .8,
         "torso/torso-scale-depth-decr": .3}
    d.update(ROSTROS[cara]); d.update(GESTO)
    b = empezar(armar(musculo=.0, peso=.0, edad=.6, altura=.525, detalles=d), brazo=(.09, -1, .05), sep_pie=.0)
    a = b.art; k = a["Hombro" + "Der"][1] / 1.458
    tor = b.zona("Cadera", "Tronco", "Pecho"); sinb = 1 - b.alisar_mascara(b.zona(*BRAZOS), 3)
    y = lambda f: f * k
    # la cintura no se afina como un reloj de arena: tubo flojo con panza chica y caída
    tm = b.alisar_mascara(np.clip(tor + b.zona("MusloIzq", "MusloDer"), 0, 1)) * sinb
    b.contorno([(y(.84), .150), (y(.93), .150), (y(1.02), .140), (y(1.10), .124), (y(1.18), .128), (y(1.27), .138)], tm)
    b.contorno([(y(.95), .085), (y(1.03), .098), (y(1.10), .088), (y(1.17), .092), (y(1.27), .105)], tm, 2, -1)
    b.bulto((0, y(1.03), -.08), (.080, .062, .07), .016, (0, 0, -1), tor)
    b.suave(3, tor * sinb)
    for s, e in (("Izq", -1), ("Der", 1)):
        # rodillas, codos y tobillos nudosos entre huesos finos
        pierna = b.zona("Muslo" + s, "Rodilla" + s)
        r = a["Rodilla" + s]
        b.bulto((r[0], r[1] + .012, r[2] - .055), (.030, .036, .03), .013, (0, 0, -1), pierna)
        b.bulto((r[0] + .045, r[1], r[2]), (.02, .035, .035), .009, None, pierna); b.bulto((r[0] - .045, r[1], r[2]), (.02, .035, .035), .009, None, pierna)
        b.bulto((r[0], r[1] - .062, r[2] - .05), (.014, .02, .03), .006, (0, 0, -1), pierna)
        o = a["Codo" + s]; bz = b.zona("Hombro" + s, "Codo" + s)
        b.bulto((o[0], o[1] + .004, o[2] + .035), (.018, .022, .02), .012, (0, 0, 1), bz)
        b.bulto((o[0] + e * .03, o[1] + .008, o[2]), (.014, .02, .02), .005, None, bz)
        h = a["Hombro" + s]
        b.bulto((h[0] + e * .012, h[1] + .045, h[2] + .0), (.026, .016, .026), .010, (0, 1, 0))
        # clavícula, con el hueco de arriba
        cl = [(e * .018, y(1.452), -.06), (e * .06, y(1.462), -.066), (e * .11, y(1.472), -.045), (e * .150, y(1.488), -.018)]
        b.cordon(cl, .0085, .0075, sinb, puntas=.12)
        b.bulto((e * .075, y(1.492), -.035), (.036, .014, .024), -.012, (0, 1, .3), sinb)
        # costillas: bajan hacia adelante
        for i in range(6):
            yy = y(1.335 - i * .036)
            b.cordon([(e * .030 + e * .004 * i, yy + .004, -.12), (e * .075, yy - .012, -.10), (e * .115, yy + .004, -.04), (e * .118, yy + .03, .03), (e * .08, yy + .05, .09)],
                     .0046, .0085, tor * sinb, puntas=.18)
        b.cordon([(e * .018, y(1.155), -.1), (e * .055, y(1.115), -.09), (e * .098, y(1.085), -.05)], .007, .011, tor * sinb)
        # cadera marcada y omóplato
        b.cordon([(e * .078, y(.985), -.085), (e * .108, y(1.02), -.055), (e * .128, y(1.035), -.0)], .009, .012, tor * sinb)
        b.cordon([(e * .055, y(1.40), .12), (e * .065, y(1.33), .13), (e * .085, y(1.265), .125)], .010, .013, sinb)
        # tendones del cuello
        b.cordon([(e * .055, y(1.60), -.0), (e * .035, y(1.53), -.045), (e * .014, y(1.462), -.062)], .0055, .007, b.zona("Cabeza", "Pecho"))
    for i in range(12):  # vértebras
        b.bulto((0, y(1.46 - i * .036), .13), (.010, .010, .06), .0050, (0, 0, 1), tor)
    b.bulto((0, y(1.28), -.12), (.022, .05, .04), -.010, (0, 0, -1), tor)      # esternón hundido
    b.bulto((0, y(1.075), -.12), (.009, .008, .04), -.012, (0, 0, -1), tor)      # ombligo
    b.bulto((0, y(1.545), -.065), (.012, .014, .02), .012, (0, 0, -1), b.zona("Cabeza", "Pecho"))  # nuez
    b.suave(1, None, .4)
    b.doblar(a, y(1.12), y(1.50), 13); b.doblar(a, y(1.50), y(1.60), -7)
    cabeza_grande(b, 1.07)
    return b


def neutro(cara="comun"):
    d = {"stomach/stomach-pregnant-incr": .30, "stomach/stomach-tone-decr": 1.0, "torso/torso-vshape-decr": .8,
         "torso/torso-muscle-pectoral-decr": 1.0, "torso/measure-shoulder-dist-decr": .5}
    d.update(ROSTROS[cara]); d.update(GESTO)
    b = empezar(armar(musculo=.08, peso=.68, edad=.6, detalles=d), brazo=(.17, -1, .03))
    a = b.art; tor = b.zona("Cadera", "Tronco", "Pecho"); sinb = 1 - b.alisar_mascara(b.zona(*BRAZOS))
    t = tor * sinb
    b.globo((0, 1.025, -.058), (.150, .125, .125), t, .04)                     # pancita de cerveza
    b.globo((.105, 1.025, .025), (.070, .050, .080), t, .025, dos=True)          # flotadores
    b.globo((.075, 1.262, -.082), (.060, .048, .052), sinb, .02, dos=True)
    b.pliegue([(.02, 1.225, -.16), (.075, 1.212, -.15), (.125, 1.235, -.10)], .005, .008, .002, t, dos=True)
    b.pliegue([(-.14, .975, -.05), (-.08, .935, -.12), (0, .922, -.14), (.08, .935, -.12), (.14, .975, -.05)], .006, .009, .003, t)
    b.bulto((0, 1.02, -.20), (.012, .009, .05), -.018, (0, 0, -1), t)
    b.suave(2, t)
    b.doblar(a, 1.15, 1.48, 7); b.doblar(a, 1.48, 1.56, -5)
    cabeza_grande(b, 1.08)
    return b


def pecho_liso(b):
    """Las mujeres llevan siempre algo puesto: el frente queda liso, como debajo de una musculosa.
    La profundidad se promedia en una grilla vista de frente (así no quedan puntas)."""
    from scipy.ndimage import gaussian_filter, map_coordinates
    y = b.art["Pecho"][1]; v = b.v; n = b.n()
    fr = (v[:, 2] < -.01) & (n[:, 2] < -.05) & (b.zona(*BRAZOS) < .4) & (np.abs(v[:, 1] - y) < .32)
    P, W = .004, 200; g = lambda q: (q[:, 1] - y) / P + W / 2; k = lambda q: q[:, 0] / P + W / 2
    a, c = np.zeros((W, W)), np.zeros((W, W)); i, j = g(v[fr]).round().astype(int), k(v[fr]).round().astype(int)
    np.add.at(a, (i, j), v[fr, 2]); np.add.at(c, (i, j), 1); hay = c > 0; a[hay] /= c[hay]
    a = gaussian_filter(a, 9) / np.maximum(gaussian_filter(hay * 1., 9), 1e-4)
    m = np.exp(-((v[:, 1] - y - .01) / .15) ** 4) * fr * escalon(-n[:, 2], .1, .45); m = b.alisar_mascara(m, 6)
    nz = map_coordinates(a, [g(v), k(v)], order=1, mode="nearest"); b.v[:, 2] += (nz - v[:, 2]) * m
    b.suave(12, m)


def gorda(cara="pera"):
    """Mujer grande con forma de pera: cadera y muslos anchos, brazos blandos."""
    d = {"torso/measure-shoulder-dist-decr": .8, "hip/hip-scale-horiz-incr": .5, "buttocks/buttocks-volume-incr": .7,
         "breast/female-old-averagemuscle-maxweight-maxcup-minfirmness": .3, "neck/neck-double-incr": .25, "breast/breast-trans-down": .5}
    d.update(ROSTROS[cara]); d.update(GESTO)
    b = empezar(extremo(dict(sexo=0, musculo=.25, edad=.62, altura=.47, detalles=d), 1.45),
        brazo=(.52, -1, .02), sep_pie=.03)
    a = b.art; k = a["Muslo" + "Der"][1] / .93
    tor = b.zona("Cadera", "Tronco", "Pecho"); sinb = 1 - b.alisar_mascara(b.zona(*BRAZOS))
    tp = np.clip(tor + b.zona("MusloIzq", "MusloDer") * .7, 0, 1) * sinb
    y = lambda f: f * k
    b.globo((0, y(1.02), -.065), (.215, .130, .195), tp, .05)                    # panza baja y blanda
    b.globo((.165, y(.90), .015), (.125, .150, .135), tp, .045, dos=True)         # cartucheras
    b.globo((.130, y(1.09), .01), (.100, .062, .105), tp, .03, dos=True)
    b.globo((.095, y(1.215), .045), (.105, .055, .080), tp, .03, dos=True)        # rollo del corpiño
    for s in ("Izq", "Der"):
        b.grosor(a["Muslo" + s], a["Rodilla" + s], [(-.1, 1), (.2, 1.12), (.6, 1.12), (.9, 1.08), (1, 1)], b.zona("Muslo" + s))
        b.grosor(a["Rodilla" + s], a["Tobillo" + s], [(0, 1), (.3, 1.10), (.75, 1.12), (.95, 1.0)], b.zona("Rodilla" + s))
        b.grosor(a["Hombro" + s], a["Codo" + s], [(-.1, 1), (.3, 1.12), (.7, 1.20), (1, 1.05)], b.zona("Hombro" + s))
    b.suave(4, tp); pecho_liso(b)
    b.pliegue([(-.24, y(.965), -.02), (-.15, y(.905), -.13), (0, y(.885), -.18), (.15, y(.905), -.13), (.24, y(.965), -.02)], .012, .012, .005, tp)
    b.pliegue([(.235, y(1.055), -.03), (.21, y(1.05), .06), (.12, y(1.055), .13)], .009, .011, .004, tp, dos=True)
    b.pliegue([(.20, y(1.155), -.02), (.17, y(1.15), .08), (.08, y(1.16), .13)], .008, .010, .004, tp, dos=True)
    b.bulto((0, y(1.03), -.26), (.015, .011, .05), -.022, (0, 0, -1), tp)
    b.suave(1)
    papada(b, a, .42)
    cabeza_grande(b, 1.09)
    return b


def flaca(cara="caballo"):
    """Mujer alta y angosta, hombros caídos, cadera de hueso y espalda redonda."""
    d = {"torso/measure-shoulder-dist-decr": .5, "neck/neck-scale-vert-incr": .5, "hip/hip-scale-horiz-decr": .3,
         "breast/female-old-minmuscle-minweight-mincup-minfirmness": 1.0, "torso/torso-scale-depth-decr": .3, "buttocks/buttocks-volume-decr": .8}
    d.update(ROSTROS[cara]); d.update(GESTO)
    b = empezar(armar(sexo=0, musculo=.0, peso=.04, edad=.62, altura=.60, detalles=d), brazo=(.10, -1, .05))
    a = b.art; k = a["HombroDer"][1] / 1.458
    tor = b.zona("Cadera", "Tronco", "Pecho"); sinb = 1 - b.alisar_mascara(b.zona(*BRAZOS), 3); y = lambda f: f * k
    tm = b.alisar_mascara(np.clip(tor + b.zona("MusloIzq", "MusloDer"), 0, 1)) * sinb
    b.contorno([(y(.86), .155), (y(.95), .150), (y(1.03), .134), (y(1.11), .118), (y(1.19), .120), (y(1.27), .128)], tm)
    b.bulto((0, y(1.02), -.08), (.075, .055, .07), .014, (0, 0, -1), tor)
    b.suave(3, tor * sinb)
    for s, e in (("Izq", -1), ("Der", 1)):
        pierna = b.zona("Muslo" + s, "Rodilla" + s); r = a["Rodilla" + s]
        b.bulto((r[0], r[1] + .012, r[2] - .05), (.027, .034, .03), .010, (0, 0, -1), pierna)
        b.bulto((r[0] + .04, r[1], r[2]), (.02, .03, .03), .007, None, pierna); b.bulto((r[0] - .04, r[1], r[2]), (.02, .03, .03), .007, None, pierna)
        o = a["Codo" + s]; b.bulto((o[0], o[1] + .004, o[2] + .032), (.016, .020, .02), .010, (0, 0, 1), b.zona("Hombro" + s, "Codo" + s))
        h = a["Hombro" + s]; b.bulto((h[0] + e * .010, h[1] + .042, h[2]), (.022, .014, .024), .008, (0, 1, 0))
        b.cordon([(e * .016, y(1.452), -.05), (e * .055, y(1.460), -.056), (e * .10, y(1.468), -.038), (e * .135, y(1.482), -.015)], .0075, .0070, sinb, puntas=.12)
        b.bulto((e * .068, y(1.488), -.03), (.033, .013, .024), -.010, (0, 1, .3), sinb)
        for i in range(3):
            yy = y(1.24 - i * .036)
            b.cordon([(e * .05, yy - .008, -.10), (e * .100, yy + .004, -.04), (e * .105, yy + .03, .03), (e * .07, yy + .05, .09)], .0036, .0080, tor * sinb, puntas=.2)
        b.cordon([(e * .074, y(.985), -.085), (e * .105, y(1.02), -.055), (e * .125, y(1.035), .0)], .009, .012, tor * sinb)
        b.cordon([(e * .050, y(1.40), .12), (e * .060, y(1.33), .13), (e * .078, y(1.265), .125)], .008, .012, sinb)
        b.cordon([(e * .050, y(1.60), .0), (e * .032, y(1.53), -.04), (e * .013, y(1.462), -.055)], .0045, .0065, b.zona("Cabeza", "Pecho"))
    for i in range(12): b.bulto((0, y(1.46 - i * .036), .12), (.009, .010, .06), .0040, (0, 0, 1), tor)
    pecho_liso(b); b.suave(1, None, .4)
    b.doblar(a, y(1.12), y(1.50), 11); b.doblar(a, y(1.50), y(1.60), -6)
    cabeza_grande(b, 1.08)
    return b


def enano(cara="frentudo"):
    """Persona de talla baja: tronco casi normal, brazos y piernas cortos y gruesos, cabeza grande."""
    d = {"stomach/stomach-pregnant-incr": .35, "stomach/stomach-tone-decr": .8, "buttocks/buttocks-volume-incr": .6,
         "torso/torso-scale-vert-decr": .5, "torso/torso-vshape-decr": .5}
    d.update(ROSTROS[cara]); d.update(GESTO)
    b = empezar(armar(musculo=.40, peso=.78, edad=.58, altura=.44, detalles=d), brazo=(.36, -1, .03), sep_pie=.035, corto=(.55, .64, .86))
    a = b.art; tor = b.zona("Cadera", "Tronco", "Pecho"); sinb = 1 - b.alisar_mascara(b.zona(*BRAZOS)); t = tor * sinb
    y = a["Cadera"][1]
    b.globo((0, y + .075, -.06), (.150, .115, .125), t, .04)
    for s in ("Izq", "Der"):
        b.grosor(a["Muslo" + s], a["Rodilla" + s], [(0, 1), (.4, 1.06), (.8, 1.04), (1, 1)], b.zona("Muslo" + s))
        b.grosor(a["Rodilla" + s], a["Tobillo" + s], [(0, 1), (.35, 1.10), (.8, 1.04), (.95, 1)], b.zona("Rodilla" + s))
    b.suave(3, np.clip(t + b.zona(*PIERNAS), 0, 1))
    b.bulto((0, y + .07, -.2), (.012, .009, .05), -.018, (0, 0, -1), t)
    cabeza_grande(b, 1.12)
    return b


TODOS = dict(neutro=neutro, gordo=gordo, flaco=flaco, gorda=gorda, flaca=flaca, enano=enano)


def ojos(b):
    """Globos oculares de la base, con iris pintado (el color real lo pone el juego)."""
    i = indices("helper-l-eye"); j = indices("helper-r-eye")
    ids = np.concatenate([i, j]); m = -np.ones(len(b.ayudas), int); m[ids] = np.arange(len(ids))
    q = [[m[k] for k in CARAS[f]] for g in ("helper-l-eye", "helper-r-eye") for f in GRUPOS[g]]
    v = b.ayudas[ids]; col = np.zeros((len(v), 3))
    for s in (slice(0, len(i)), slice(len(i), None)):
        c = v[s].mean(0); r = np.linalg.norm(v[s] - c, axis=1).max(); d = (v[s] - c) / r
        ang = np.degrees(np.arccos(np.clip(-d[:, 2], -1, 1)))
        col[s] = np.where(ang[:, None] < 12, [.01, .01, .01], np.where(ang[:, None] < 29, [.09, .05, .025], [.72, .66, .6]))
    return v, q, col


def guardar(f, b):
    v, q, col = ojos(b)
    q = np.array([(c + [c[0]])[:4] if len(c) < 4 else c for c in q])
    d = dict(partes=np.array(["", "ojo"]), v=b.v, q=np.array(b.c), ojov=v, ojoq=q, ojocol=col)
    if hasattr(b, "col"): d["col"] = b.col
    np.savez(f, **d)


if __name__ == "__main__":
    sal = sys.argv[1]
    for n in sys.argv[2:] or TODOS:
        b = TODOS[n]()
        guardar(os.path.join(sal, n + ".npz"), b)
        print(n, "alto", round(b.v[:, 1].max(), 3))
