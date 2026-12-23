# LA PARADA DEL COMIENZO (23/12/2026): refugio de hormigón en abanico, techo, mástil del átomo, poste con flechas, buzón, teléfono,
# ciudadano que lleva cuatro años esperando y su maleta.
#   Blender -b --python _referencias/blender/campana/objetos.py -- <repo> [clave ...]
# Usa el taller de la energía (mismas texturas compartidas). El mosaico y los letreros los pone el juego (tools/campana/parada.py).
import json
import math
import os
import struct
import sys

REPO = sys.argv[sys.argv.index("--") + 1]
sys.path.insert(0, os.path.join(REPO, "_referencias", "blender", "energia"))
import taller_energia as T  # noqa: E402
from taller_energia import caja, detalle, disco, mover, pieza, rev, tornillo, tubo, codo, curva, bola  # noqa: E402

T.SALIDA = os.path.join(REPO, "assets", "campana")
ROJO, OXIDO, NEGRO, HUESO = "a8261c", "7a4426", "2a2928", "d8cba8"
R, PASO, N = 3.4, 10, 12          # el muro: 12 paneles de 10 grados en un arco de radio 3,4 (centro en z = 1,7)


def refugio(pz):
    """Muro en abanico, plinto con escalón, pilares y banco. Abierto por +Z. Unos 6,4 x 3,6 m."""
    con = [(3.6 * math.cos(math.radians(a)), 3.6 * math.sin(math.radians(a))) for a in range(20, 161, 10)]
    con = con + [(-3.6, 0.0), (-3.45, -0.55), (3.45, -0.55), (3.6, 0.0)]
    with mover(0, 0, 1.55, rx=-90):
        T.extruir(pz, con, 0.0, 0.16, "hormigon", "d6cfbf", 0.02)
    caja(pz, (0, 0.05, 2.25), (5.4, 0.1, 0.5), "hormigon", "c9c2b2", 0.02, 0.8)
    for i in range(N):
        a = (i - (N - 1) / 2) * PASO
        ancho = 2 * R * math.tan(math.radians(PASO / 2)) + 0.01
        with mover(0, 0, 1.7, ry=a):
            caja(pz, (0, 1.68, -R), (ancho, 3.06, 0.14), "pared", "e0d6bf", 0.008, 0.7)
            caja(pz, (0, 0.52, -R + 0.085), (ancho, 0.7, 0.04), "pintura_turquesa", None, 0.006, 0.7)
            caja(pz, (0, 3.02, -R + 0.09), (ancho, 0.12, 0.06), "pintura_roja", None, 0.008, 0.7)
            caja(pz, (0, 0.9, -R + 0.1), (ancho, 0.05, 0.08), "hormigon", None, 0.008, 0.7)
    for i in range(N + 1):                            # costillas por fuera, que se afinan hacia arriba
        if i % 2:
            continue
        with mover(0, 0, 1.7, ry=(i - N / 2) * PASO):
            for y, z in ((0.55, 0.42), (1.4, 0.32), (2.25, 0.22)):
                caja(pz, (0, y + 0.1, -R - 0.05 - z / 2), (0.13, 0.9, z), "hormigon", None, 0.02, 0.8)
    for s in (-1, 1):                                 # remate de los dos cantos
        with mover(0, 0, 1.7, ry=s * 60):
            caja(pz, (0, 1.66, -R + 0.05), (0.2, 3.2, 0.42), "hormigon", "d6cfbf", 0.03, 0.8)
        with mover(s * 2.86, 0, 1.75):                # pilares en V que sostienen el alero
            for g in (-13, 13):
                tubo(pz, [(0, 0.12, 0.1), (math.sin(math.radians(g)) * 3.1, 3.18, 0.35)], [0.1, 0.07], "pintura_blanca", None, 10)
    # banco curvo de listones (falta uno) sobre patas de hormigón
    for i in range(1, N - 1):
        with mover(0, 0, 1.7, ry=(i - (N - 1) / 2) * PASO):
            for k in range(4):
                if (i in (7, 8) and k == 2) or (i == 3 and k == 0):
                    continue
                caja(pz, (0, 0.6, -R + 0.24 + k * 0.125), (0.56 - k * 0.022, 0.04, 0.105), "madera", "b8573f" if k % 2 == 0 else "c9b89a", 0.006, 0.5)
            if i % 2:
                caja(pz, (0, 0.36, -R + 0.42), (0.12, 0.44, 0.46), "hormigon", None, 0.015)
    # papelera caída y un par de colillas
    with mover(2.2, 0.36, 0.55, rx=88, ry=25):
        rev(pz, (0, 0, 0), "y", [(0.13, -0.28), (0.2, 0.26), (0.21, 0.28), (0.19, 0.26), (0.12, -0.26), (0, -0.26)], "oxido", None, 14)
    for x, z, g in ((0.4, 0.2, 20), (0.7, 0.5, 80), (-1.1, 0.6, 130), (0.55, 0.9, 40)):
        with mover(x, 0.168, z, ry=g):
            tubo(pz, [(0, 0, 0), (0.05, 0, 0)], 0.006, "pared", "e8dcc0", 6)
    for i in range(N):
        with mover(0, 0, 1.7, ry=(i - (N - 1) / 2) * PASO):
            T.choque("muro%d" % i, (0, 1.6, -R - 0.02), (0.62, 3.2, 0.24))
            if 0 < i < N - 1:
                T.choque("banco%d" % i, (0, 0.32, -R + 0.38), (0.56, 0.62, 0.5))
    T.choque("suelo", (0, 0.08, 0.2), (6.2, 0.16, 3.6))


