#!/bin/bash
# Itera la pose del teléfono: rehace el brazo en Blender, lo importa y saca _capturas_manos/telefono.png
cd "$(dirname "$0")/../.."
/Applications/Blender.app/Contents/MacOS/Blender -b --python _referencias/blender/guido_hd/brazos.py -- "$PWD" > /tmp/manos_blender.log 2>&1 || { tail -20 /tmp/manos_blender.log; exit 1; }
godot --headless --path . --import > /dev/null 2>&1
QUIETO_MAX=90 tools/capturas_luz/godot_quieto.sh --path . --resolution 1600x900 -s res://tools/manos/vitrina.gd -- tel 2>&1 | grep -E "HOJA|ERROR"
