# OBJETOS DE LA PROPAGANDA (23/12/2026): valla, columna de afiches, altavoz en poste, tablón, parada, maletín, moneda y bombín.
#   Blender -b --python _referencias/blender/propaganda/objetos.py -- <repo> [clave ...]
# Usa el taller de la energía (mismas texturas compartidas). Los afiches los pega el juego por encima.
import json
import math
import os
import struct
import sys

REPO = sys.argv[sys.argv.index("--") + 1]
sys.path.insert(0, os.path.join(REPO, "_referencias", "blender", "energia"))
import taller_energia as T  # noqa: E402
from taller_energia import caja, detalle, disco, marca, mover, pieza, rev, tornillo, tubo, codo, curva, bola  # noqa: E402

T.SALIDA = os.path.join(REPO, "assets", "propaganda")
ROJO, OXIDO, NEGRO = "a8261c", "7a4426", "2a2928"


def valla(pz):
    """Valla de carretera: panel de 8 x 4 m con el borde de abajo a 2,5 m. El cartel va en z = 0,13."""
    for x in (-2.9, 0.0, 2.9):
        for z in (0.0, -0.16):                      # perfil en H: dos alas y un alma
            caja(pz, (x, 3.3, z - 0.02), (0.2, 6.6, 0.02), "oxido", None, 0.003, 1.2)
        caja(pz, (x, 3.3, -0.1), (0.02, 6.6, 0.15), "oxido", "b0a49a", 0, 1.2)
        caja(pz, (x, 0.12, -0.1), (0.62, 0.3, 0.62), "hormigon", None, 0.03)
        caja(pz, (x, 0.07, -2.05), (0.5, 0.22, 0.5), "hormigon", None, 0.03)
        tubo(pz, [(x, 4.4, -0.18), (x, 0.12, -2.05)], 0.05, "oxido", None, 8)
        tubo(pz, [(x, 2.2, -0.18), (x, 0.9, -1.55)], 0.03, "oxido", None, 6)
    for a, b in ((-2.9, 0.0), (0.0, 2.9)):
        tubo(pz, [(a, 0.9, -0.12), (b, 2.3, -0.12)], 0.022, "oxido", None, 6)
        tubo(pz, [(a, 2.3, -0.12), (b, 0.9, -0.12)], 0.022, "oxido", None, 6)
    for i in range(8):                              # chapas del panel, una algo salida
        with mover(-3.5 + i, 4.5, 0.06 + (0.02 if i == 5 else 0), rz=0.8 if i == 5 else 0):
            caja(pz, (0, 0, 0), (0.99, 4.0, 0.03), "galvanizado", None, 0.004, 1.0)
    for y in (2.9, 4.5, 6.1):
        caja(pz, (0, y, 0.015), (7.9, 0.09, 0.05), "oxido", None, 0.004, 1.3)
    for y in (2.45, 6.55):
        caja(pz, (0, y, 0.1), (8.2, 0.12, 0.12), "pintura_roja", "c8b0a4", 0.012, 1.0)
    for x in (-4.05, 4.05):
        caja(pz, (x, 4.5, 0.1), (0.12, 4.2, 0.12), "pintura_roja", "c8b0a4", 0.012, 1.0)
    for i in range(16):                             # pasarela de tablas con barandilla
        if i in (4, 11):
            continue
        with mover(-3.75 + i * 0.5, 2.18, 0.45, rz=(i * 37 % 5 - 2) * 0.6):
            caja(pz, (0, 0, 0), (0.44, 0.035, 0.6), "madera", None, 0.004, 0.6, "z")
    for x in (-2.9, 0.0, 2.9):
        tubo(pz, [(x, 1.7, 0.0), (x, 2.13, 0.75)], 0.025, "oxido", None, 6)
        caja(pz, (x, 2.14, 0.38), (0.06, 0.05, 0.76), "oxido", None, 0.004)
    for x in (-3.0, -1.0, 1.0, 3.0):                # focos de abajo
        caido = 38 if x == 1.0 else 0
        tubo(pz, codo([(x, 2.2, 0.7), (x, 2.3, 1.25), (x, 2.5, 1.35)], 0.1, 3), 0.018, "oxido", None, 6)
        with mover(x, 2.52, 1.34, rx=-150 + caido):
            rev(pz, (0, 0, 0), "y", [(0.0, 0.1), (0.05, 0.09), (0.06, 0.03), (0.15, -0.1), (0.14, -0.1), (0.05, 0.02)], "metal", "5c5850", 14)
            if not caido:
                disco(pz, (0, -0.06, 0), "y", 0.1, 0.01, "lampara", None, 12)
    caja(pz, (0, 6.95, 0.06), (2.6, 0.5, 0.05), "pintura_roja", None, 0.01)       # copete
    disco(pz, (0, 6.95, 0.09), "z", 0.17, 0.02, "pintura_crema", None, 5)
    T.choque("poste_a", (-2.9, 1.2, -0.1), (0.3, 2.4, 0.3))
    T.choque("poste_b", (0, 1.2, -0.1), (0.3, 2.4, 0.3))
    T.choque("poste_c", (2.9, 1.2, -0.1), (0.3, 2.4, 0.3))


