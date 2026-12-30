#!/bin/bash
# Casas y equipo entre dos: abre anfitrión e invitado en este ordenador (127.0.0.1) y prueba una parte, primero
# hace el anfitrión y mira el invitado, y después al revés. Con "entrar", el invitado llega cuando ya está todo hecho.
#   tools/pruebas_online_casas/probar.sh casas|agua|garage|ropa|techos|uno|carrera|alturas|escalera|entrar|fotos [carpeta] [foto: host|cliente]
# Sin ventana los dos, salvo el que haga fotos (ventana invisible; partes "fotos" y "garage"). Se cierran solos a los TOPE segundos.
cd "$(dirname "$0")/../.." || exit 1
PARTE="${1:-casas}"
SALIDA="${2:-${TMPDIR:-/tmp}/online_casas}"
FOTO="${3:-}"
TOPE="${TOPE:-200}"
G="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
GUION="${GUION:-res://tools/pruebas_online_casas/probar.gd}"  # (otra prueba puede traer el suyo: tools/destruccion/online.gd)
export POCALIPTO_PUERTO="${POCALIPTO_PUERTO:-24691}"  # propio: a la vez puede haber otras pruebas en el 24680
mkdir -p "$SALIDA"
rm -f "$SALIDA"/senal_*
lanzar() {
	if [ "$FOTO" = "$1" ]; then
		QUIETO_MAX=$TOPE POCALIPTO_IP=127.0.0.1 tools/capturas_luz/godot_quieto.sh --resolution 1280x720 --path . -s $GUION -- "$1" "$PARTE" "$SALIDA" > "$SALIDA/$1.log" 2>&1 &
	else
		POCALIPTO_IP=127.0.0.1 perl -e 'alarm shift; exec @ARGV' "$TOPE" "$G" --headless --path . -s $GUION -- "$1" "$PARTE" "$SALIDA" > "$SALIDA/$1.log" 2>&1 &
	fi
}
lanzar host
a=$!
lanzar cliente
b=$!
trap 'kill $a $b 2>/dev/null' INT TERM HUP
wait $a $b
grep -hE "^\[(host|cliente)\]|SCRIPT ERROR|Parse Error|^ +at: .*\.gd|ERROR: .*(rpc|RPC|Node not found)" "$SALIDA/host.log" "$SALIDA/cliente.log" | cut -c1-220 | uniq -c
# Vale solo si las dos copias llegaron al final y ninguna falló.
fines=$(grep -hE "^\[(host|cliente)\] FIN" "$SALIDA/host.log" "$SALIDA/cliente.log" | wc -l)
if [ "$fines" -lt 2 ]; then echo "SIN TERMINAR: $PARTE se cortó a los $TOPE s"; exit 1; fi
! grep -qE "FALLA|SCRIPT ERROR" "$SALIDA/host.log" "$SALIDA/cliente.log"
