# TECHOS (23/12/2026): escaleras de fuera, trampillas, cosas de azotea y trastos de ático -> assets/casas/*.glb
#   Blender --background --python _referencias/blender/techos/piezas_techos.py [-- <repo> solo=a,b]
# Coordenadas de Godot (y arriba). Las escaleras miran a +Z (hacia fuera de la pared); la pared está en z = 0.
import math
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AQUI, "..", "casas"))
if "--" not in sys.argv:
    sys.argv += ["--", os.path.abspath(os.path.join(AQUI, "..", "..", ".."))]
from taller_casas import *  # noqa: E402,F401,F403
import taller_energia as T  # noqa: E402

rng = T.rng
FE = "7d5a44"      # hierro pintado hace mucho
FE2 = "5c4a40"
TABLON = "9c7c5a"
VIEJA = "8a7258"
SUELO = set()


# ------------------------------------------------------------------ escalera de gato (0,3 m entre peldaños)
def _gato(p, n, aros):
    for x in (-.23, .23):
        caja(p, (x, n * .15, .22), (.012, n * .3 + .004, .055), "oxido", varia(FE, .1), .003, 1)
    for i in range(n):
        y = .15 + i * .3
        dob = rng.choice((0, 0, 0, .012))
        tubo(p, [(-.23, y, .22), (0, y - dob, .22), (.23, y, .22)], .012, "metal", varia("8d8076", .15), 7, False)
    for x in (-.23, .23):
        caja(p, (x, .3, .1), (.04, .012, .24), "oxido", FE2, .002, 1)
        caja(p, (x, .3, .006), (.1, .12, .012), "oxido", FE2, .003, 1)
        disco(p, (x, .33, .014), "z", .012, .012, "metal", GRIS, 6)
    if aros:
        for y in (.3, .9):
            pts = [(-.23, y, .24)] + [(.36 * math.cos(math.radians(a)), y, .56 + .4 * math.sin(math.radians(a))) for a in range(200, -21, -20)][::1] + [(.23, y, .24)]
            pts = [(-.23, y, .24), (-.35, y, .42)] + [(-.37 * math.cos(math.radians(a)), y, .6 + .38 * math.sin(math.radians(a))) for a in range(0, 181, 20)] + [(.35, y, .42), (.23, y, .24)]
            tubo(p, pts, .011, "oxido", varia(FE, .1), 6, False, (1, 1.6))
        for a in (0, 45, 90, 135, 180):
            x, z = -.37 * math.cos(math.radians(a)), .6 + .38 * math.sin(math.radians(a))
            tubo(p, [(x, 0, z), (x, n * .3, z)], .009, "oxido", varia(FE, .12), 5, False)


def gato_tramo():
    _gato(pieza("gato_tramo"), 4, False)


def gato_aros():
    _gato(pieza("gato_aros"), 4, True)


def gato_cima():
    """Pasamanos que suben por encima del pretil y bajan al techo (0 = altura del techo; pretil hasta .8)."""
    p = pieza("gato_cima")
    for i in range(3):
        tubo(p, [(-.23, .15 + i * .3, .22), (.23, .15 + i * .3, .22)], .012, "metal", GRIS, 7, False)
    for x in (-.23, .23):
        k = -1 if x < 0 else 1
        tubo(p, codo([(x, 0, .22), (x + k * .05, 1.62, .22), (x + k * .05, 1.62, -.62), (x + k * .05, .02, -.62)], .22, 6), .02, "oxido", varia(FE, .08), 8)
        caja(p, (x + k * .05, .012, -.62), (.13, .02, .13), "oxido", FE2, .003, 1)
    caja(p, (0, .84, -.12), (.5, .03, .5), "metal", GRIS, .004, 1)
    for z in (-.3, -.18, -.06, .06):
        caja(p, (0, .862, z), (.46, .014, .02), "metal", "a09a90", .002, 1)


# ------------------------------------------------------------------ escalera de incendios (sube 3 m en 3,6 m hacia +X)
def _reja(p, x0, x1, z0, z1, y, paso=.075):
    """Suelo de pletinas: se ve a través."""
    n = int((x1 - x0) / paso)
    for i in range(n + 1):
        caja(p, (x0 + (x1 - x0) * i / n, y - .016, (z0 + z1) / 2), (.007, .03, z1 - z0), "metal", varia("8a7c70", .15), 0, 1)
    for z in (z0, (z0 + z1) / 2, z1):
        caja(p, ((x0 + x1) / 2, y - .02, z), (x1 - x0, .036, .012), "oxido", varia(FE, .1), .002, 1)


def _baranda(p, a, b, tramos, alto=1.02, mat="oxido", tinte=FE):
    """De a hasta b (puntos del suelo), con dos pasamanos y barrotes."""
    va, vb = Vector(a), Vector(b)
    up = Vector((0, 1, 0))
    for (h, r) in ((alto, .021), (alto * .52, .013)):
        tubo(p, [tuple(va + up * h), tuple(vb + up * h)], r, mat, varia(tinte, .08), 8)
    for i in range(tramos + 1):
        q = va.lerp(vb, i / tramos)
        tubo(p, [tuple(q - up * .08), tuple(q + up * alto)], .016, mat, varia(tinte, .1), 6)


