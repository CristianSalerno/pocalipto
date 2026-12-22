#!/bin/bash
# Corre Godot CON ventana (hace falta para dibujar las capturas) sin molestar a quien usa la compu:
# - abre en la pantalla del laptop ("Built-in"), si hay; si no, en la que elija el sistema
# - macOS pone a Godot adelante al abrirlo: en los primeros segundos se le devuelve el foco
#   a la app que estaba adelante (por su número de proceso, sin abrir nada)
# - sin sonido, y se cierra sola a los QUIETO_MAX segundos (90 de fábrica) pase lo que pase
# Basado en tools/godot_quieto.sh de storm-miners.
#   tools/capturas_luz/godot_quieto.sh --path . -s res://tools/capturas_luz/capturar.gd -- dia /tmp/dia.png
GODOT="${GODOT:-godot}"
PANTALLA=$(osascript -l JavaScript -e 'ObjC.import("AppKit"); var s = $.NSScreen.screens, r = ""; for (var i = 0; i < s.count; i++) { var n = s.objectAtIndex(i).localizedName.js; if (r === "" && /built-in|integrad/i.test(n)) r = String(i); } r' 2>/dev/null)
EXTRA=()
[[ "$PANTALLA" =~ ^[0-9]+$ ]] && EXTRA=(--screen "$PANTALLA")
front=$(lsappinfo front)
front_pid=$(lsappinfo info -only pid "$front" | sed -E 's/[^0-9]//g')
"$GODOT" "${EXTRA[@]}" --audio-driver Dummy "$@" &
pid=$!
trap 'kill "$pid" 2>/dev/null' ALRM TERM INT HUP
( sleep "${QUIETO_MAX:-90}"; kill "$pid" 2>/dev/null ) >/dev/null 2>&1 &   # sin la salida: si no, un "| grep" espera los 90 s
guard=$!
for _ in $(seq 1 80); do
	sleep 0.1
	kill -0 "$pid" 2>/dev/null || break
	now=$(lsappinfo front)
	name=$(lsappinfo info -only name "$now")
	now_pid=$(lsappinfo info -only pid "$now" | sed -E 's/[^0-9]//g')
	if [[ "$name" == *odot* ]] && [ -n "$front_pid" ] && [ "$now_pid" != "$front_pid" ] && kill -0 "$front_pid" 2>/dev/null; then
		osascript -l JavaScript -e "ObjC.import('AppKit'); var a = \$.NSRunningApplication.runningApplicationWithProcessIdentifier($front_pid); a.isNil() || a.activateWithOptions(2)" >/dev/null 2>&1
	fi
done
wait "$pid"
code=$?
kill "$guard" 2>/dev/null
exit $code