def techo(pz):
    """Cáscara de hormigón en forma de concha, levantada por delante; estrella roja arriba y viga del letrero (su cara en z = 2,86)."""
    n = 9
    for i in range(n):                                # gajos: cada uno sube hacia el borde, como una concha
        a = (i - (n - 1) / 2) * 17.5
        with mover(0, 3.24, -1.7, ry=a):
            med = math.radians(8.75)
            for k, (r0, r1, y0, y1) in enumerate(((0.12, 1.6, 0.0, 0.05), (1.6, 3.1, 0.05, 0.2), (3.1, 4.55, 0.2, 0.52))):
                gir = -math.degrees(math.atan2(y1 - y0, r1 - r0))
                with mover(0, (y0 + y1) / 2, (r0 + r1) / 2, rx=gir):
                    l = math.hypot(r1 - r0, y1 - y0) / 2 + 0.01
                    con = [(-math.tan(med) * r0, l), (math.tan(med) * r0, l), (math.tan(med) * r1, -l), (-math.tan(med) * r1, -l)]
                    with mover(rx=-90):
                        T.extruir(pz, con, -0.05, 0.06, "hormigon", "e2dac8" if i % 2 else "cfc6b4", 0.012)
            with mover(0, 0.2 + 0.32, 4.55):          # canto rojo de cada gajo
                caja(pz, (0, 0.02, 0), (2 * math.tan(med) * 4.55, 0.2, 0.07), "pintura_roja", None, 0.02, 0.6)
        if i:
            with mover(0, 3.24, -1.7, ry=a - 8.75):   # nervios por debajo
                tubo(pz, [(0, -0.09, 0.4), (0, -0.05, 1.6), (0, 0.1, 3.1), (0, 0.42, 4.5)], [0.05, 0.05, 0.045, 0.03], "hormigon", None, 6)
    caja(pz, (0, 3.2, 1.98), (6.0, 0.16, 0.2), "hormigon", None, 0.02, 0.8)
    with mover(0, 3.42, 0.55, rx=-90 - 5.5):          # la estrella de chapa del techo (se ve desde arriba)
        e = []
        for i in range(10):
            q, g = (0.95 if i % 2 == 0 else 0.38), math.radians(90 + i * 36)
            e.append((q * math.cos(g), q * math.sin(g)))
        T.extruir(pz, e, 0.02, 0.07, "pintura_roja", None, 0.01)
    for x in (-2.2, 0, 2.2):                          # soportes del letrero largo
        tubo(pz, [(x, 3.3, 2.0), (x, 3.72, 2.75)], 0.03, "oxido", None, 8)
    caja(pz, (0, 3.98, 2.82), (6.5, 0.62, 0.06), "galvanizado", None, 0.006, 0.8)
    for y in (3.66, 4.3):
        caja(pz, (0, y, 2.83), (6.6, 0.05, 0.1), "pintura_roja", None, 0.01, 0.8)
    for s in (-1, 1):
        caja(pz, (s * 3.28, 3.98, 2.83), (0.05, 0.68, 0.1), "pintura_roja", None, 0.01, 0.8)