def columna(pz):
    """Columna de afiches: fuste de 1,2 m de ancho, de 0,45 a 2,55 m."""
    rev(pz, (0, 0, 0), "y", [(0.8, 0), (0.8, 0.16), (0.74, 0.2), (0.7, 0.24), (0.7, 0.38), (0.62, 0.44), (0.6, 0.45)], "hormigon", None, 28)
    rev(pz, (0, 0, 0), "y", [(0.6, 0.45), (0.6, 1.5), (0.6, 2.55)], "hormigon", "cfc4ae", 28)
    rev(pz, (0, 0, 0), "y", [(0.6, 2.55), (0.72, 2.58), (0.76, 2.64), (0.76, 2.72), (0.7, 2.76)], "pintura_roja", None, 28)
    rev(pz, (0, 0, 0), "y", [(0.7, 2.76), (0.66, 2.9), (0.4, 3.04), (0.14, 3.12), (0.08, 3.24), (0, 3.26)], "metal", "6f7a6c", 28)
    for k in range(14):
        a = 2 * math.pi * k / 14
        with mover(0.745 * math.cos(a), 2.68, 0.745 * math.sin(a), ry=-math.degrees(a)):
            caja(pz, (0.018, 0, 0), (0.02, 0.05, 0.1), "pintura_crema", None, 0.004)
    tubo(pz, [(0, 3.2, 0), (0, 3.5, 0)], 0.014, "oxido", None, 6)
    with mover(0, 3.6, 0, ry=20, rz=9):
        for z, m in ((0.012, "pintura_roja"),):
            pts = []
            for i in range(10):
                q, a = (0.17 if i % 2 == 0 else 0.07), math.radians(90 + i * 36)
                pts.append((math.cos(a) * q, math.sin(a) * q))
            T.extruir(pz, pts, -z, z, m, None, 0.003)
    T.choque("fuste", (0, 1.5, 0), (1.2, 3.0, 1.2))


def _bocina(pz):
    """Bocina de megafonía que apunta a +Z. Origen en la rótula."""
    tubo(pz, codo([(0, 0, 0), (0, 0.1, 0), (0, 0.1, 0.08)], 0.04, 3), 0.014, "oxido", None, 6)
    rev(pz, (0, 0.13, 0), "z", [(0, -0.2), (0.075, -0.19), (0.09, -0.15), (0.09, -0.02), (0.06, 0.0), (0.055, 0.06),
                                (0.075, 0.18), (0.12, 0.3), (0.2, 0.4), (0.29, 0.455), (0.3, 0.47), (0.285, 0.47),
                                (0.19, 0.405), (0.11, 0.3), (0.06, 0.16)], "pintura_crema", "b9bfae", 24)
    rev(pz, (0, 0.13, 0), "z", [(0.0, 0.42), (0.05, 0.4), (0.085, 0.3), (0.08, 0.18), (0.0, 0.14)], "metal", "57534b", 14)
    rev(pz, (0, 0.13, 0), "z", [(0.302, 0.452), (0.31, 0.462), (0.302, 0.476)], "oxido", None, 24)


