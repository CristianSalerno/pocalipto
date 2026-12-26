#!/bin/bash
# Prueba rápida del códec, la cola y la privacidad (sin red, sin ventana, sin micrófono).
cd "$(dirname "$0")/../.." || exit 1
GODOT=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
exec perl -e 'alarm 60; exec @ARGV' "$GODOT" --headless --path . -s tools/pruebas_voz/codec.gd