def mastil(pz):
    """Dos cuchillas de hormigón que se juntan arriba y llevan un átomo de chapa con una estrella. 7,4 m."""
    caja(pz, (0, 0.14, 0), (1.5, 0.28, 1.1), "hormigon", "d6cfbf", 0.04, 0.8)
    for s in (-1, 1):
        for i in range(7):
            t0, t1 = i / 7, (i + 1) / 7
            x0, x1 = s * (0.46 * (1 - t0) ** 1.6 + 0.07), s * (0.46 * (1 - t1) ** 1.6 + 0.07)
            y0, y1 = 0.25 + 5.6 * t0, 0.25 + 5.6 * t1
            g = math.degrees(math.atan2(x0 - x1, y1 - y0))
            with mover((x0 + x1) / 2, (y0 + y1) / 2, 0, rz=g):
                caja(pz, (0, 0, 0), (0.09, (y1 - y0) * 1.03, 0.62 - 0.36 * (t0 + t1) / 2), "pared", "e6dcc4" if i % 2 else "ded2b8", 0.01, 0.8)
    for y in (1.6, 2.9, 4.2):
        caja(pz, (0, y, 0), (0.5 - y * 0.07, 0.06, 0.12), "oxido", None, 0.006)
    caja(pz, (0, 2.9, 0.33), (0.42, 3.4, 0.03), "pintura_roja", None, 0.008, 0.7)      # tabla del letrero vertical
    with mover(0, 6.55, 0, rz=7):
        for g in (0, 60, 120):
            with mover(rz=g):
                aro = [(0.95 * math.cos(math.radians(a)), 0.34 * math.sin(math.radians(a)), 0.12 * math.sin(math.radians(a * 2))) for a in range(0, 361, 15)]
                tubo(pz, aro, 0.028, "galvanizado", "d0c6a8", 8, False)
        for g, a in ((0, 40), (60, 200), (120, 300)):
            with mover(rz=g):
                bola(pz, (0.95 * math.cos(math.radians(a)), 0.34 * math.sin(math.radians(a)), 0.12 * math.sin(math.radians(a * 2))), 0.075, "pintura_amarilla", None, 12)
        e = []
        for i in range(10):
            q, g = (0.32 if i % 2 == 0 else 0.13), math.radians(90 + i * 36)
            e.append((q * math.cos(g), q * math.sin(g)))
        T.extruir(pz, e, -0.05, 0.05, "pintura_roja", None, 0.02)
    tubo(pz, [(0, 5.7, 0), (0, 6.3, 0)], 0.05, "oxido", None, 8)
    T.choque("pie", (0, 1.5, 0), (1.2, 3.0, 0.8))


def poste(pz):
    """Poste indicador torcido (las flechas van aparte, a 2,95, 2,5 y 2,05 m)."""
    with mover(rz=2.5):
        tubo(pz, [(0, -0.1, 0), (0, 3.25, 0)], 0.045, "galvanizado", None, 10)
        bola(pz, (0, 3.27, 0), 0.06, "pintura_roja", None, 10)
    rev(pz, (0, 0, 0), "y", [(0.24, 0), (0.22, 0.1), (0.1, 0.17), (0, 0.17)], "hormigon", None, 12)
    T.choque("palo", (0, 1.5, 0), (0.16, 3.0, 0.16))


def flecha(pz):
    """Tabla en flecha que señala a +X desde el poste; letra por las dos caras (z = ±0,03). 1,5 x 0,34 m."""
    con = [(-0.22, -0.17), (1.1, -0.17), (1.1, -0.24), (1.42, 0.0), (1.1, 0.24), (1.1, 0.17), (-0.22, 0.17), (-0.14, 0.0)]
    T.extruir(pz, con, -0.022, 0.022, "pintura_blanca", None, 0.006)
    for y in (-0.1, 0.1):
        caja(pz, (0, y, 0), (0.13, 0.035, 0.13), "oxido", None, 0.004)
        tornillo(pz, (0.045, y, 0.066), "z", 0.01)


