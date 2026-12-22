#!/bin/bash
# Vitrina para mirar personajes al azar con el ratón: girar, acercar, de día o de noche, quietos o andando.
cd "$(dirname "$0")/../.."
exec godot --path . -s res://tools/personajes/mirar.gd -- "$@"
