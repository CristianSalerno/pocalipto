#!/bin/bash
# Prueba de cargar gente en compañía: anfitrión e invitado sin ventana, en este ordenador.
#   tools/cargar/online.sh CARPETA
cd "$(dirname "$0")/../.." || exit 1
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
C="$1"; mkdir -p "$C"; rm -f "$C"/senal_* "$C/nombres"
export POCALIPTO_IP=127.0.0.1 POCALIPTO_PUERTO="${POCALIPTO_PUERTO:-29471}"
"$GODOT" --headless --path . -s res://tools/cargar/online.gd -- host "$C" > "$C/host.txt" 2>&1 & h=$!
"$GODOT" --headless --path . -s res://tools/cargar/online.gd -- cliente "$C" > "$C/cliente.txt" 2>&1 & k=$!
( sleep "${MAXIMO:-300}"; kill $h $k 2>/dev/null ) >/dev/null 2>&1 & g=$!
wait $h $k; kill $g 2>/dev/null
grep -hE "^OK|^MAL|^FIN" "$C/host.txt" "$C/cliente.txt"
grep -hE "ERROR" -A3 "$C/host.txt" "$C/cliente.txt" | cut -c1-200 | head -30
