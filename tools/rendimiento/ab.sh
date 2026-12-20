#!/bin/bash
# Compara dos copias del juego INTERCALANDO las medidas (antes, después, antes, después...):
# si la máquina está ocupada (otras sesiones con Godot), el ruido les toca a las dos por igual.
#   tools/rendimiento/ab.sh CARPETA_ANTES CARPETA_DESPUES SALIDA [PASADAS]
# Variables: CASOS (ver medir_casos.sh), SEGUNDOS (20). Cada copia usa SUS herramientas.
ANTES="$1"; DESPUES="$2"; SALIDA="$3"; PASADAS="${4:-3}"
CASOS_AB="${CASOS:-barrio:noche este:noche horda:noche coche:noche fp:noche gasolinera:noche zoom:dia sur:noche}"
for p in $(seq 1 "$PASADAS"); do
	for caso in $CASOS_AB; do
		for lado in antes despues; do
			dir="$ANTES"; [ "$lado" = despues ] && dir="$DESPUES"
			(cd "$dir" && PASADA="$p" CASOS="$caso" SIN_FOTOS=1 SIN_TABLA=1 SEGUNDOS="${SEGUNDOS:-20}" \
				tools/rendimiento/medir_casos.sh "$SALIDA/$lado" 1 2>&1 | grep -v "resources still")
		done
	done
	echo "pasada $p lista"
done
echo "## antes → después"
python3 "$(dirname "$0")/tabla.py" "$SALIDA/despues" "$SALIDA/antes"
