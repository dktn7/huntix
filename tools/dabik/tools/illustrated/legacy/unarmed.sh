#!/bin/bash
set -eu
cd "$(dirname "$0")"
out=$(realpath ../../../docs/dabik/legacy-polish)
node base.js
work=$(mktemp -d)
echo "$work"
cp -r "$out/base" "$work/"
cp unarmed.gd unarmed.tscn "$work/"
cp -r ../../../{art,city.gd,city_breach.tscn,dabik.gd,hud.gd,hunter.gdshader,dabik_echo.gdshader} "$work/"
sed 's@res://city_breach.tscn@res://unarmed.tscn@' ../../../project.godot >"$work/project.godot"
node item_shader.js "$work"
cd "$work"
zip -qr "$out/unarmed-sprites.zip" base
zip -qr "$out/unarmed-godot.zip" project.godot *.gd *.tscn *.gdshader art base
godot --headless --import >import.log 2>&1
cp "$OLDPWD"/unarmed_{check,reel}.gd .
godot --headless --fixed-fps 60 --script unarmed_check.gd