def horario(pz):
    """Tablón del horario: dos tubos, tablero de chapa con marco y tejadillo. La hoja va en (0, 1,45), z = 0,045; 0,62 x 0,8 m."""
    with mover(rz=-1.5):
        for x in (-0.4, 0.4):
            tubo(pz, [(x, -0.05, 0), (x, 2.08, 0)], 0.028, "galvanizado", None, 10)
            for y in (1.05, 1.85):
                caja(pz, (x, y, 0.0), (0.075, 0.05, 0.075), "oxido", None, 0.006)
                tornillo(pz, (x, y, 0.04), "z", 0.011)
        caja(pz, (0, 1.45, 0.0), (0.74, 0.92, 0.03), "pintura_blanca", None, 0.006)
        for y in (0.99, 1.91):
            caja(pz, (0, y, 0.015), (0.8, 0.045, 0.06), "pintura_roja", None, 0.008)
        for x in (-0.36, 0.36):
            caja(pz, (x, 1.45, 0.015), (0.045, 0.92, 0.06), "pintura_roja", None, 0.008)
        with mover(0, 2.1, 0.06, rx=14):
            caja(pz, (0, 0, 0), (1.0, 0.03, 0.34), "pintura_roja", None, 0.008)
        T.choque("tablon", (0, 1.05, 0), (0.86, 2.1, 0.12))


def _cuerpo_buzon(pz, puerta):
    con = T.redondeo(0.46, 0.52, 0.05, 4) if puerta else None
    if puerta:
        T.extruir(pz, [(x + 0.23, y) for x, y in con], 0.0, 0.02, "pintura_roja", None, 0.006)
        caja(pz, (0.23, 0.14, 0.03), (0.3, 0.05, 0.03), "metal", "3a3632", 0.008)
        caja(pz, (0.23, 0.17, 0.05), (0.32, 0.015, 0.05), "pintura_roja", None, 0.004)
        disco(pz, (0.41, -0.05, 0.028), "z", 0.018, 0.016, "metal", None, 12)
        return


def buzon(pz):
    """Buzón de correos en pie: caja abierta por delante (la puerta va aparte, bisagra en x = -0,23, y = 1,12, z = 0,17)."""
    for x in (-0.15, 0.15):
        tubo(pz, [(x, 0, 0), (x, 0.86, 0)], 0.025, "galvanizado", None, 8)
    caja(pz, (0, 0.03, 0), (0.5, 0.06, 0.3), "hormigon", None, 0.012)
    with mover(0, 1.12, 0):
        caja(pz, (0, 0, -0.16), (0.5, 0.56, 0.025), "pintura_roja", None, 0.006)
        for s in (-1, 1):
            caja(pz, (s * 0.24, 0, 0), (0.022, 0.56, 0.33), "pintura_roja", None, 0.006)
        caja(pz, (0, -0.27, 0), (0.5, 0.022, 0.33), "pintura_roja", None, 0.006)
        rev(pz, (0, 0.17, 0), "x", [(0, -0.265), (0.2, -0.265), (0.205, -0.25), (0.205, 0.25), (0.2, 0.265), (0, 0.265)], "pintura_roja", None, 24)
        caja(pz, (0, -0.25, 0.0), (0.44, 0.012, 0.28), "metal", "4a4640", 0.002)
    T.choque("buzon", (0, 0.72, 0), (0.52, 1.44, 0.36))


def buzon_puerta(pz):
    _cuerpo_buzon(pz, True)


def sobres(pz):
    """Fajo de sobres dentro del buzón."""
    for i, (g, c) in enumerate(((4, "e6d9b8"), (-7, "d8c49a"), (12, "efe6cc"), (-3, "e0cfa8"))):
        with mover(0.01 * i, 0.012 * i, 0, ry=g):
            caja(pz, (0, 0, 0), (0.26, 0.009, 0.17), "pared", c, 0.002)
    with mover(0.03, 0.05, 0.02, ry=12):
        disco(pz, (0, 0, 0), "y", 0.022, 0.006, "pintura_roja", None, 14)


