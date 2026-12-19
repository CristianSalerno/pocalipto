#!/bin/bash
# Saca una captura de cada situación de luz en la carpeta indicada.
# Uso: tools/capturas_luz/capturar_todas.sh _capturas_luz/antes
set -u
cd "$(dirname "$0")/../.."
DESTINO="${1:?falta la carpeta de destino}"
mkdir -p "$DESTINO"
touch "$(dirname "$DESTINO")/.gdignore" 2>/dev/null  # que Godot no importe las capturas
export GODOT="${GODOT:-godot}"
for s in ${SITUACIONES:-calle_noche linterna_fp coche_faros casa_lampara campo_luna noche_niebla atardecer dia}; do
	echo "== $s"
	tools/capturas_luz/godot_quieto.sh --path . --fixed-fps 30 --resolution 1280x720 -s res://tools/capturas_luz/capturar.gd -- "$s" "$PWD/$DESTINO/$s.png" 2>&1 \
		| grep -E "SCRIPT ERROR|ERROR: .*res://|captura guardada" | head -6
done
