#!/bin/zsh
# fotos.sh CARPETA situación… (ventana invisible; desde la carpeta del juego)
QUIETO_MAX=170 ../_cierre/con_godot.sh tools/capturas_luz/godot_quieto.sh --path . --resolution 1280x720 --fixed-fps 60 -s res://tools/pruebas_tiro/fotos.gd -- "$@" 2>&1 | grep -E "FOTO|SCRIPT ERROR|SHADER|at: .*gd:" | awk 'c[$0]++<1' | cut -c1-260 | head -60