def telefono(pz):
    """Teléfono público con capota sobre un poste. El auricular cuelga del cable."""
    tubo(pz, [(0, 0, -0.1), (0, 2.1, -0.1)], 0.05, "galvanizado", None, 10)
    caja(pz, (0, 0.03, -0.1), (0.36, 0.06, 0.36), "hormigon", None, 0.012)
    caja(pz, (0, 1.65, -0.08), (0.74, 0.95, 0.05), "pintura_crema", None, 0.01, 0.6)
    for s in (-1, 1):
        with mover(s * 0.36, 1.65, 0.12):
            caja(pz, (0, 0, 0), (0.03, 0.95, 0.4), "pintura_turquesa", None, 0.01, 0.6)
            caja(pz, (0, 0.05, 0.02), (0.036, 0.45, 0.24), "vidrio", None, 0.004)
    with mover(0, 2.15, 0.13, rx=6):
        caja(pz, (0, 0, 0), (0.86, 0.05, 0.6), "pintura_turquesa", None, 0.015, 0.6)
        caja(pz, (0, 0.0, 0.31), (0.86, 0.2, 0.03), "pintura_crema", None, 0.008, 0.6)
    with detalle(0.5):
        caja(pz, (0, 1.6, 0.02), (0.3, 0.42, 0.16), "plastico", "3a3a38", 0.02, 0.4)
        disco(pz, (0.02, 1.58, 0.108), "z", 0.085, 0.016, "metal", None, 24)
        for i in range(10):
            a = math.radians(40 + i * 28)
            disco(pz, (0.02 + 0.06 * math.cos(a), 1.58 + 0.06 * math.sin(a), 0.118), "z", 0.0135, 0.004, "goma", None, 10)
        disco(pz, (0.02, 1.58, 0.119), "z", 0.028, 0.006, "pintura_crema", None, 16)
        caja(pz, (0.08, 1.75, 0.104), (0.07, 0.022, 0.012), "metal", None, 0.003)
        caja(pz, (-0.1, 1.77, 0.11), (0.03, 0.05, 0.05), "metal", None, 0.006)
        cable = [(-0.1 - 0.02 * math.sin(i * 0.6) - 0.05 * i / 30 + 0.012 * math.cos(i * 2.2), 1.42 - 0.62 * i / 30, 0.1 + 0.012 * math.sin(i * 2.2) + 0.05 * i / 30) for i in range(31)]
        tubo(pz, [(-0.1, 1.5, 0.05)] + cable, 0.006, "metal", None, 6)
        with mover(-0.16, 0.72, 0.15, rz=12, ry=30):
            tubo(pz, curva((0, 0.1, 0.02), (0, 0.08, -0.03), (0, -0.08, -0.03), (0, -0.1, 0.02), 8), 0.017, "plastico", "262624", 10)
            for y in (-0.1, 0.1):
                disco(pz, (0, y, 0.025), "z", 0.031, 0.035, "plastico", "262624", 16)
    T.choque("tel", (0, 1.1, 0), (0.8, 2.2, 0.5))


