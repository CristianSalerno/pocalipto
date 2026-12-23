#!/bin/bash
# Corre Godot CON ventana (hace falta para dibujar las capturas) sin molestar a quien usa la compu:
# - la ventana es INVISIBLE y nunca toma el foco, el teclado ni el ratón (invisible/invisible.m)
# - no hace caso a los ajustes guardados de pantalla completa (POCALIPTO_QUIETO, scripts/ajustes.gd)
# - sin sonido, y se cierra sola a los QUIETO_MAX segundos (90 de fábrica) pase lo que pase
#   tools/capturas_luz/godot_quieto.sh --path . -s res://tools/capturas_luz/capturar.gd -- dia /tmp/dia.png
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
AQUI="$(cd "$(dirname "$0")" && pwd)/invisible"
LIB="${TMPDIR:-/tmp}/pocalipto_invisible.dylib"
if [ ! -f "$LIB" ] || [ "$AQUI/invisible.m" -nt "$LIB" ]; then
	# Sin esto la ventana taparía la pantalla: si no se puede preparar, no se abre nada
	clang -dynamiclib -fobjc-arc -Wno-deprecated-declarations -framework Cocoa -framework Carbon "$AQUI/invisible.m" -o "$LIB" || exit 3
fi
POCALIPTO_QUIETO=1 DYLD_INSERT_LIBRARIES="$LIB" "$GODOT" --disable-vsync --audio-driver Dummy "$@" &
pid=$!
trap 'kill "$pid" 2>/dev/null' ALRM TERM INT HUP
( sleep "${QUIETO_MAX:-90}"; kill "$pid" 2>/dev/null ) >/dev/null 2>&1 &   # sin la salida: si no, un "| grep" espera los 90 s
guard=$!
wait "$pid"
code=$?
kill "$guard" 2>/dev/null
exit $code