def incendio_tramo():
    p = pieza("incendio_tramo")
    ang = math.degrees(math.atan2(3, 3.6))
    largo = math.hypot(3, 3.6)
    for z in (.02, .88):
        with mover(1.8, 1.5 - .06, z, rz=ang):
            caja(p, (0, 0, 0), (largo + .1, .2, .012), "oxido", varia(FE, .06), .003, 1)
            for y in (-.1, .1):
                caja(p, (0, y, .02 if z < .5 else -.02), (largo + .1, .012, .05), "oxido", varia(FE, .06), .002, 1)
    n = 15
    for i in range(1, n):
        x, y = 3.6 * i / n - .12, 3 * i / n
        if i == 9:
            with mover(x + .12, y - .02, .45, rx=4, rz=-5):
                for k in range(3):
                    caja(p, (-.09 + k * .09, 0, 0), (.03, .024, .84), "oxido", varia(FE, .15), .002, 1)
            continue
        for k in range(4):
            caja(p, (x + .012 + k * .072, y - .012, .45), (.028, .024, .84), "metal", varia("8f8176", .14), .002, 1)
        caja(p, (x - .012, y - .012, .45), (.02, .045, .84), "oxido", varia(FE2, .1), .002, 1)
    _baranda(p, (0, 0, .88), (3.6, 3, .88), 4)


def incendio_rellano():
    """Rellano de 1,1 x 1,9 (x de 0 a 1,1); el borde de fuera (x = 1,1) y el frente (z = 1,9) con baranda."""
    p = pieza("incendio_rellano")
    _reja(p, 0, 1.1, .04, 1.86, 0)
    for z in (.03, 1.87):
        caja(p, (.55, -.07, z), (1.1, .14, .05), "oxido", varia(FE, .08), .004, 1)
    for x in (.02, 1.08):
        caja(p, (x, -.07, .95), (.05, .14, 1.86), "oxido", varia(FE, .08), .004, 1)
    for x in (.12, .98):      # ménsulas a la pared
        tubo(p, [(x, -.1, 1.75), (x, -1.25, .03)], .03, "oxido", varia(FE2, .1), 7)
        caja(p, (x, -1.28, .012), (.16, .26, .024), "oxido", FE2, .004, 1)
        caja(p, (x, -.07, .012), (.16, .26, .024), "oxido", FE2, .004, 1)
        for y in (-1.36, -1.2):
            disco(p, (x, y, .03), "z", .016, .016, "metal", GRIS, 6)
    _baranda(p, (1.08, 0, .04), (1.08, 0, 1.87), 3)
    _baranda(p, (0, 0, 1.87), (1.08, 0, 1.87), 2)


def incendio_paso():
    """Escalón doble para salvar el pretil (.78): sube desde z = 1,0 y baja hasta z = -1,0. Ancho .9 en x."""
    p = pieza("incendio_paso")
    for s in (1, -1):
        for i in range(3):
            y, z = .2 + i * .2, s * (.88 - i * .2)
            for k in range(3):
                caja(p, (0, y - .012, z - .07 + k * .07), (.84, .024, .03), "metal", varia("8f8176", .14), .002, 1)
        for x in (-.43, .43):
            tubo(p, [(x, 0, s * 1.0), (x, .76, s * .24)], .024, "oxido", varia(FE, .1), 7)
    _reja(p, -.43, .43, -.28, .28, .79)
    for x in (-.45, .45):
        tubo(p, codo([(x, 0, 1.0), (x, 1.0, .98), (x, 1.7, .25), (x, 1.7, -.25), (x, 1.0, -.98), (x, 0, -1.0)], .12, 4), .019, "oxido", varia(FE, .08), 8)
        tubo(p, [(x, .78, .26), (x, 1.68, .26)], .014, "oxido", FE, 6)
        tubo(p, [(x, .78, -.26), (x, 1.68, -.26)], .014, "oxido", FE, 6)


# ------------------------------------------------------------------ escalera de madera (sube 3 m en 3,4 m hacia -X) y rellano
def madera_tramo():
    p = pieza("madera_tramo")
    ang = math.degrees(math.atan2(3, 3.4))
    largo = math.hypot(3, 3.4)
    for z in (.05, .93):
        with mover(1.7, 1.5 - .1, z, rz=ang):
            caja(p, (0, 0, 0), (largo + .12, .24, .055), "madera", varia(VIEJA, .08), .008, .8)
    n = 13
    for i in range(1, n):
        with mover(3.4 * i / n - .03, 3 * i / n - .02, .49, ry=rng.uniform(-1.2, 1.2), rx=rng.uniform(-1, 1)):
            caja(p, (0, 0, 0), (.27, .042, .92 + rng.uniform(0, .06)), "madera", varia(TABLON, .16), .007, .7)
            for z in (-.4, .4):
                disco(p, (0, .022, z), "y", .007, .006, "oxido", OXIDO, 6)
    for i in range(5):
        x = 3.4 * i / 4
        y = 3 * i / 4
        caja(p, (x, y + .45, .98), (.075, 1.2, .06), "madera", varia(VIEJA, .12), .008, .8)
    for (h, a) in ((1.0, .1), (.55, .08)):
        with mover(1.7, 1.5 + h, 1.02, rz=ang + (.8 if h < .9 else 0)):
            caja(p, (0, 0, 0), (largo + .1, a, .035), "madera", varia(VIEJA, .1), .008, .8)
    for x, y in ((1.9, 1.6),):    # puntal de en medio
        caja(p, (x, y / 2, .93), (.1, y, .1), "madera", varia(VIEJA, .1), .012, .8)
        with mover(x, .8, .5, rx=48):
            caja(p, (0, 0, 0), (.06, 1.15, .035), "madera", varia(VIEJA, .12), .006, .8)
    caja(p, (.02, .03, .49), (.5, .07, 1.05), "hormigon", HORMIGON, .015, 1)


