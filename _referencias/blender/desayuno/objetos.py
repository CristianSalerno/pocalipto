# EL DESAYUNO DEL PUEBLO (27/12/2026): vaso facetado de café en su portavasos de metal (podstakannik).
#   Blender -b --python _referencias/blender/desayuno/objetos.py -- <repo> [clave ...]
# Usa el taller de la energía. Medidas reales; el juego lo agranda un poco en el suelo para que se vea.
import json
import math
import os
import struct
import sys

REPO = sys.argv[sys.argv.index("--") + 1]
sys.path.insert(0, os.path.join(REPO, "_referencias", "blender", "energia"))
import taller_energia as T  # noqa: E402
from taller_energia import caja, curva, mover, pieza, rev, tubo  # noqa: E402

T.SALIDA = os.path.join(REPO, "assets", "vicios")
for nombre in ("cristal", "borde", "cafe", "espuma"):
    T.MAT[nombre] = (1.0, None, None, None)
T.PLANOS["cristal"] = ((0.20, 0.22, 0.21), 0.08)
T.PLANOS["borde"] = ((0.72, 0.80, 0.78), 0.05)
T.PLANOS["cafe"] = ((0.050, 0.019, 0.007), 0.55)
T.PLANOS["espuma"] = ((0.23, 0.105, 0.035), 0.45)

CARAS = 12
NIQUEL, SOMBRA, LATON = "d2cab8", "6e675c", "c9a050"


def vaso_cafe(pz):
    """Vaso de té/café. Origen en el centro de la base; de pie en +Y; la estrella mira a +Z y el asa a +X."""
    # portavasos: pie, cuerpo apenas panzón y dos cordones
    rev(pz, (0, 0, 0), "y", [(0.0, 0.003), (0.026, 0.0025), (0.0325, 0.0), (0.0350, 0.0015), (0.0345, 0.005), (0.0310, 0.009), (0.0345, 0.014),
        (0.0368, 0.027), (0.0372, 0.042), (0.0368, 0.054), (0.0392, 0.0565), (0.0392, 0.0600), (0.0365, 0.0615), (0.0345, 0.0600), (0.0345, 0.0520)], "metal", NIQUEL, 24)
    for y, r in ((0.0165, 0.0360), (0.0500, 0.0376)):            # cordón de bolitas (rombos)
        for k in range(24):
            a = 2 * math.pi * (k + 0.5) / 24
            with mover(r * math.sin(a), y, r * math.cos(a), ry=math.degrees(a), rz=45):
                caja(pz, (0, 0, 0), (0.0030, 0.0030, 0.0022), "metal", SOMBRA, 0)
    for k in range(12):                                          # gajos repujados, menos donde van la estrella y el asa
        g = 30 * k
        if g in (0, 90):
            continue
        with mover(ry=g):
            T.extruir(pz, [(-0.0055, 0.021), (0.0055, 0.021), (0.0068, 0.034), (0.0, 0.046), (-0.0068, 0.034)], 0.0355, 0.0384, "metal", NIQUEL, 0.0008)
    T.extruir(pz, [(0.0112 * math.cos(2 * math.pi * k / 16), 0.0335 + 0.0112 * math.sin(2 * math.pi * k / 16)) for k in range(16)], 0.0340, 0.0385, "metal", SOMBRA, 0.0006)
    pts = []
    for i in range(10):
        q, a = (0.0098 if i % 2 == 0 else 0.0040), math.radians(90 + i * 36)
        pts.append((math.cos(a) * q, 0.0335 + math.sin(a) * q))
    T.extruir(pz, pts, 0.0380, 0.0398, "pintura_roja", None, 0.0004)
    # asa: una oreja con apoyo para el pulgar
    asa = curva((0.0375, 0.0545, 0), (0.066, 0.066, 0), (0.074, 0.018, 0), (0.0355, 0.0150, 0), 11)
    tubo(pz, asa, [0.0030 + 0.0006 * math.sin(math.pi * i / 11) for i in range(12)], "metal", NIQUEL, 7, ovalo=(1, 1.5))
    with mover(0.0515, 0.0620, 0, rz=-6):
        caja(pz, (0, 0, 0), (0.017, 0.0026, 0.0105), "metal", LATON, 0.001)
    # vidrio: doce caras planas (cada una con sus vértices, así se marca la arista) y el borde redondo
    for k in range(CARAS):
        rev(pz, (0, 0, 0), "y", [(0.0332, 0.0560), (0.0345, 0.0850), (0.0338, 0.0875)], "cristal", None, 1, desde=k * 30, hasta=k * 30 + 30)
    rev(pz, (0, 0, 0), "y", [(0.0330, 0.0868), (0.0345, 0.0885), (0.0349, 0.1015), (0.0341, 0.1030), (0.0330, 0.1015), (0.0326, 0.0870)], "borde", None, 24)
    # café: se achica en vertical al beber y se ladea para quedar a nivel
    pc = pieza("Cafe", (0, 0.012, 0))
    rev(pc, (0, 0, 0), "y", [(0.0, 0.013), (0.0290, 0.013), (0.0318, 0.0900), (0.0296, 0.0902)], "cafe", None, 20)
    rev(pc, (0, 0, 0), "y", [(0.0300, 0.0902), (0.0262, 0.0904)], "espuma", None, 20)
    rev(pc, (0, 0, 0), "y", [(0.0264, 0.0901), (0.0, 0.0904)], "cafe", None, 20)
    for x, z, r in ((0.012, 0.010, 0.0022), (0.015, 0.006, 0.0014), (-0.009, -0.014, 0.0018)):
        rev(pc, (x, 0, z), "y", [(r, 0.0903), (r * 0.6, 0.0909), (0.0, 0.0911)], "espuma", None, 7)


CLAVES = {"vaso_cafe": vaso_cafe}


def arreglar(clave):
    """Texturas compartidas en assets/energia. El vidrio, transparente."""
    ruta = os.path.join(T.SALIDA, clave + ".glb")
    d = open(ruta, "rb").read()
    n = struct.unpack("<I", d[12:16])[0]
    j = json.loads(d[20:20 + n])
    for i in j.get("images", []):
        i["uri"] = "../energia/" + i["uri"]
    for m in j.get("materials", []):
        if m["name"] in ("cristal", "borde"):
            m["alphaMode"] = "BLEND"
            m["doubleSided"] = True
            m["pbrMetallicRoughness"]["baseColorFactor"][3] = 0.10 if m["name"] == "cristal" else 0.36
    b = json.dumps(j, separators=(",", ":")).encode()
    b += b" " * (-len(b) % 4)
    resto = d[20 + n:]
    open(ruta, "wb").write(struct.pack("<4sII", b"glTF", 2, 20 + len(b) + len(resto)) + struct.pack("<I4s", len(b), b"JSON") + b + resto)


for clave in sys.argv[sys.argv.index("--") + 2:] or list(CLAVES):
    T.reiniciar(11)
    CLAVES[clave](pieza("Vaso"))
    T.armar(clave, 0.03, 0.0, suelo=False)
    arreglar(clave)
