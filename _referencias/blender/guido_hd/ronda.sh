#!/bin/bash
# Arma a Guido, renderiza las 4 vistas como la hoja y arma la comparación.  ronda.sh <n> [muestras]
set -e
cd "$(dirname "$0")"
N=${1:-1}; M=${2:-32}
B=/Applications/Blender.app/Contents/MacOS/Blender
PY=~/hunyuan3d/.venv/bin/python
S=~/.claude/skills/3d-fidelity-loop/scripts
mkdir -p rondas/$N
$B -b --python armar.py 2>&1 | grep -E "Traceback|Error" -A8 || true
$B -b trabajo/guido.blend --python $S/render_vistas.py -- rondas/$N/r frente,tres_cuartos,costado,espalda $M 2>&1 | grep -E "Traceback" -A5 || true
$PY -c "
from PIL import Image, ImageOps
im=Image.open('rondas/$N/r_costado.png'); ImageOps.mirror(im).save('rondas/$N/r_costado.png')"
$PY $S/comparar.py rondas/$N/comparacion.png referencias/frente.png referencias/tres_cuartos.png referencias/derecha.png referencias/espalda.png -- rondas/$N/r_frente.png rondas/$N/r_tres_cuartos.png rondas/$N/r_costado.png rondas/$N/r_espalda.png
