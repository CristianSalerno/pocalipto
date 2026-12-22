#!/bin/zsh
# uso: ./haz.sh hatch   → arma el modelo, exporta el .glb y deja la foto en fotos/hatch.jpg
cd ${0:A:h}/../../..
/Applications/Blender.app/Contents/MacOS/Blender -b --python-exit-code 1 --python _referencias/blender/vehiculos/$1.py -- $PWD 2>&1 | grep -E "==|Error|error|  File|AVISO" | tail -${2:-14}
