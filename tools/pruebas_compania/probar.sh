#!/bin/bash
# El mundo nuevo entre dos: abre anfitrión e invitado en este ordenador (127.0.0.1) y prueba una parte.
#   tools/pruebas_compania/probar.sh armas|animales|limosna|planta|tiros|entrar|corte|corte_final|corte_ataque|botes|botin|cargar [carpeta] [foto: host|cliente]
# Sin ventana los dos, salvo el que haga fotos (ventana invisible). Se cierran solos a los TOPE segundos.
cd "$(dirname "$0")/../.." || exit 1
PARTE="${1:-armas}"
SALIDA="${2:-${TMPDIR:-/tmp}/compania}"
FOTO="${3:-}"
TOPE="${TOPE:-58}"
G="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
GUION=res://tools/pruebas_compania/probar.gd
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
