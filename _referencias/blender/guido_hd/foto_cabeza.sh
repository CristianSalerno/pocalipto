#!/bin/bash
# Fotos de cerca de la cabeza (frente, 3/4, perfil) junto a la hoja.  foto_cabeza.sh [archivo.blend]
cd "$(dirname "$0")"
B=/Applications/Blender.app/Contents/MacOS/Blender
A=${1:-trabajo/cabeza.blend}
f() { $B -b $A --python trabajo/foto_zona.py -- trabajo/cab_$1.png 0 -0.03 1.61 0.34 $2 0.05 2>&1 | grep Traceback -A6; }
f frente 0; f tres -40; f perfil 90
~/hunyuan3d/.venv/bin/python -c "
from PIL import Image, ImageOps
im=Image.open('trabajo/cab_perfil.png'); ImageOps.mirror(im).save('trabajo/cab_perfil.png')"
~/hunyuan3d/.venv/bin/python ~/.claude/skills/3d-fidelity-loop/scripts/comparar.py trabajo/cmp_cab.png trabajo/zoom_cara.png trabajo/zoom_cara_perfil.png -- trabajo/cab_frente.png trabajo/cab_tres.png trabajo/cab_perfil.png
