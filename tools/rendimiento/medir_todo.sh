#!/bin/bash
# Mide los fps en varias situaciones y guarda un .json por cada una en CARPETA.
#   tools/rendimiento/medir_todo.sh CARPETA [ESCALAS...]
# Con QUITAR=ssao,ssil (variable de entorno) se apagan esos efectos (ver medir.gd).
# Con SITUACIONES="noche" se mide solo esa.
# ESCALAS por defecto: 2.0 (5K, lo que dibujaba el monitor 5K) y 0.75 (FHD de verdad).
# Usa "ajustes" para dejar que el juego elija según Ajustes.resolucion.
cd "$(dirname "$0")/../.." || exit 1
CARPETA="${1:-/tmp/rendimiento}"
shift
ESCALAS=("$@")
[ ${#ESCALAS[@]} -eq 0 ] && ESCALAS=(2.0 0.75)
mkdir -p "$CARPETA"
for situacion in ${SITUACIONES:-noche dia}; do
	for escala in "${ESCALAS[@]}"; do
		QUIETO_MAX=60 tools/rendimiento/godot_quieto.sh --disable-vsync --path . -s res://tools/rendimiento/medir.gd -- "$situacion" "$escala" "$CARPETA/${situacion}_${escala}${QUITAR:+_$QUITAR}.json" "$QUITAR" 2>&1 | grep MEDICION
	done
done
