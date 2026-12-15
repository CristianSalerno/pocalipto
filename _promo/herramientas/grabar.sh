#!/bin/bash
# grabar.sh CLIP fotogramas [apaisado] → /home/claude/promo/clips/CLIP/
set -u
G=/home/claude/godot_dl/Godot_v4.7.2-stable_linux.x86_64
D=/home/claude/p_promo_$1
rm -rf $D; mkdir -p $D
cp -r /home/claude/proyecto/{project.godot,scripts,assets,escenas,datos} $D/
cp -r /home/claude/proyecto/.godot $D/ 2>/dev/null
mkdir -p $D/_test && cp /home/claude/promo/clip.gd $D/_test/prueba.gd
sed -i 's|^Ajustes="\*res://scripts/ajustes.gd"|&\nPrueba="*res://_test/prueba.gd"|' $D/project.godot
if [ "${3-}" = "" ]; then
  sed -i 's/viewport_width=1280/viewport_width=720/; s/viewport_height=720/viewport_height=1280/' $D/project.godot
  RES="720x1280"
else RES="1280x720"; fi
cd $D
timeout 300 $G --headless --import >/dev/null 2>&1
O=/home/claude/promo/clips/$1; mkdir -p $O; rm -f $O/*.png
CLIP=$1 timeout 1500 xvfb-run -a -s "-screen 0 1280x1280x24" $G --rendering-driver vulkan --resolution $RES --write-movie $O/f.png --fixed-fps 30 --quit-after $2 res://escenas/mundo_3d.tscn 2>&1 | grep -E "SCRIPT|at: |ERROR" | grep -v material | head -8
ls $O | wc -l
