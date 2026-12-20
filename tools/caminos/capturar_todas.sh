#!/bin/bash
# Capturas de los caminos de tierra, estilo viejo y nuevo, en la carpeta indicada.
# Uso: tools/caminos/capturar_todas.sh _capturas_caminos
set -u
cd "$(dirname "$0")/../.."
DESTINO="${1:?falta la carpeta de destino}"
mkdir -p "$DESTINO"
touch "$DESTINO/.gdignore"  # que Godot no importe las capturas
for s in ${SITUACIONES:-recto borde cruce vereda}; do
	for estilo in nuevo viejo; do
		for hora in ${HORAS:-dia}; do
			echo "== $s $estilo $hora"
			tools/capturas_luz/godot_quieto.sh --path . --fixed-fps 30 --resolution 1280x720 -s res://tools/caminos/capturar.gd -- \
				"$s" "$PWD/$DESTINO/${s}_${hora}_${estilo}.png" "$estilo" "$hora" 2>&1 \
				| grep -E "SCRIPT ERROR|ERROR: .*res://|captura guardada|caminos:" | head -8
		done
	done
done
