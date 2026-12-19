#!/bin/bash
# Fotos medianas (torso+mochila de atrás, costado y 3/4; piernas) junto a recortes de la hoja.
cd "$(dirname "$0")"
B=/Applications/Blender.app/Contents/MacOS/Blender
A=${1:-trabajo/guido.blend}
f() { $B -b $A --python trabajo/foto_zona.py -- trabajo/cu_$1.png $2 $3 $4 $5 $6 0.05 2>&1 | grep Traceback -A6; }
f espalda 0 0.1 1.2 0.85 180
f costado 0 0.08 1.2 0.85 90
f tres 0 0.05 1.2 0.85 -40
f piernas 0 0 0.45 0.9 0
f piernas_c 0 0 0.45 0.9 90
~/hunyuan3d/.venv/bin/python - <<'P'
from PIL import Image, ImageOps
for n in ("costado","piernas_c"):
    im=Image.open(f"trabajo/cu_{n}.png"); ImageOps.mirror(im).save(f"trabajo/cu_{n}.png")
P
