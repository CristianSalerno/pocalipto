#!/bin/bash
# Partida para jugar empezando dentro de una casa del barrio, sin infectados cerca (M: celular).
# Con "auto": empiezas al lado de un coche, al atardecer, con 4 infectados que vienen (se cuelgan del coche).
cd "$(dirname "$0")/../.."
exec godot --path . -s res://tools/pruebas_celular/jugar_en_casa.gd -- "$@"