def madera_rellano():
    """1,2 x 1,1 (x de 0 a 1,2, z de 0 a 1,1), a 3 m del suelo; la escalera llega por x = 0."""
    p = pieza("madera_rellano")
    for i in range(7):
        caja(p, (.6, -.022, .08 + i * .157), (1.2 + rng.uniform(-.02, .04), .042, .148), "madera", varia(TABLON, .16), .006, .7)
    for x in (.06, 1.14):
        caja(p, (x, -.12, .55), (.06, .16, 1.08), "madera", varia(VIEJA, .1), .008, .8)
        caja(p, (x, -1.5 + .5, 1.04), (.11, 4.0, .11), "madera", varia(VIEJA, .1), .012, .8)
    for q in (1, -1):
        with mover(.6, -1.6, 1.04, rz=q * 58):
            caja(p, (0, 0, q * .03), (2.0, .09, .03), "madera", varia(VIEJA, .14), .006, .8)
    for (h, a) in ((.98, .1), (.52, .09)):
        caja(p, (.6, h, 1.1), (1.2, a, .035), "madera", varia(VIEJA, .1), .008, .8)
        caja(p, (1.2, h, .55), (.035, a, 1.1), "madera", varia(VIEJA, .1), .008, .8)
    caja(p, (1.14, .5, .05), (.08, 1.04, .08), "madera", varia(VIEJA, .1), .008, .8)
    for x in (.06, 1.14):
        caja(p, (x, -2.98, 1.04), (.3, .08, .3), "hormigon", HORMIGON, .012, 1)


# ------------------------------------------------------------------ de mano (a lo largo de +Y, peldaños cada .3; mira a +Z)
def _mano(p, n, ancho=.44):
    L = n * .3 + .25
    for s in (-1, 1):
        tubo(p, [(s * (ancho / 2 + .05), 0, 0), (s * (ancho / 2 + .02), L * .5, .012), (s * ancho / 2, L, 0)], .034, "madera", varia(VIEJA, .1), 8)
    for i in range(n):
        y = .15 + i * .3
        w = ancho / 2 + .09 - .05 * y / L
        with mover(0, y, .02, rz=rng.uniform(-1.6, 1.6)):
            if i == 5:     # uno remendado con alambre
                caja(p, (0, 0, .02), (2 * w, .06, .026), "madera", varia("b89a70", .1), .005, .8)
                for s in (-1, 1):
                    for k in range(3):
                        tubo(p, [(s * w * .8, -.05 + k * .035, -.05), (s * w * .8, -.04 + k * .035, .045)], .004, "metal", GRIS, 4, False)
            else:
                tubo(p, [(-w, 0, 0), (w, 0, 0)], .02, "madera", varia(TABLON, .16), 7)


def mano_corta():
    _mano(pieza("mano_corta"), 13)


def mano_larga():
    _mano(pieza("mano_larga"), 22)


def plegable():
    """La de la trampilla: dos tramos de madera con bisagras, 3 m."""
    p = pieza("plegable")
    for (y0, y1, z) in ((0, 1.55, 0), (1.45, 3.0, .035)):
        for x in (-.24, .24):
            caja(p, (x, (y0 + y1) / 2, z), (.035, y1 - y0, .085), "madera", varia("b08d62", .08), .006, .8)
    for i in range(10):
        caja(p, (0, .15 + i * .3, .01 if i < 5 else .045), (.46, .03, .085), "madera", varia("b89468", .12), .005, .8)
    for x in (-.265, .265):
        caja(p, (x, 1.5, .02), (.012, .26, .05), "metal", GRIS, .003, 1)
        disco(p, (x, 1.5, .02), "x", .022, .02, "metal", GRIS, 8)


# ------------------------------------------------------------------ hojas de paso (bisagra en x = 0 / z = 0)
def trampilla_madera():
    """Tapa de .92 x .92; bisagra a lo largo de X en z = 0, se extiende hacia +Z; arriba = +Y."""
    p = pieza("trampilla_madera")
    for i in range(5):
        caja(p, (-.368 + i * .184, .02, .46), (.176, .032, .92), "madera", varia(TABLON, .16), .005, .7)
    for z in (.14, .78):
        caja(p, (0, -.012, z), (.84, .03, .1), "madera", varia(VIEJA, .1), .005, .8)
    for x in (-.3, .3):
        caja(p, (x, .042, .1), (.06, .012, .2), "oxido", OXIDO, .003, 1)
    tubo(p, codo([(-.07, .035, .8), (-.07, .08, .8), (.07, .08, .8), (.07, .035, .8)], .02, 3), .008, "oxido", OXIDO, 6)


