#!/bin/bash
# Partida para jugar empezando dentro de una casa del barrio, sin infectados cerca (M: celular).
cd "$(dirname "$0")/../.."
exec godot --path . -s res://tools/pruebas_celular/jugar_en_casa.gd -- "$@"
