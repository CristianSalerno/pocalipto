#!/bin/bash
# MEDIR EN WINDOWS (31/12/2026): lo mismo que medir_casos.sh, que solo anda en la Mac.
# Corre cada caso de medir_recorrido.gd, una vez por carpeta de juego y ALTERNANDO, así el ruido de la
# computadora les toca a todas por igual. No abrir el juego ni otro Godot mientras mide.
#   tools/rendimiento/medir_pc.sh SALIDA PASADAS CARPETA_ANTES [CARPETA_AHORA ...]
# Variables: CASOS="barrio:noche este:dia" (RUTA:HORA[:CLIMA]) · CALIDADES="alta baja muy_baja" · SEGUNDOS=20 · GODOT
# La tabla sale con tools/rendimiento/tabla_pc.pl SALIDA
GODOT="${GODOT:-godot}"
salida="$(mkdir -p "$1" && cd "$1" && pwd -W 2>/dev/null || pwd)"; pasadas="$2"; shift 2
for p in $(seq 1 "$pasadas"); do
	for calidad in ${CALIDADES:-alta}; do
		for caso in ${CASOS:-barrio:noche este:noche bosque:dia horda:noche coche:noche pueblo:noche}; do
			IFS=: read -r ruta hora clima <<<"$caso"
			for carpeta in "$@"; do
				nombre="$(basename "$carpeta")__${calidad}__${ruta}_${hora}${clima:+_$clima}__$p"
				CALIDAD="$calidad" CLIMA="${clima:-despejado}" SEGUNDOS="${SEGUNDOS:-20}" FOTOS=$([ "$p" = 1 ] && echo 1) \
					timeout "${TOPE:-300}" "$GODOT" --audio-driver Dummy --disable-vsync $EXTRA --path "$carpeta" \
					-s res://tools/rendimiento/medir_recorrido.gd -- "$ruta" "$hora" "$salida/$nombre.json" > "$salida/$nombre.log" 2>&1
				[ -f "$salida/$nombre.json" ] || echo "FALLÓ $nombre"
			done
		done
	done
done
