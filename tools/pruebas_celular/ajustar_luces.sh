#!/bin/bash
# Barras para ajustar la luz de noche en vivo (F7 oculta las barras).
cd "$(dirname "$0")/../.."
mkdir -p _capturas_celular
exec godot --path . -s res://tools/pruebas_celular/ajustar_luces.gd