def ciudadano(pz):
    """El que espera el autobús desde hace cuatro años: esqueleto sentado con gorra, abrigo de cuello rojo y su número.
    Origen en el asiento (sentado mirando a +Z, el suelo a -0,46)."""
    def h(a, b, r=0.016, nudo=1.7):
        tubo(pz, [a, b], [r * 1.15, r * 0.9], "pared", HUESO, 8)
        for q in (a, b):
            bola(pz, q, r * nudo, "pared", HUESO, 10, 6)
    with detalle(0.4):
        for s in (-1, 1):                             # piernas y botas
            h((s * 0.09, 0.06, 0.0), (s * 0.12, 0.07, 0.42), 0.021)
            h((s * 0.12, 0.07, 0.42), (s * 0.12, -0.32, 0.45), 0.018)
            with mover(s * 0.12, -0.46, 0.5, ry=s * 9):
                caja(pz, (0, 0.045, 0.02), (0.1, 0.09, 0.27), "goma", "3a2c22", 0.03, 0.2)
                tubo(pz, [(0, 0.08, -0.06), (0, 0.22, -0.06)], [0.06, 0.065], "goma", "3a2c22", 12)
            with mover(s * 0.11, 0.07, 0.2, ry=s * 4):     # perneras raídas
                tubo(pz, [(0, 0, -0.16), (0, 0.004, 0.02), (0, -0.01, 0.14)], [0.085, 0.07, 0.06], "goma", "4a4a42", 12)
        rev(pz, (0, 0.07, 0), "y", [(0.04, -0.05), (0.13, 0.0), (0.12, 0.06), (0.05, 0.05)], "pared", HUESO, 14)
        col = [(0, 0.08 + i * 0.058, -0.02 - 0.035 * math.sin(i / 8 * 3.1) + (0.012 * max(0, i - 6))) for i in range(10)]
        for q in col:
            bola(pz, q, 0.026, "pared", HUESO, 10, 6, 0.8)
        for i in range(6):                            # costillas
            y, w = 0.3 + i * 0.043, 0.125 - abs(i - 2.5) * 0.012
            for s in (-1, 1):
                tubo(pz, curva((0, y, -0.05), (s * w * 1.5, y + 0.01, -0.06), (s * w * 1.35, y - 0.03, 0.12), (s * 0.02, y - 0.045, 0.1), 8), 0.0085, "pared", HUESO, 6)
        # abrigo abierto: dos delanteros, espalda y mangas
        for s in (-1, 1):
            with mover(s * 0.15, 0.3, 0.02, rz=s * -5, ry=s * 24):
                caja(pz, (0, 0, 0.02), (0.13, 0.52, 0.2), "goma", "5a5c48", 0.05, 0.12)
            tubo(pz, [(s * 0.17, 0.52, -0.02), (s * 0.25, 0.27, 0.05), (s * 0.16, 0.13, 0.24)], [0.065, 0.06, 0.05], "goma", "5a5c48", 12)
            h((s * 0.16, 0.13, 0.24), (s * 0.09, 0.12, 0.36), 0.012)
            for k in range(4):
                tubo(pz, [(s * 0.09 + (k - 1.5) * 0.014, 0.12, 0.36), (s * 0.075 + (k - 1.5) * 0.017, 0.105, 0.42), (s * 0.07 + (k - 1.5) * 0.017, 0.085, 0.445)], 0.0055, "pared", HUESO, 6)
            caja(pz, (s * 0.075, 0.555, 0.03), (0.13, 0.04, 0.09), "pintura_roja", None, 0.015, 0.1)
        caja(pz, (0, 0.3, -0.1), (0.3, 0.54, 0.07), "goma", "5a5c48", 0.03, 0.12)
        with mover(0.0, 0.12, 0.43, rx=-58):           # el papelito con su número
            caja(pz, (0, 0, 0), (0.13, 0.09, 0.003), "pared", "efe6cc", 0.001)
        with mover(0.0, 0.66, 0.0, rx=16, rz=-9):      # cráneo
            bola(pz, (0, 0.09, -0.015), 0.098, "pared", HUESO, 18, 12, 1.0)
            caja(pz, (0, 0.03, 0.055), (0.105, 0.1, 0.07), "pared", HUESO, 0.025, 0.1)
            caja(pz, (0, -0.045, 0.05), (0.09, 0.035, 0.085), "pared", HUESO, 0.014, 0.1)
            for s in (-1, 1):
                bola(pz, (s * 0.036, 0.075, 0.076), 0.026, "goma", "0c0a08", 12, 8)
                tubo(pz, [(s * 0.06, 0.045, 0.07), (s * 0.09, 0.05, 0.0)], 0.011, "pared", HUESO, 6)
            bola(pz, (0, 0.036, 0.092), 0.012, "goma", "0c0a08", 8, 6)
            for k in range(6):
                caja(pz, ((k - 2.5) * 0.0135, -0.012, 0.091), (0.0115, 0.022, 0.008), "pared", "eadfbf", 0.002)
                caja(pz, ((k - 2.5) * 0.0135, -0.031, 0.089), (0.0115, 0.014, 0.008), "pared", "d8c89c", 0.002)
            rev(pz, (0, 0.135, -0.015), "y", [(0.104, -0.012), (0.107, 0.02), (0.15, 0.05), (0.145, 0.07), (0.07, 0.085), (0, 0.088)], "goma", "4a3a2c", 22)
            with mover(0, 0.135, 0.105, rx=16):
                caja(pz, (0, 0, 0.02), (0.17, 0.012, 0.09), "goma", "2e241c", 0.005)
            disco(pz, (0, 0.16, 0.098), "z", 0.02, 0.012, "pintura_roja", None, 14)


