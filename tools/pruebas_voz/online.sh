#!/bin/bash
# Voz y llamadas online: dos copias del juego SIN ventana en este ordenador. No abre el micrófono (voz inventada).
# Registros en $SALIDA (por defecto /tmp): voz_host.log y voz_cliente.log.
cd "$(dirname "$0")/../.." || exit 1
GODOT=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
SALIDA=${SALIDA:-/tmp}
G=res://tools/pruebas_voz/online.gd
# El puerto es uno solo para todo el ordenador: si otra prueba lo usa, se espera
for i in $(seq 150); do lsof -nP -iUDP:24680 >/dev/null 2>&1 || break; sleep 2; done
POCALIPTO_IP=127.0.0.1 perl -e 'alarm 480; exec @ARGV' "$GODOT" --headless --path . -s $G -- host > "$SALIDA/voz_host.log" 2>&1 &
host=$!
sleep 8
if ! lsof -nP -a -p $host -iUDP:24680 >/dev/null 2>&1; then
	kill $host 2>/dev/null
	echo "VOZ ONLINE: el puerto 24680 está ocupado por otra partida; volver a intentar"
	exit 75
fi
perl -e 'alarm 480; exec @ARGV' "$GODOT" --headless --path . -s $G -- cliente > "$SALIDA/voz_cliente.log" 2>&1 &
cliente=$!
wait $host; r1=$?
sleep 3
kill $cliente 2>/dev/null  # (por si se quedó esperando al anfitrión)
wait $cliente 2>/dev/null
grep -hE "^\[(host|cliente)\]|^  [a-z0-9]|FALLOS" "$SALIDA/voz_host.log"
grep -hE "SCRIPT ERROR|^ERROR" "$SALIDA/voz_host.log" "$SALIDA/voz_cliente.log" | sort | uniq -c
if [ $r1 -eq 0 ]; then echo "VOZ ONLINE: TODO BIEN"; else echo "VOZ ONLINE: HAY FALLOS ($r1)"; exit 1; fi