def trampilla_metal():
    p = pieza("trampilla_metal")
    caja(p, (0, .03, .48), (1.0, .05, 1.0), "chapa_techo" if False else "oxido", varia("8c9a90", .06), .01, 1)
    for a in (0, 90):
        with mover(0, .06, .48, ry=45 + a):
            caja(p, (0, 0, 0), (1.18, .014, .04), "oxido", varia("7f8c84", .08), .003, 1)
    for x in (-.32, .32):
        caja(p, (x, .05, .02), (.1, .05, .1), "metal", GRIS, .004, 1)
    tubo(p, codo([(-.1, .05, .86), (-.1, .12, .86), (.1, .12, .86), (.1, .05, .86)], .03, 3), .011, "metal", GRIS, 7)


def brocal():
    """Cerco de chapa y hormigón de la trampilla de azotea: hueco de .9, .26 de alto."""
    p = pieza("brocal")
    for s in (-1, 1):
        caja(p, (s * .5, .13, 0), (.1, .26, 1.1), "hormigon", HORMIGON, .012, 1)
        caja(p, (0, .13, s * .5), (.9, .26, .1), "hormigon", HORMIGON, .012, 1)
        caja(p, (s * .5, .265, 0), (.13, .014, 1.13), "metal", GRIS, .003, 1)
        caja(p, (0, .265, s * .5), (.88, .014, .13), "metal", GRIS, .003, 1)


def puerta_atico():
    """Hoja de tablas .86 x 1.86, bisagra en x = 0."""
    p = pieza("puerta_atico")
    for i in range(5):
        caja(p, (.09 + i * .171, .93, 0), (.165, 1.86, .032), "madera", varia("8f7450", .16), .005, .8)
    for y in (.28, 1.55):
        caja(p, (.43, y, .03), (.84, .12, .03), "madera", varia(VIEJA, .1), .006, .8)
        caja(p, (.18, y, .05), (.34, .045, .01), "oxido", OXIDO, .003, 1)
    with mover(.43, .915, .03, rz=57):
        caja(p, (0, 0, 0), (1.42, .1, .028), "madera", varia(VIEJA, .1), .006, .8)
    tubo(p, codo([(.77, .86, .02), (.77, .86, .08), (.77, 1.02, .08), (.77, 1.02, .02)], .02, 3), .009, "metal", GRIS, 6)


def _marco(p, w, h, umbral):
    for s in (-1, 1):
        caja(p, (s * (w / 2 + .05), h / 2, 0), (.1, h + .04, .2), "madera", BLANCO, .008, .8)
    caja(p, (0, h + .05, 0), (w + .24, .1, .22), "madera", BLANCO, .008, .8)
    caja(p, (0, -.02 if umbral else -.03, .02), (w + .2, .06, .28), "madera", BLANCO, .008, .8)


def marco_atico():
    _marco(pieza("marco_atico"), .9, 1.9, True)


def marco_ventana_atico():
    _marco(pieza("marco_ventana_atico"), .84, 1.1, False)


def hoja_ventana_atico():
    """Ventana de una hoja .82 x 1.06 con cruz y vidrio sucio; bisagra en x = 0."""
    p = pieza("hoja_ventana_atico")
    for x in (.035, .785):
        caja(p, (x, .53, 0), (.07, 1.06, .04), "madera", BLANCO, .006, .8)
    for y in (.035, 1.025):
        caja(p, (.41, y, 0), (.7, .07, .04), "madera", BLANCO, .006, .8)
    caja(p, (.41, .53, 0), (.04, .96, .03), "madera", BLANCO, .004, .8)
    caja(p, (.41, .62, 0), (.7, .04, .03), "madera", BLANCO, .004, .8)
    caja(p, (.41, .53, 0), (.7, .96, .006), "vidrio", "ffffff", 0, 1)


# ------------------------------------------------------------------ azotea
def ventilacion():
    p = pieza("ventilacion")
    caja(p, (0, .35, 0), (.8, .7, .6), "ladrillo", "e0c4ae", .01, .7)
    caja(p, (0, .73, 0), (.96, .07, .76), "hormigon", HORMIGON, .012, 1)
    for x in (-.2, .2):
        disco(p, (x, .86, 0), "y", .11, .22, "oxido", varia(FE, .1), 14)
        rev(p, (x, .96, 0), "y", [(.17, .02), (.17, .05), (.02, .16), (.0, .16)], "oxido", varia(FE2, .1), 14)
        for a in range(4):
            c, s = math.cos(a * math.pi / 2), math.sin(a * math.pi / 2)
            tubo(p, [(x + .1 * c, .95, .1 * s), (x + .13 * c, 1.0, .13 * s)], .006, "metal", GRIS, 4)
    for i in range(5):
        with mover(0, .25 + i * .07, .305, rx=28):
            caja(p, (0, 0, 0), (.4, .05, .006), "metal", GRIS, 0, 1)