def maleta(pz):
    """Maleta de cartón abierta por arriba (la tapa va aparte: bisagra en y = 0,2, z = -0,2). 0,66 x 0,4 m."""
    with detalle(0.45):
        caja(pz, (0, 0.012, 0), (0.66, 0.024, 0.4), "goma", "6a4a2e", 0.006, 0.2)
        for s in (-1, 1):
            caja(pz, (s * 0.322, 0.105, 0), (0.016, 0.2, 0.4), "goma", "6a4a2e", 0.005, 0.2)
            caja(pz, (0, 0.105, s * 0.192), (0.66, 0.2, 0.016), "goma", "6a4a2e", 0.005, 0.2)
            for z in (-1, 1):
                caja(pz, (s * 0.31, 0.04, z * 0.18), (0.06, 0.08, 0.06), "metal", "8a7a5a", 0.012, 0.2)
            caja(pz, (s * 0.2, 0.17, 0.206), (0.05, 0.05, 0.014), "metal", "c9a45a", 0.004)
        tubo(pz, codo([(-0.08, 0.1, 0.2), (-0.08, 0.1, 0.24), (0.08, 0.1, 0.24), (0.08, 0.1, 0.2)], 0.02, 3), 0.011, "goma", "2e241c", 8)
        caja(pz, (0, 0.05, 0), (0.62, 0.05, 0.36), "pared", "9a8f76", 0.02, 0.2)      # ropa doblada
        with mover(0.17, 0.09, 0.03, ry=8):
            caja(pz, (0, 0, 0), (0.22, 0.05, 0.26), "goma", "7a3a34", 0.02, 0.15)


def maleta_tapa(pz):
    with detalle(0.45), mover(0, 0, 0.2):
        caja(pz, (0, 0.032, 0), (0.664, 0.05, 0.404), "goma", "6a4a2e", 0.018, 0.2)
        for s in (-1, 1):
            caja(pz, (s * 0.2, 0.033, 0), (0.04, 0.056, 0.41), "goma", "3a2a1c", 0.006, 0.2)
            for z in (-1, 1):
                caja(pz, (s * 0.31, 0.035, z * 0.18), (0.062, 0.055, 0.062), "metal", "8a7a5a", 0.012, 0.2)
        with mover(-0.02, 0.0585, 0.02, ry=14):
            caja(pz, (0, 0, 0), (0.12, 0.003, 0.08), "pared", "d6c69a", 0.001)


CLAVES = {"refugio": (refugio, 1.2, 0.55), "techo": (techo, 1.0, 0.5), "mastil": (mastil, 0.8, 0.5), "poste": (poste, 0.5, 0.6),
          "flecha": (flecha, 0.3, 0.6), "horario": (horario, 0.35, 0.6), "buzon": (buzon, 0.4, 0.5), "buzon_puerta": (buzon_puerta, 0.1, 0.4), "sobres": (sobres, 0.05, 0.1),
          "telefono": (telefono, 0.4, 0.5), "ciudadano": (ciudadano, 0.12, 0.35), "maleta": (maleta, 0.12, 0.4), "maleta_tapa": (maleta_tapa, 0.1, 0.4)}
APOYADOS = {"refugio", "mastil", "poste", "buzon", "telefono", "maleta", "horario"}


def ruta_texturas(clave):
    """Las texturas viven en assets/energia/texturas: se apunta allí."""
    ruta = os.path.join(T.SALIDA, clave + ".glb")
    d = open(ruta, "rb").read()
    n = struct.unpack("<I", d[12:16])[0]
    j = json.loads(d[20:20 + n])
    for i in j.get("images", []):
        i["uri"] = "../energia/" + i["uri"]
    b = json.dumps(j, separators=(",", ":")).encode()
    b += b" " * (-len(b) % 4)
    resto = d[20 + n:]
    open(ruta, "wb").write(struct.pack("<4sII", b"glTF", 2, 20 + len(b) + len(resto)) + struct.pack("<I4s", len(b), b"JSON") + b + resto)


for clave in sys.argv[sys.argv.index("--") + 2:] or list(CLAVES):
    T.reiniciar(11)
    fn, alc, mug = CLAVES[clave]
    fn(pieza(clave))
    T.armar(clave, alc, mug, suelo=clave in APOYADOS)
    ruta_texturas(clave)
