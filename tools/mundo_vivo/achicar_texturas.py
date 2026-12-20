"""Achica las texturas de los modelos del mundo vivo (ronda final de optimización de MUNDO_VIVO.md).

- Dentro de cada .glb de assets/mundo/modelos, las imágenes de más de MAXIMO píxeles se achican a MAXIMO.
- Las texturas que Godot ya sacó de los .glb (los .png de la misma carpeta) se achican igual, y en su
  .import se pide compresión de tarjeta de video (VRAM): ocupan mucha menos memoria y se dibujan más rápido.
Después hay que reimportar: Godot --headless --import --path .

uso: python3 tools/mundo_vivo/achicar_texturas.py [MAXIMO]   (512 de fábrica)
"""
import glob
import io
import json
import re
import struct
import sys

from PIL import Image

MAXIMO = int(sys.argv[1]) if len(sys.argv) > 1 else 512
CARPETA = "assets/mundo/modelos"


def achicar(datos: bytes, tipo: str) -> bytes:
    img = Image.open(io.BytesIO(datos))
    if max(img.size) <= MAXIMO:
        return datos
    escala = MAXIMO / max(img.size)
    img = img.resize((max(1, round(img.size[0] * escala)), max(1, round(img.size[1] * escala))), Image.LANCZOS)
    salida = io.BytesIO()
    if "jpeg" in tipo:
        img.convert("RGB").save(salida, "JPEG", quality=90)
    else:
        img.save(salida, "PNG", optimize=True)
    return salida.getvalue()


def glb(ruta: str) -> int:
    b = open(ruta, "rb").read()
    largo_json = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + largo_json])
    binario = b[20 + largo_json + 8:]
    vistas = j.get("bufferViews", [])
    de_imagen = {im["bufferView"]: im.get("mimeType", "image/png") for im in j.get("images", []) if "bufferView" in im}
    if not de_imagen:
        return 0
    nuevo = bytearray()
    for i, v in enumerate(vistas):
        ini = v.get("byteOffset", 0)
        trozo = binario[ini:ini + v["byteLength"]]
        if i in de_imagen:
            trozo = achicar(trozo, de_imagen[i])
        while len(nuevo) % 4:
            nuevo.append(0)
        v["byteOffset"] = len(nuevo)
        v["byteLength"] = len(trozo)
        nuevo += trozo
    while len(nuevo) % 4:
        nuevo.append(0)
    j["buffers"][0]["byteLength"] = len(nuevo)
    texto = json.dumps(j, separators=(",", ":")).encode()
    texto += b" " * ((4 - len(texto) % 4) % 4)
    total = 12 + 8 + len(texto) + 8 + len(nuevo)
    salida = struct.pack("<III", 0x46546C67, 2, total) + struct.pack("<II", len(texto), 0x4E4F534A) + texto
    salida += struct.pack("<II", len(nuevo), 0x004E4942) + bytes(nuevo)
    antes = len(b)
    if len(salida) < antes:
        open(ruta, "wb").write(salida)
        return antes - len(salida)
    return 0


def png(ruta: str) -> int:
    antes = open(ruta, "rb").read()
    despues = achicar(antes, "image/png")
    imp = ruta + ".import"
    try:
        t = open(imp).read()
        t2 = re.sub(r"compress/mode=\d", "compress/mode=2", t)
        if t2 != t:
            open(imp, "w").write(t2)
    except FileNotFoundError:
        pass
    if len(despues) < len(antes):
        open(ruta, "wb").write(despues)
        return len(antes) - len(despues)
    return 0


ahorro = sum(glb(r) for r in sorted(glob.glob(CARPETA + "/*.glb")))
ahorro += sum(png(r) for r in sorted(glob.glob(CARPETA + "/*.png")))
print("ahorrado: %.1f MB" % (ahorro / 1e6))