def tanque_agua():
    """Tanque sobre patas de perfil: 1,7 de diámetro, 2,5 de alto."""
    p = pieza("tanque_agua")
    for x in (-.62, .62):
        for z in (-.62, .62):
            caja(p, (x, .45, z), (.08, .9, .08), "oxido", varia(FE, .1), .006, 1)
            caja(p, (x, .02, z), (.26, .04, .26), "hormigon", HORMIGON, .01, 1)
    for s in (-1, 1):
        with mover(0, .45, s * .62, rz=35):
            caja(p, (0, 0, 0), (1.42, .05, .012), "oxido", FE2, .002, 1)
        caja(p, (0, .88, s * .62), (1.4, .09, .09), "oxido", varia(FE, .1), .006, 1)
        caja(p, (s * .62, .88, 0), (.09, .09, 1.4), "oxido", varia(FE, .1), .006, 1)
    rev(p, (0, .93, 0), "y", [(0, 0), (.82, 0), (.85, .03), (.85, .5), (.865, .52), (.85, .54), (.85, 1.02), (.865, 1.04), (.85, 1.06), (.85, 1.4), (.8, 1.46), (.3, 1.6), (0, 1.62)], "oxido", "8fa39c", 26)
    rev(p, (.35, 2.45, 0), "y", [(0, .0), (.2, .0), (.2, .07), (.16, .1), (0, .1)], "oxido", FE2, 14)
    tubo(p, codo([(.86, 1.05, .0), (1.02, 1.05, 0), (1.02, .03, 0)], .08, 4), .035, "oxido", varia(FE, .1), 9)
    disco(p, (1.02, .7, .06), "z", .09, .02, "pintura_roja", ROJO, 14)
    for i in range(6):
        caja(p, (0, 1.05 + i * .24, .89), (.34, .02, .02), "metal", GRIS, .002, 1)
    for x in (-.17, .17):
        caja(p, (x, 1.65, .88), (.02, 1.45, .05), "oxido", FE, .002, 1)
    texto(p, "ВОДА", (-.02, 1.95, -.868), .3, .02, "pintura_roja", ROJO, 180)


def palomar():
    p = pieza("palomar")
    for x in (-.8, .8):
        for z in (-.5, .5):
            caja(p, (x, .3, z), (.08, .6, .08), "madera", varia(VIEJA, .1), .008, .8)
    caja(p, (0, .62, 0), (1.8, .05, 1.2), "madera", varia(TABLON, .1), .006, .8)
    for i in range(9):
        if i != 6:
            caja(p, (-.8 + i * .2, 1.15, -.55), (.185, 1.05, .025), "madera", varia("6f8d94", .14), .005, .8)
    for s in (-1, 1):
        for i in range(5):
            caja(p, (s * .87, 1.15, -.45 + i * .225), (.025, 1.05, .21), "madera", varia("6f8d94", .14), .005, .8)
    caja(p, (0, 1.6, .55), (1.76, .14, .03), "madera", varia("6f8d94", .1), .005, .8)
    for i in range(13):
        tubo(p, [(-.84 + i * .14, .64, .55), (-.84 + i * .14, 1.55, .55)], .004, "metal", GRIS, 4, False)
    for j in range(6):
        tubo(p, [(-.86, .75 + j * .14, .55), (.86, .75 + j * .14, .55)], .004, "metal", GRIS, 4, False)
    for x in (-.55, 0, .55):
        caja(p, (x, 1.12, -.3), (.42, .025, .4), "madera", varia(TABLON, .1), .004, .8)
        caja(p, (x, 1.18, -.1), (.42, .1, .02), "madera", varia(TABLON, .1), .004, .8)
        for k in range(14):
            a = rng.uniform(0, 6.28)
            tubo(p, [(x + .1 * math.cos(a), 1.15, -.28 + .1 * math.sin(a)), (x + .13 * math.cos(a + .9), 1.18, -.28 + .13 * math.sin(a + .9))], .004, "madera", varia("c8b070", .15), 3, False)
    with mover(0, 1.78, 0, rx=9):
        for i in range(8):
            caja(p, (-.91 + i * .26, 0, 0), (.27, .03 if i % 2 else .045, 1.5), "oxido", varia("8c7466", .16), .004, 1)


def cartel_azotea():
    """Letras de azotea sobre bastidor: 7 m. ВСЁ ХОРОШО ("Todo va bien"); una letra se está cayendo."""
    p = pieza("cartel_azotea")
    for x in (-3.3, -1.1, 1.1, 3.3):
        tubo(p, [(x, 0, 0), (x, 2.5, 0)], .035, "oxido", varia(FE, .1), 8)
        tubo(p, [(x, 1.9, 0), (x, 0, -1.3)], .025, "oxido", varia(FE, .1), 7)
        caja(p, (x, .02, -1.3), (.2, .04, .2), "hormigon", HORMIGON, .008, 1)
        caja(p, (x, .02, 0), (.2, .04, .2), "hormigon", HORMIGON, .008, 1)
    for y in (.95, 1.55, 2.2):
        tubo(p, [(-3.5, y, 0), (3.5, y, 0)], .022, "oxido", varia(FE, .1), 7)
    x = -3.15
    for k, l in enumerate("ВСЁ ХОРОШО"):
        if l != " ":
            with mover(x, 1.6 - (.22 if k == 7 else 0), .09, rz=-19 if k == 7 else rng.uniform(-1, 1)):
                texto(p, l, (0, 0, 0), .95, .1, "pintura_roja", varia(ROJO, .08))
                tubo(p, [(0, .35, -.04), (0, .4, -.09)], .01, "metal", GRIS, 4)
        x += .7