def altavoz(pz):
    """Poste de madera de 5,6 m con dos bocinas y caja de mando a 1,3 m (cara +Z)."""
    tubo(pz, [(0, 0, 0), (0.01, 1.9, 0), (0.035, 3.8, 0.01), (0.07, 5.6, 0.02)], [0.115, 0.105, 0.095, 0.082], "madera", "a89c8e", 14)
    rev(pz, (0, 0, 0), "y", [(0.24, 0), (0.22, 0.1), (0.13, 0.17)], "hormigon", None, 14)
    for y in (0.6, 2.4, 4.9):
        rev(pz, (0.04 * y / 5.6, y, 0), "y", [(0.112, -0.03), (0.115, -0.03), (0.115, 0.03), (0.112, 0.03)], "oxido", None, 14)
    caja(pz, (0.06, 4.95, 0.02), (1.0, 0.09, 0.09), "madera", "a89c8e", 0.006)
    for s in (-1, 1):
        tubo(pz, [(0.06 + s * 0.4, 4.92, 0.05), (0.06, 4.55, 0.09)], 0.014, "oxido", None, 6)
    for i in range(3):                              # aisladores
        rev(pz, (0.06, 5.2 + i * 0.12, 0.1), "y", [(0.018, 0), (0.03, 0.02), (0.03, 0.04), (0.015, 0.06)], "pintura_blanca", None, 8)
    tubo(pz, curva((0.06, 5.0, 0.1), (0.12, 4.2, 0.13), (0.09, 2.6, 0.16), (0.02, 1.62, 0.15), 12), 0.009, "goma", None, 6)
    caja(pz, (0.01, 1.4, 0.16), (0.3, 0.44, 0.13), "pintura_roja", None, 0.012, 0.3)
    caja(pz, (0.01, 1.63, 0.17), (0.34, 0.02, 0.18), "metal", "6f6a60", 0.004)
    with detalle(0.3):
        disco(pz, (-0.06, 1.52, 0.232), "z", 0.04, 0.012, "pintura_crema", None, 14)
        for i in range(5):
            caja(pz, (0.01, 1.25 + i * 0.02, 0.228), (0.18, 0.007, 0.008), "metal", "3a3834", 0)
    p = pieza("palanca", (0.17, 1.42, 0.16))
    with mover(0.17, 1.42, 0.16):
        disco(p, (0.01, 0, 0), "x", 0.035, 0.03, "metal", None, 12)
        tubo(p, [(0.035, 0, 0), (0.05, 0.15, 0)], 0.009, "metal", None, 8)
        bola(p, (0.052, 0.17, 0), 0.024, "pintura_roja", None, 10, 6)
    for nom, x, giro in (("bocina_a", -0.36, -28), ("bocina_b", 0.48, 34)):
        b = pieza(nom, (x, 5.0, 0.02))
        with mover(x, 5.0, 0.02, ry=giro, rx=12):
            _bocina(b)
    T.choque("poste", (0, 1.4, 0), (0.24, 2.8, 0.24))


def tablon(pz):
    """Tablón de avisos con tejadillo: tabla de 1,9 x 1,1 m con centro a 1,5 m; papeles en z = 0,045."""
    for x in (-1.05, 1.05):
        with mover(x, 0, 0, rz=1.2 if x > 0 else -0.6):
            caja(pz, (0, 1.12, 0), (0.1, 2.24, 0.1), "madera", "b4a592", 0.008)
    for i in range(5):
        with mover(0, 1.06 + i * 0.22, 0, rz=(i % 3 - 1) * 0.3):
            caja(pz, (0, 0, 0.015), (1.98, 0.212, 0.03), "madera", ("d8c8b0", "c4b49c", "cdbda6")[i % 3], 0.004)
    for y in (0.92, 2.08):
        caja(pz, (0, y, 0.03), (2.12, 0.07, 0.07), "pintura_roja", None, 0.008)
    for s in (-1, 1):
        with mover(0, 2.36, s * 0.17, rx=s * 30):
            for i in range(6):
                caja(pz, (-1.05 + i * 0.42, 0, 0), (0.41, 0.025, 0.42), "madera", "8a6a58", 0.004, 1, "z")
    caja(pz, (0, 2.47, 0), (2.5, 0.05, 0.07), "oxido", None, 0.006)
    T.choque("tabla", (0, 1.2, 0), (2.2, 2.4, 0.16))


