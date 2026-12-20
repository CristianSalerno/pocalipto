#!/bin/bash
# Mide el efecto de cada historia del plan prendiendo las mejoras DE A UNA (en el orden del plan):
# estado 0 = todas apagadas, estado 1 = solo R-01, estado 2 = R-01 + R-02, ... estado 7 = todas.
#   tools/rendimiento/por_historia.sh CARPETA [PASADAS]
# Variables: CASOS (de fábrica: este:noche horda:noche barrio:noche), ESTADOS (0 1 2 3 4 5 6 7),
#   FRIO_ESTADOS (1 2: "primera vez" de este:noche, para ver R-02)
cd "$(dirname "$0")/../.." || exit 1
CARPETA="${1:-/tmp/por_historia}"
PASADAS="${2:-3}"
MEJORAS=(reparto precalentar campo_hilos personajes barrio tope_sombras menos_trabajo)
apagar_desde() {  # las mejoras del estado $1 en adelante, apagadas
	local IFS=,
	echo "${MEJORAS[*]:$1}"
}
for e in ${ESTADOS:-0 1 2 3 4 5 6 7}; do
	APAGAR="$(apagar_desde "$e")" CASOS="${CASOS:-este:noche horda:noche barrio:noche}" SEGUNDOS="${SEGUNDOS:-25}" \
		tools/rendimiento/medir_casos.sh "$CARPETA/estado_$e" "$PASADAS" > /dev/null
	echo "estado $e listo"
done
for e in ${FRIO_ESTADOS:-1 2}; do
	APAGAR="$(apagar_desde "$e")" CASOS=" " FRIO=1 FRIO_CASOS="este:noche" SEGUNDOS="${SEGUNDOS:-25}" \
		tools/rendimiento/medir_casos.sh "$CARPETA/frio_$e" "$PASADAS" > /dev/null
	echo "frío $e listo"
done
for e in ${ESTADOS:-0 1 2 3 4 5 6 7}; do
	echo "## Estado $e (apagadas: $(apagar_desde "$e"))"
	python3 tools/rendimiento/tabla.py "$CARPETA/estado_$e"
done
for e in ${FRIO_ESTADOS:-1 2}; do
	echo "## Primera vez, estado $e"
	python3 tools/rendimiento/tabla.py "$CARPETA/frio_$e"
done