def silla_plegable():
    """Silla de jardín con el asiento de tiras."""
    p = pieza("silla_plegable")
    for x in (-.24, .24):
        tubo(p, codo([(x, 0, .26), (x, .42, -.2), (x, .95, -.34)], .06, 3), .013, "metal", "a8a49a", 7)
        tubo(p, [(x * .92, 0, -.28), (x * .92, .44, .25)], .013, "metal", "a8a49a", 7)
    for z in (.26, -.28):
        tubo(p, [(-.24, .013, z), (.24, .013, z)], .011, "metal", "a8a49a", 6)
    for i in range(6):
        caja(p, (0, .435, -.17 + i * .078), (.46, .012, .062), "madera", varia("7f9a5c" if i % 2 else CREMA, .08), .004, 1)
    for i in range(4):
        caja(p, (0, .56 + i * .095, -.235 - i * .028), (.46, .07, .012), "madera", varia("7f9a5c" if i % 2 else CREMA, .08), .004, 1)


def botellas():
    p = pieza("botellas")
    for (x, z, tumbada) in ((0, 0, 0), (.13, .05, 0), (-.1, .12, 0), (.25, -.12, 1), (-.28, -.05, 1)):
        with mover(x, .035 if tumbada else 0, z, rx=90 if tumbada else 0, ry=rng.uniform(0, 90)):
            rev(p, (0, 0, 0), "y", [(0, .0), (.034, .0), (.036, .01), (.036, .15), (.03, .18), (.013, .215), (.013, .26), (.016, .262), (.016, .275), (0, .275)], "vidrio", rng.choice(("7fa07a", "c9d6cf", "8a6a3c")), 12)
            disco(p, (0, .09, 0), "y", .037, .07, "liso", rng.choice((CREMA, "c8503c")), 12)
    caja(p, (.02, .012, -.2), (.16, .022, .12), "pintura_roja", ROJO, .003, 1)
    disco(p, (.12, .012, .2), "y", .06, .02, "metal", GRIS, 14)
    for k in range(5):
        tubo(p, [(.1 + k * .012, .026, .18 + rng.uniform(0, .04)), (.12 + k * .012, .03, .2 + rng.uniform(0, .04))], .004, "liso", "e8dcc0", 5)


def puesto_tirador():
    """Sacos de arena en U, manta y vainas: alguien esperó aquí. Nunca vino nadie."""
    p = pieza("puesto_tirador")

    def saco(q, x, y, z, a):
        with mover(x, y, z, ry=a):
            pts = []
            rev(q, (-.27, 0, 0), "x", [(0, 0), (.06, .01), (.105, .06), (.12, .15), (.125, .27), (.12, .39), (.105, .48), (.06, .53), (0, .54)], "madera", varia("a3946c", .12), 10)

    for fila in range(3):
        for i in range(3 - (fila == 2)):
            saco(p, -.55 + i * .55 + (fila % 2) * .12, .09 + fila * .165, .62 + rng.uniform(-.02, .02), rng.uniform(-6, 6))
        if fila < 2:
            for s in (-1, 1):
                saco(p, s * .85, .09 + fila * .165, .28, 90 + rng.uniform(-7, 7))
    caja(p, (0, .012, -.35), (.75, .02, 1.5), "tierra", "6b7050", .008, 1)
    caja(p, (.02, .06, -.98), (.5, .1, .26), "madera", "8a8560", .04, 1)
    for k in range(9):
        with mover(rng.uniform(.3, .7), .012, rng.uniform(-.2, .3), ry=rng.uniform(0, 180), rx=90):
            disco(p, (0, 0, 0), "y", .007, .05, "bronce", BRONCE, 7)
    caja(p, (-.52, .11, -.25), (.32, .22, .2), "madera", "5f6b4a", .008, .8)
    texto(p, "1974", (-.52, .12, -.148), .08, .004, "liso", CREMA)


# ------------------------------------------------------------------ ático
def baul():
    p = pieza("baul")
    caja(p, (0, .22, 0), (.95, .4, .52), "madera", "7a5a3c", .012, .8)
    con = [(-.26, 0)] + [(.26 * math.cos(math.radians(a)), .19 * math.sin(math.radians(a))) for a in range(170, 9, -20)] + [(.26, 0)]
    with mover(0, .425, 0, ry=90):
        extruir(p, con, -.475, .475, "madera", "84643f", .006)
    for x in (-.4, 0, .4):
        caja(p, (x, .22, 0), (.05, .42, .535), "oxido", OXIDO, .003, 1)
        with mover(x, .425, 0, ry=90):
            extruir(p, [(a * 1.03, b * 1.04) for a, b in con], -.025, .025, "oxido", OXIDO, .002)
    caja(p, (0, .4, .272), (.12, .13, .02), "bronce", BRONCE, .004, 1)
    for s in (-1, 1):
        tubo(p, codo([(s * .48, .3, -.08), (s * .53, .27, -.08), (s * .53, .27, .08), (s * .48, .3, .08)], .02, 3), .01, "oxido", FE2, 6)


def _carton(p, x, y, z, w, h, f, a, tinte="b08a5c"):
    with mover(x, y, z, ry=a):
        caja(p, (0, h / 2, 0), (w, h, f), "madera", varia(tinte, .1), .01, 1)
        caja(p, (0, h + .001, 0), (w * .98, .004, .06), "liso", "c9b48a", 0, 1)
        caja(p, (0, h * .75, f / 2 + .001), (.06, h * .5, .004), "liso", "c9b48a", 0, 1)


