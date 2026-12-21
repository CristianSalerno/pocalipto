#!/bin/bash
# Abre el juego con barras para acomodar el celular en la mano (ver ajustar_celular.gd).
#   tools/pruebas_celular/ajustar_celular.sh primera
#   tools/pruebas_celular/ajustar_celular.sh tercera
#   tools/pruebas_celular/ajustar_celular.sh linterna   (primera persona con la linterna del celular prendida)
cd "$(dirname "$0")/../.."
exec godot --path . -s res://tools/pruebas_celular/ajustar_celular.gd -- "${1:-tercera}"
