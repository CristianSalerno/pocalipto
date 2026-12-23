#!/bin/bash
# Abre directamente el patio de pruebas de los vehículos (lo mismo que "Vehicle yard" en el menú principal).
cd "$(dirname "$0")/.."
exec godot --path . -s res://tools/patio_vehiculos.gd