def cajas_viejas():
    p = pieza("cajas_viejas")
    _carton(p, 0, 0, 0, .62, .42, .46, 4)
    _carton(p, .05, .42, .02, .48, .34, .38, -9, "a47e52")
    _carton(p, .6, 0, .08, .44, .36, .42, 14, "b8925f")
    with mover(.62, .36, .1, ry=20):
        for i in range(4):
            caja(p, (0, .02 + i * .036, 0), (.26 - i * .01, .032, .19), ("pintura_roja", "madera", "pintura", "madera")[i], (ROJO, "7a6a4a", "4f6a7a", "8a7a50")[i], .003, 1)
    texto(p, "НЕ ТРОГАТЬ", (.0, .2, .236), .075, .003, "liso", "2a2420")


def colchon():
    p = pieza("colchon")

    def dibujar(q):
        caja(q, (0, .1, 0), (.82, .15, 1.85), "madera", None, .05)
        caja(q, (.02, .2, -.72), (.6, .13, .34), "madera", None, .05)
    esculpir(p, dibujar, "madera", "b5a78c", .035, 5, 1500, .03)
    for i in range(5):
        caja(p, (-.3 + i * .15, .183, .12), (.03, .012, 1.3), "liso", "7f8fa0", .003, 1)

    def manta(q):
        with mover(.1, .2, .35, ry=8):
            caja(q, (0, 0, 0), (.9, .07, .95), "madera", None, .03)
        with mover(.2, .24, .0, ry=-14):
            caja(q, (0, 0, 0), (.7, .1, .3), "madera", None, .04)
    esculpir(p, manta, "tierra", "6a5a48", .035, 5, 1400, .07)


def radio_vieja():
    p = pieza("radio_vieja")
    caja(p, (0, .19, 0), (.56, .36, .25), "madera", "7a4a2c", .035, 1)
    caja(p, (0, .24, .127), (.48, .2, .012), "madera", "c8b48a", .004, 1)
    for i in range(12):
        caja(p, (-.22 + i * .04, .24, .135), (.012, .18, .008), "madera", "8a6a44", .002, 1)
    caja(p, (0, .09, .128), (.3, .07, .012), "vidrio", "d8c890", .003, 1)
    caja(p, (.04, .09, .136), (.004, .06, .004), "pintura_roja", ROJO, 0, 1)
    for x in (-.21, .21):
        disco(p, (x, .09, .14), "z", .034, .035, "liso", "2a2420", 14)
    tubo(p, [(.2, .36, -.05), (.34, .95, -.1)], .004, "metal", GRIS, 5)


def retrato():
    """Retrato del Gran Hermano Contador: un líder que no existe. Marco dorado, cara tapada de polvo."""
    p = pieza("retrato")
    for (c, t) in (((0, .42, .02), (.62, .055, .045)), ((0, -.42, .02), (.62, .055, .045)), ((-.31, 0, .02), (.055, .895, .045)), ((.31, 0, .02), (.055, .895, .045))):
        caja(p, c, t, "bronce", "c0a050", .012, 1)
    caja(p, (0, 0, .006), (.6, .82, .012), "liso", "8a3a2c", 0, 1)
    con = [(-.24, -.4), (.24, -.4), (.23, -.24), (.1, -.14), (-.1, -.14), (-.23, -.24)]
    extruir(p, con, .012, .022, "liso", "4a4a3c", .002)
    disco(p, (0, .02, .024), "z", .135, .012, "liso", "d8b090", 22)
    caja(p, (0, -.13, .02), (.1, .1, .014), "liso", "c8a080", .004, 1)
    caja(p, (0, .14, .03), (.25, .07, .012), "liso", "3a2a20", .02, 1)
    caja(p, (0, -.035, .034), (.17, .034, .012), "liso", "3a2a20", .01, 1)
    for s in (-1, 1):
        caja(p, (s * .055, .065, .034), (.075, .022, .01), "liso", "3a2a20", .006, 1)
        disco(p, (s * .052, .03, .034), "z", .013, .006, "liso", "201814", 9)
    for k in range(3):
        extruir(p, estrella(.028, cx=-.16 + k * .06, cy=-.3), .022, .03, "bronce", "d8b850", .001)


def telarana():
    """Telaraña de rincón: dos alas en ángulo, hilos finos (x, y desde el vértice)."""
    p = pieza("telarana")
    radios = [(1.0, 0), (.95, -.32), (.75, -.62), (.45, -.85), (.05, -1.0)]
    for (x, y) in radios:
        tubo(p, [(0, 0, 0), (x * .75, y * .75, .02)], .0022, "liso", "c8c6be", 3, False)
    for k in range(1, 7):
        q = k / 7 * .75
        for a, b in zip(radios, radios[1:]):
            m = ((a[0] + b[0]) / 2 * q * .93, (a[1] + b[1]) / 2 * q * .93 - .012)
            tubo(p, [(a[0] * q, a[1] * q, .02 * q), (m[0], m[1], .02 * q + .01), (b[0] * q, b[1] * q, .02 * q)], .0018, "liso", "c8c6be", 3, False)