def parada(pz):
    """Parada de autobús de hormigón: 3,2 x 1,5 m, abierta por +Z. Afiches en la pared de atrás (z = -0,57) y el costado."""
    caja(pz, (0, 0.06, 0.05), (3.6, 0.12, 1.9), "hormigon", "cfcac0", 0.02)
    caja(pz, (0, 1.32, -0.65), (3.2, 2.4, 0.14), "pared", "d8cdb4", 0.012, 0.8)
    for x in (-1.6, 1.6):
        caja(pz, (x, 1.32, -0.1), (0.14, 2.4, 1.1), "pared", "d8cdb4", 0.012, 0.8)
    caja(pz, (0, 0.42, -0.572), (3.05, 0.6, 0.02), "pintura_roja", None, 0.004, 0.8)
    with mover(0, 2.6, 0.1, rx=4):
        caja(pz, (0, 0, 0), (3.9, 0.16, 2.0), "hormigon", None, 0.03, 0.8)
        caja(pz, (0, 0.0, 1.01), (3.9, 0.18, 0.04), "pintura_roja", None, 0.006)
    for i in range(4):
        if i == 2:
            continue
        caja(pz, (0, 0.56, -0.5 + i * 0.12), (2.7, 0.035, 0.1), "madera", "c0b098", 0.005)
    for x in (-1.1, 0, 1.1):
        caja(pz, (x, 0.33, -0.33), (0.1, 0.42, 0.42), "hormigon", None, 0.015)
    tubo(pz, [(2.15, 0, 0.7), (2.15, 2.9, 0.7)], 0.035, "oxido", None, 10)
    disco(pz, (2.15, 2.72, 0.74), "z", 0.3, 0.03, "pintura_crema", None, 24)
    disco(pz, (2.15, 2.72, 0.762), "z", 0.22, 0.02, "pintura_roja", None, 24)
    T.choque("fondo", (0, 1.3, -0.65), (3.2, 2.6, 0.16))
    T.choque("lado_a", (-1.6, 1.3, -0.1), (0.16, 2.6, 1.1))
    T.choque("lado_b", (1.6, 1.3, -0.1), (0.16, 2.6, 1.1))
    T.choque("banco", (0, 0.3, -0.35), (2.7, 0.6, 0.45))


def maletin(pz):
    """Maletín del recaudador. Origen en el asa."""
    with detalle(0.3), mover(0, -0.24, 0):
        caja(pz, (0, 0, 0), (0.46, 0.32, 0.12), "goma", None, 0.02, 0.2)
        caja(pz, (0, 0, 0), (0.468, 0.326, 0.1), "plastico", "6a3a22", 0.018, 0.2)
        caja(pz, (0, 0.03, 0), (0.472, 0.008, 0.124), "metal", "8a7a5a", 0.002)
        for x in (-0.14, 0.14):
            caja(pz, (x, 0.045, 0.063), (0.05, 0.05, 0.01), "metal", "c9a45a", 0.003)
        for x in (-0.2, 0.2):
            for y in (-0.13, 0.13):
                bola(pz, (x, y, 0.052), 0.022, "metal", "c9a45a", 8, 5)
        tubo(pz, codo([(-0.08, 0.16, 0), (-0.075, 0.225, 0), (0.075, 0.225, 0), (0.08, 0.16, 0)], 0.03, 3), 0.012, "goma", None, 8)
        disco(pz, (0, -0.06, 0.062), "z", 0.05, 0.004, "pintura_roja", None, 20)


def moneda(pz):
    """Kopeck: 7 cm (exagerado, para que se vea). Acostada, cara a +Y."""
    with detalle(0.2):
        rev(pz, (0, 0, 0), "y", [(0, -0.003), (0.03, -0.003), (0.031, -0.005), (0.034, -0.005), (0.035, -0.003), (0.035, 0.003),
                                 (0.034, 0.005), (0.031, 0.005), (0.03, 0.003), (0, 0.003)], "metal", "ffc24a", 28)
        for s in (0, 180):
            with mover(rx=-90 + s):
                pts = []
                for i in range(10):
                    q, a = (0.022 if i % 2 == 0 else 0.009), math.radians(90 + i * 36)
                    pts.append((math.cos(a) * q, math.sin(a) * q))
                T.extruir(pz, pts, 0.002, 0.0052, "metal", "ffd27a", 0.0008)


def bombin(pz):
    """Bombín y gafas del recaudador. Origen en la coronilla de una cabeza de 1 de ancho (el juego lo escala)."""
    with detalle(0.4):
        rev(pz, (0, 0, 0), "y", [(0.5, 0.02), (0.74, 0.05), (0.8, 0.1), (0.79, 0.115), (0.72, 0.075), (0.545, 0.05), (0.54, 0.2),
                                 (0.52, 0.38), (0.42, 0.52), (0.24, 0.6), (0, 0.62)], "goma", None, 28)
        rev(pz, (0, 0, 0), "y", [(0.548, 0.055), (0.556, 0.06), (0.553, 0.17), (0.545, 0.175)], "pintura_roja", None, 28)


CLAVES = {"valla": (valla, 1.0, 0.5), "columna": (columna, 0.7, 0.6), "altavoz": (altavoz, 0.4, 0.5), "tablon": (tablon, 0.4, 0.5),
          "parada": (parada, 1.0, 0.6), "maletin": (maletin, 0.08, 0.2), "moneda": (moneda, 0.01, 0), "bombin": (bombin, 0.2, 0)}
SUELTOS = {"maletin", "moneda", "bombin"}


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
    T.armar(clave, alc, mug, suelo=clave not in SUELTOS)
    ruta_texturas(clave)
