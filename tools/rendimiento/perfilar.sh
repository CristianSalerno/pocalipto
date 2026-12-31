#!/bin/bash
# Perfil por función de un recorrido (ver perfilador.gd):  tools/rendimiento/perfilar.sh RUTA HORA salida.txt
GODOT="${GODOT:-godot}"
cd "$(dirname "$0")/../.." || exit 1
"$GODOT" --headless --path . -s res://tools/rendimiento/perfilador.gd -- "$3" "${PUERTO:-6107}" &
sleep 3
CALIDAD="${CALIDAD:-alta}" SEGUNDOS="${SEGUNDOS:-10}" timeout "${TOPE:-280}" "$GODOT" --audio-driver Dummy --remote-debug "tcp://127.0.0.1:${PUERTO:-6107}" --path . \
	-s res://tools/rendimiento/medir_recorrido.gd -- "$1" "$2" "$3.json" > "$3.log" 2>&1
wait