def destileria():
    """Fábrica casera de vodka: cocinilla, lechera, serpentín y frascos."""
    p = pieza("destileria")
    caja(p, (0, .36, 0), (1.5, .05, .6), "madera", TABLON, .008, .8)
    for x in (-.68, .68):
        for z in (-.24, .24):
            caja(p, (x, .17, z), (.07, .34, .07), "madera", VIEJA, .006, .8)
    disco(p, (-.42, .42, 0), "y", .17, .08, "oxido", FE2, 16)
    rev(p, (-.42, .46, 0), "y", [(0, 0), (.19, 0), (.2, .02), (.2, .34), (.12, .44), (.11, .52), (.13, .53), (.13, .56), (0, .57)], "metal", "b5b1a8", 20)
    for s in (-1, 1):
        tubo(p, codo([(-.42 + s * .2, .72, 0), (-.42 + s * .27, .72, 0), (-.42 + s * .27, .6, 0), (-.42 + s * .2, .6, 0)], .02, 3), .012, "metal", GRIS, 6)
    tubo(p, codo([(-.42, 1.02, 0), (-.42, 1.22, 0), (.18, 1.18, 0), (.18, .95, 0)], .1, 5), .014, "bronce", "b87848", 9)
    esp = [(.18 + .1 * math.cos(a * .5), .95 - a * .0075, .1 * math.sin(a * .5)) for a in range(0, 62)]
    tubo(p, esp, .011, "bronce", "b87848", 6)
    rev(p, (.18, .385, 0), "y", [(0, 0), (.16, 0), (.17, .3), (.18, .3), (.165, -.0)], "oxido", "8fa39c", 18)
    tubo(p, [(.28, .48, .02), (.42, .46, .06)], .01, "bronce", "b87848", 6)
    for (x, z) in ((.45, .08), (.6, -.05), (.6, .16), (.46, -.16)):
        rev(p, (x, .385, z), "y", [(0, 0), (.055, 0), (.058, .02), (.058, .15), (.04, .18), (.042, .2), (0, .2)], "vidrio", "d5e0da", 14)
        disco(p, (x, .59, z), "y", .044, .02, "metal", GRIS, 12)
    for (x, z) in ((-.3, .1), (.25, -.05)):
        caja(p, (x, .1, z), (.36, .2, .3), "madera", "8a6a44", .006, .8)
        for k in range(4):
            bola(p, (x - .1 + k * .07, .22, z + rng.uniform(-.08, .08)), .045, "tierra", varia("b89868", .1), 9, 6)
    texto(p, "ЧАЙ", (-.42, .68, .2), .1, .004, "liso", ROJO)


def archivo():
    """Archivo prohibido: fichero de cajones abierto, carpetas y una máquina de escribir."""
    p = pieza("archivo")
    caja(p, (0, .55, 0), (.5, 1.1, .5), "pintura", "6f7f6c", .008, 1)
    for i in range(4):
        z = .18 if i == 2 else 0
        caja(p, (0, .15 + i * .265, .255 + z), (.45, .24, .02), "pintura", varia("7a8a76", .05), .004, 1)
        caja(p, (0, .19 + i * .265, .27 + z), (.13, .035, .02), "metal", GRIS, .004, 1)
        if z:
            for s in (-1, 1):
                caja(p, (s * .21, .1 + i * .265, .3), (.008, .16, .3), "metal", GRIS, 0, 1)
            for k in range(7):
                caja(p, (0, .13 + i * .265, .28 + k * .022), (.38, .22 + rng.uniform(0, .04), .008), "madera", varia("d8c494", .12), .001, 1)
    for (x, z, n) in ((.55, .1, 7), (.6, -.3, 4), (-.5, .05, 9)):
        for k in range(n):
            with mover(x + rng.uniform(-.02, .02), .02 + k * .032, z, ry=rng.uniform(-12, 12)):
                caja(p, (0, 0, 0), (.24, .028, .32), "madera", varia(rng.choice(("d8c494", "c0a878", "a8503c")), .1), .002, 1)
    with mover(0, 1.1, .02):
        caja(p, (0, .05, .03), (.36, .1, .32), "liso", "2c3a34", .02, 1)
        tubo(p, [(-.24, .15, -.06), (.24, .15, -.06)], .03, "liso", "1c1a18", 10)
        caja(p, (0, .24, -.075), (.21, .22, .003), "liso", "e8e0cc", 0, 1)
        for f in range(3):
            for k in range(9):
                disco(p, (-.13 + k * .032 + f * .008, .1 - f * .016, .1 + f * .032), "y", .011, .012, "liso", "d8d0bc", 7)
    texto(p, "СОВ. СЕКРЕТНО", (0, .94, .27), .045, .003, "liso", ROJO)


TODAS = [gato_tramo, gato_aros, gato_cima, incendio_tramo, incendio_rellano, incendio_paso, madera_tramo, madera_rellano, mano_corta, mano_larga,
         plegable, trampilla_madera, trampilla_metal, brocal, puerta_atico, marco_atico, marco_ventana_atico, hoja_ventana_atico,
         ventilacion, tanque_agua, palomar, cartel_azotea, silla_plegable, botellas, puesto_tirador,
         baul, cajas_viejas, colchon, radio_vieja, retrato, telarana, destileria, archivo]
CON_SUELO = {ventilacion, tanque_agua, palomar, silla_plegable, puesto_tirador, baul, cajas_viejas, colchon, destileria, archivo}
if __name__ == "__main__":
    pide = [a for a in sys.argv if a.startswith("solo=")]
    for f in TODAS:
        if pide and f.__name__ not in pide[0][5:].split(","):
            continue
        reiniciar(7)
        T.ECONOMIA[0] = False
        f()
        armar(f.__name__, alcance=.6, mugre=.4 if f in CON_SUELO else 0, fuerza=.6, rayos=12, suelo=f in CON_SUELO)
