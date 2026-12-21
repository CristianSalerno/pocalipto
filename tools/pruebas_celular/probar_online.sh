#!/bin/bash
# Prueba del celular online: abre dos copias del juego SIN ventana (anfitrión e invitado) en este
# ordenador, las conecta por 127.0.0.1 y prueba mensajes, mensajes pendientes, ubicación, mapa y llamada.
#   tools/pruebas_celular/probar_online.sh
# Deja los registros en /tmp/celular_host.log y /tmp/celular_cliente.log.
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
SALIDA="${SALIDA:-/tmp}"
POCALIPTO_IP=127.0.0.1 perl -e 'alarm 600; exec @ARGV' "$GODOT" --headless --path . -s res://tools/pruebas_celular/probar_online.gd -- host > "$SALIDA/celular_host.log" 2>&1 &
host=$!
sleep 8
perl -e 'alarm 600; exec @ARGV' "$GODOT" --headless --path . -s res://tools/pruebas_celular/probar_online.gd -- cliente > "$SALIDA/celular_cliente.log" 2>&1 &
cliente=$!
wait $cliente; r2=$?
wait $host; r1=$?
grep -hE "^\[(host|cliente)\]|FALLOS|SCRIPT ERROR" "$SALIDA/celular_host.log" "$SALIDA/celular_cliente.log"
if [ $r1 -eq 0 ] && [ $r2 -eq 0 ]; then echo "ONLINE: TODO BIEN"; else echo "ONLINE: HAY FALLOS (host $r1, invitado $r2)"; exit 1; fi
