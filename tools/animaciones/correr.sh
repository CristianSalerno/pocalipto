#!/bin/zsh
# Corre una prueba sin ventana y muestra los errores propios. Uso: correr.sh res://tools/... argumentos
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . -s "$@" 2>&1 | grep -v "material_get_instance\|Parameter \"material\" is null"
