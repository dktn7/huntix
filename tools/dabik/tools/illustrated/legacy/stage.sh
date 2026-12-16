#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
out=$(realpath ../../../docs/dabik/legacy-polish)
work=$(mktemp -d)
echo "$work"
test "$(godot --version)" = "$(cat ../../../.godot-version)"
mkdir "$work/legacy"
cp -r "$out/layers" "$work/legacy/"
cp "$out"/{skills.png,guard.png,legacy.png,*.tres,*.json} "$work/legacy/"
cp -r ../../../{art,city.gd,city_breach.tscn,dabik.gd,hud.gd,hunter.gdshader,dabik_echo.gdshader} "$work/"
node shade.js "$work/hunter.gdshader"
sed 's@res://city_breach.tscn@res://legacy/duel.tscn@' ../../../project.godot >"$work/project.godot"
cp README.md "$work/"
cp README.md "$out/"
cp powers.gd equipment.gd guard.gd duel.gd duel.tscn duel_hud.gd preview.* "$work/legacy/"
cp links.gd powers_check.gd powers_reel.gd stance_reel.gd stance_check.gd late.gd bout.gd duel_checks.gd chain.gd reel.gd flow.gd compare.gd "$work/"
cd "$work"
zip -qr sprites.zip legacy/layers README.md legacy/{skills.png,guard.png,legacy.png,*.tres,*.json}
zip -qr playtest.zip README.md project.godot city.gd dabik.gd hud.gd *.gdshader *.tscn legacy/* art/*
cp sprites.zip playtest.zip "$out/"
godot --headless --import >import.log 2>&1
godot --headless --fixed-fps 60 --script reel.gd >test.log 2>&1
godot --headless --fixed-fps 60 --script compare.gd >>test.log 2>&1
godot --headless --fixed-fps 60 --script flow.gd >>test.log 2>&1
godot --headless --fixed-fps 60 --script chain.gd >>test.log 2>&1
godot --headless --fixed-fps 60 --script duel_checks.gd >>test.log 2>&1
godot --headless --fixed-fps 60 --script bout.gd >>test.log 2>&1
godot --headless --fixed-fps 60 --script late.gd >>test.log 2>&1
godot --headless --fixed-fps 60 --script stance_check.gd >>test.log 2>&1
godot --headless --fixed-fps 60 --script powers_check.gd >>test.log 2>&1
godot --headless --fixed-fps 60 --script links.gd >>test.log 2>&1
cat test.log
if grep -E 'ERROR:|FAIL' import.log test.log; then exit 1; fi
