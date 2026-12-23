# OBJETOS DE LOS VICIOS (23/12/2026): botella de Vodka Pueblo, cigarrillo, cajetilla, encendedor y vidrios rotos.
#   python3 _referencias/blender/vicios/impresos.py <repo>
#   Blender -b --python _referencias/blender/vicios/objetos.py -- <repo> [clave ...]
# Usa el taller de la energía. Medidas reales; el juego los agranda un poco en el suelo para que se vean.
import json
import math
import os
import random
import struct
import sys

REPO = sys.argv[sys.argv.index("--") + 1]
sys.path.insert(0, os.path.join(REPO, "_referencias", "blender", "energia"))
import taller_energia as T  # noqa: E402
from taller_energia import caja, cartel, cartel_curvo, detalle, disco, marca, mover, pieza, rev  # noqa: E402

T.SALIDA = os.path.join(REPO, "assets", "vicios")
T.MAT["impresos"] = (1.0, "impresos.jpg", None, None)
T.MAT["cristal"] = (1.0, None, None, None)
T.MAT["licor"] = (1.0, None, None, None)
T.MAT["brasa"] = (1.0, None, None, None)
T.PLANOS["cristal"] = ((0.62, 0.78, 0.72), 0.06)
T.PLANOS["licor"] = ((0.80, 0.88, 0.88), 0.04)
T.PLANOS["brasa"] = ((0.30, 0.29, 0.28), 0.95)


def reg(clave, x0, y0, x1, y1):
    T.REG[clave] = ("impresos", x0 / 1024, y0 / 1024, x1 / 1024, y1 / 1024, 1)


reg("vodka", 0, 0, 640, 560)
reg("faja", 0, 576, 640, 640)
reg("contra", 656, 0, 1016, 300)
reg("frente", 0, 656, 352, 1016)
reg("dorso", 368, 656, 720, 1016)
reg("canto", 736, 656, 860, 1016)
reg("papel", 744, 328, 852, 432)
reg("carton", 888, 328, 1002, 432)
reg("tabaco", 744, 464, 852, 552)
reg("plata", 888, 464, 1002, 552)

PERFIL = [(0.0, 0.006), (0.022, 0.003), (0.032, 0.0), (0.0365, 0.004), (0.037, 0.012), (0.037, 0.165), (0.0355, 0.178),
          (0.029, 0.192), (0.019, 0.204), (0.0148, 0.216), (0.0140, 0.262), (0.0165, 0.264), (0.0168, 0.274), (0.0145, 0.277)]


def liso(pz, perfil, mat, seg=24):
    rev(pz, (0, 0, 0), "y", perfil, mat, None, seg)


def botella(pz):
    """Botella de medio litro. Origen en el centro de la base; de pie en +Y; la etiqueta mira a +Z."""
    liso(pz, PERFIL + [(0.0105, 0.277), (0.0105, 0.214), (0.0155, 0.202)], "cristal", 28)
    cartel_curvo(pz, (0, 0.092, 0), 0.0375, 0.106, "vodka", -96, 96, 16)
    cartel_curvo(pz, (0, 0.092, 0), 0.0375, 0.070, "contra", 122, 238, 10)
    cartel_curvo(pz, (0, 0.236, 0), 0.0150, 0.022, "faja", -180, 180, 16)
    pt = pieza("Tapon")
    rev(pt, (0, 0, 0), "y", [(0.0, 0.2905), (0.0135, 0.2905), (0.0165, 0.2885), (0.0172, 0.272), (0.0168, 0.2625), (0.0148, 0.2620)], "metal", "c9a24a", 20)
    for k in range(20):
        a = 2 * math.pi * k / 20
        with mover(0.0171 * math.cos(a), 0.276, 0.0171 * math.sin(a), ry=-math.degrees(a)):
            caja(pt, (0, 0, 0), (0.0014, 0.018, 0.0022), "metal", "b08c3c", 0)
    pl = pieza("Licor")
    rev(pl, (0, 0, 0), "y", [(0.0, 0.0085), (0.0315, 0.0085), (0.0345, 0.014), (0.0345, 0.158), (0.0, 0.158)], "licor", None, 20)


