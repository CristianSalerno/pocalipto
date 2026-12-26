#!/bin/zsh
# Corre la prueba de los tiros sin ventana y deja solo lo que importa. Con "cargador", la de un cargador contra la pared. Desde la carpeta del juego.
G=(/Applications/Godot.app/Contents/MacOS/Godot)
[[ -x ../_cierre/con_godot.sh ]] && G=(../_cierre/con_godot.sh $G)
# Pasado el tiempo cierra también Godot, no solo el envoltorio.
perl -e '$t=shift @ARGV; $p=fork; if(!$p){setpgrp; exec @ARGV} $SIG{ALRM}=sub{kill "TERM",-$p}; alarm $t; waitpid $p,0' ${TIEMPO:-400} $G --headless --path . -s res://tools/pruebas_tiro/probar.gd -- "$@" 2>&1 | tee ${TMPDIR:-/tmp}/tiro.log | grep -E "PRUEBA|SCRIPT ERROR|at: .*gd:" | grep -v "material_" | awk 'c[$0]++<1' | cut -c1-300 | head -90
