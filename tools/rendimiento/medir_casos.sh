#!/bin/bash
# Pasa TODOS los casos del plan de rendimiento (PLAN_RENDIMIENTO.md) varias veces y saca una tabla
# con la mediana de cada uno.
#   tools/rendimiento/medir_casos.sh CARPETA [PASADAS]
# Variables de entorno:
#   CASOS="este:noche barrio:noche"  solo esos casos (RUTA:HORA[:CLIMA])
#   FRIO=1      además mide los casos de FRIO_CASOS con la caché de sombreadores vacía ("primera vez")
#   SEGUNDOS=30 duración de cada recorrido
#   ARRANQUE=60 segundos de más para que cargue (con godot_lento.sh hacen falta unos 300)
#   PANTALLA_COMPLETA=1  ventana sin bordes que llena la pantalla del portátil
# Antes de cada pasada espera a que no haya otro Godot abierto (ensucia los números).
cd "$(dirname "$0")/../.." || exit 1
CARPETA="${1:-/tmp/rendimiento}"
PASADAS="${2:-3}"
mkdir -p "$CARPETA"
CASOS_DE_FABRICA="quieto:dia quieto:noche barrio:noche norte:dia este:noche sur:noche oeste:noche bosque:noche horda:noche este:noche:tormenta coche:noche coche_fp:noche fp:noche zoom:dia pueblo:noche gasolinera:noche granja:noche"
CASOS="${CASOS:-$CASOS_DE_FABRICA}"
FRIO_CASOS="${FRIO_CASOS:-este:noche horda:noche}"
DIR_FRIO="$HOME/Library/Application Support/Pocalipto-Medida-Fria"

# Godots abiertos hace menos de una hora (los que llevan más son ventanas olvidadas de otras
# sesiones, como una vitrina quieta: se avisa pero no se espera por ellos)
godots_recientes() {
	local n=0 pid t
	for pid in $(pgrep -x godot); do
		t=$(ps -o etime= -p "$pid" 2>/dev/null | tr -d ' ')  # mm:ss, hh:mm:ss o dd-hh:mm:ss
		[ -z "$t" ] && continue
		[[ "$t" == *-* || "$t" == *:*:* ]] && continue  # más de una hora abierto
		n=$((n + 1))
	done
	echo "$n"
}

esperar_solo() {
	for _ in $(seq 1 "${ESPERA_MAX:-360}"); do  # de 5 en 5 s: hasta 30 minutos de fábrica
		[ "$(godots_recientes)" = "0" ] && return 0
		sleep 5
	done
	echo "AVISO: sigue habiendo otro Godot abierto; se mide igual" >&2
}

# Mientras se mide, mira cada segundo si aparece OTRO Godot (de otra sesión): si aparece, esa
# medida está sucia y se repite (hasta 6 veces) cuando la máquina vuelva a estar sola.
vigilar() {  # $1 = archivo donde apuntar si hubo intrusos
	sleep 3  # (el nuestro tarda un poco en arrancar)
	while [ -f "$1.midiendo" ]; do
		[ "$(godots_recientes)" -gt 1 ] && echo sucio > "$1"
		sleep 1
	done
}

medir() {  # $1 = caso, $2 = pasada, $3 = prefijo
	local ruta hora clima
	IFS=: read -r ruta hora clima <<<"$1"
	clima="${clima:-despejado}"
	local nombre="$3${ruta}_${hora}_${clima}_$2"
	local marca="$CARPETA/.$nombre"
	for intento in $(seq 1 "${INTENTOS:-6}"); do
		esperar_solo
		rm -f "$marca" "$CARPETA/$nombre.json"
		touch "$marca.midiendo"
		vigilar "$marca" &
		FOTOS=$([ "$2" = 1 ] && [ -z "$SIN_FOTOS" ] && echo 1) CLIMA="$clima" QUIETO_MAX=$(( ${SEGUNDOS:-30} + ${ARRANQUE:-60} )) tools/rendimiento/godot_quieto.sh --disable-vsync --path . \
			-s res://tools/rendimiento/medir_recorrido.gd -- "$ruta" "$hora" "$CARPETA/$nombre.json" 2>&1 | grep -E "SCRIPT ERROR|SHADER ERROR|^ERROR" | grep -v "resources still" | head -3
		rm -f "$marca.midiendo"
		wait
		if [ -f "$marca" ] && [ "$intento" = "${INTENTOS:-6}" ]; then
			echo "aceptada sucia (otro Godot abierto en los $intento intentos): $nombre" >&2
			rm -f "$marca"
			break
		fi
		if [ -f "$marca" ]; then
			echo "sucia (otro Godot abierto): $nombre, intento $intento" >&2
			rm -f "$marca" "$CARPETA/$nombre.json"
			sleep 20
			continue
		fi
		break
	done
	[ -f "$CARPETA/$nombre.json" ] || echo "falló $nombre" >&2
}

# PASADA=N: hace solo esa pasada (para intercalar dos versiones, ver ab.sh)
for p in ${PASADA:-$(seq 1 "$PASADAS")}; do
	for caso in $CASOS; do
		medir "$caso" "$p" ""
	done
	if [ -n "$FRIO" ]; then
		# "Primera vez": el juego usa otra carpeta de datos, así la caché de sombreadores empieza vacía
		# (la de verdad, Pocalipto-Caricatura, no se toca)
		printf '[application]\nconfig/custom_user_dir_name="Pocalipto-Medida-Fria"\n' > override.cfg
		for caso in $FRIO_CASOS; do
			rm -rf "$DIR_FRIO"
			medir "$caso" "$p" "FRIO_"
		done
		rm -f override.cfg
		rm -rf "$DIR_FRIO"
	fi
done
[ -z "$SIN_TABLA" ] && python3 tools/rendimiento/tabla.py "$CARPETA" | tee "$CARPETA/tabla.md"