def tubito(pz, clave, r, z0, z1, seg=12):
    """Cilindro a lo largo de -Z con un impreso."""
    from mathutils import Vector
    lam, u0, v0, u1, v1, _ = T.REG[clave]
    for k in range(seg):
        a, b = 2 * math.pi * k / seg, 2 * math.pi * (k + 1) / seg
        ps = [pz.vert(Vector((r * math.cos(q), r * math.sin(q), z))) for q, z in ((a, z0), (b, z0), (b, z1), (a, z1))]
        s0, s1 = u0 + (u1 - u0) * k / seg, u0 + (u1 - u0) * (k + 1) / seg
        pz.cara(ps, lam, [(s0, 1 - v0), (s1, 1 - v0), (s1, 1 - v1), (s0, 1 - v1)], T._t(None))


def tapa(pz, clave, r, z, sentido, seg=12):
    from mathutils import Vector
    lam, u0, v0, u1, v1, _ = T.REG[clave]
    q = [2 * math.pi * k / seg * sentido for k in range(seg)]
    pz.cara([pz.vert(Vector((r * math.cos(a), r * math.sin(a), z))) for a in q], lam,
            [((u0 + u1) / 2 + (u1 - u0) * 0.45 * math.cos(a), 1 - ((v0 + v1) / 2 + (v1 - v0) * 0.45 * math.sin(a))) for a in q], T._t(None))


def cigarrillo(pz):
    """Papirosa: boquilla de cartón y papel. Origen en la punta de la boca; el fuego hacia -Z."""
    tubito(pz, "carton", 0.0043, 0.0, -0.036)
    tapa(pz, "carton", 0.0043, 0.0, 1)
    tapa(pz, "carton", 0.0043, -0.036, -1)
    pp = pieza("Papel", (0, 0, -0.034))
    tubito(pp, "papel", 0.0046, -0.034, -0.088)
    tapa(pp, "tabaco", 0.0046, -0.088, -1)
    pb = pieza("Brasa", (0, 0, -0.088))
    rev(pb, (0, 0, -0.088), "z", [(0.0, -0.010), (0.0030, -0.009), (0.0043, -0.005), (0.0049, 0.0), (0.0046, 0.002)], "brasa", None, 10)


def cajetilla(pz):
    """Cajetilla blanda abierta, con cuatro cigarrillos asomando. De pie, el frente mira a +Z."""
    a, h, f = 0.054, 0.076, 0.022
    caja(pz, (0, h / 2, 0), (a - 0.001, h, f - 0.001), "plastico", "8a9a9c", 0.0015)
    cartel(pz, (0, h / 2, f / 2 + 0.0002), a - 0.002, h - 0.002, "frente")
    with mover(ry=180):
        cartel(pz, (0, h / 2, f / 2 + 0.0002), a - 0.002, h - 0.002, "dorso")
    for s in (90, -90):
        with mover(ry=s):
            cartel(pz, (0, h / 2, a / 2 + 0.0002), f - 0.002, h - 0.002, "canto")
    with mover(-0.012, h + 0.0045, 0, rz=4):                     # papel de plata roto
        caja(pz, (0, 0, 0), (0.026, 0.012, f - 0.004), "galvanizado", None, 0.002)
    for i, (x, y, g) in enumerate(((0.005, 0.017, -3), (0.0125, 0.005, 5), (0.020, 0.010, 9), (0.012, 0.002, 0))):
        with mover(x, h + y, -0.004 if i == 3 else 0.003, rx=-90, ry=0, rz=g):
            tubito(pz, "carton", 0.0042, 0.0, 0.05)
            tapa(pz, "carton", 0.0042, 0.0, -1)
            tapa(pz, "carton", 0.0042, 0.0, 1)


def encendedor(pz):
    """Encendedor de bencina de latón, con la tapa abierta. Origen en la base; la mecha arriba."""
    caja(pz, (0, 0.019, 0), (0.036, 0.038, 0.013), "metal", "c39a4c", 0.002)
    caja(pz, (0, 0.043, 0), (0.026, 0.012, 0.010), "metal", "8c8a84", 0.001)
    for x in (-0.009, -0.003, 0.003):                            # agujeros del cortavientos
        disco(pz, (x, 0.043, 0.0052), "z", 0.0018, 0.0006, "goma", None, 8)
    disco(pz, (0.0095, 0.0500, 0), "z", 0.0055, 0.006, "metal", "5a5650", 12)
    rev(pz, (-0.002, 0, 0), "y", [(0.0018, 0.046), (0.0018, 0.053), (0.0, 0.0545)], "goma", None, 8)
    with mover(-0.0185, 0.038, 0, rz=118):                       # tapa colgando de la bisagra
        caja(pz, (0.018, 0.0085, 0), (0.036, 0.017, 0.013), "metal", "c39a4c", 0.002)
    with mover(0, 0.018, 0.0066):
        pts = []
        for i in range(10):
            q, a = (0.009 if i % 2 == 0 else 0.0036), math.radians(90 + i * 36)
            pts.append((math.cos(a) * q, math.sin(a) * q))
        T.extruir(pz, pts, -0.0004, 0.0007, "pintura_roja", None, 0.0002)
    marca("Mecha", (-0.002, 0.055, 0))


def trozos(pz):
    """Vidrios de la botella rota, desparramados, con el culo y la etiqueta. Suelo en y = 0."""
    rng = random.Random(8)
    liso(pz, [(0.0, 0.006), (0.022, 0.003), (0.032, 0.0), (0.0365, 0.004), (0.037, 0.018), (0.0355, 0.016), (0.034, 0.008), (0.0, 0.009)], "cristal", 16)
    with mover(0.13, 0.016, 0.05, rz=90, ry=35):
        liso(pz, [(0.021, -0.012), (0.0148, 0.0), (0.0140, 0.05), (0.0168, 0.053), (0.0145, 0.066), (0.0105, 0.066), (0.0105, 0.0), (0.017, -0.010)], "cristal", 14)
    with mover(-0.09, 0.006, 0.06, rx=-86, ry=20):
        cartel(pz, (0, 0, 0), 0.075, 0.062, "vodka", curva=0.012)
        with mover(ry=180):
            cartel(pz, (0, 0, 0.0004), 0.075, 0.062, "papel", curva=-0.012)
    for i in range(26):
        a, q = rng.uniform(0, 6.28), 0.05 + 0.17 * rng.random() ** 0.8
        m = rng.uniform(0.008, 0.026)
        with mover(math.cos(a) * q, 0.003 + rng.random() * 0.003, math.sin(a) * q, ry=rng.uniform(0, 360), rx=90 + rng.uniform(-22, 22), rz=rng.uniform(-20, 20)):
            pts = [(-m * 0.6, -m * 0.4), (m * rng.uniform(0.3, 0.8), -m * 0.5), (m * rng.uniform(-0.2, 0.5), m * rng.uniform(0.5, 1.1))]
            T.extruir(pz, pts, -0.0012, 0.0012, "cristal", None, 0)


CLAVES = {"botella": botella, "cigarrillo": cigarrillo, "cajetilla": cajetilla, "encendedor": encendedor, "trozos": trozos}


def arreglar(clave):
    """Texturas compartidas en assets/energia; las propias aquí. El vidrio y el licor, transparentes."""
    ruta = os.path.join(T.SALIDA, clave + ".glb")
    d = open(ruta, "rb").read()
    n = struct.unpack("<I", d[12:16])[0]
    j = json.loads(d[20:20 + n])
    for i in j.get("images", []):
        i["uri"] = "impresos.jpg" if "impresos" in i["uri"] else "../energia/" + i["uri"]
    for m in j.get("materials", []):
        if m["name"] == "cristal":
            m["alphaMode"] = "BLEND"
            m["doubleSided"] = True
            m["pbrMetallicRoughness"]["baseColorFactor"][3] = 0.34
        if m["name"] == "licor":
            m["alphaMode"] = "BLEND"
            m["pbrMetallicRoughness"]["baseColorFactor"][3] = 0.22
        if m["name"] == "impresos":
            m["pbrMetallicRoughness"]["roughnessFactor"] = 0.8
    b = json.dumps(j, separators=(",", ":")).encode()
    b += b" " * (-len(b) % 4)
    resto = d[20 + n:]
    open(ruta, "wb").write(struct.pack("<4sII", b"glTF", 2, 20 + len(b) + len(resto)) + struct.pack("<I4s", len(b), b"JSON") + b + resto)


for clave in sys.argv[sys.argv.index("--") + 2:] or list(CLAVES):
    T.reiniciar(11)
    CLAVES[clave](pieza(clave.capitalize()))
    T.armar(clave, 0.03, 0.0, suelo=False)
    arreglar(clave)
