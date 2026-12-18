#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
root=$PWD
source /workspace/huntix-tools/qa-env
cd "$root"
test "$(godot --version)" = "$(cat .godot-version)"
test "$(cat "$T/data/godot/export_templates/4.8.stable/version.txt")" = 4.8.stable
run=$(mktemp -d "$root/.godot/stage01-XXXXXXXX")
echo "Saving results under $run"
timeout 60 godot --headless --fixed-fps 60 --script tests/route.gd 2>&1 | tee "$run/route.log"
test "$(grep -c ' PASS ' "$run/route.log")" = 18
if grep -q 'ERROR:' "$run/route.log"; then exit 1; fi
timeout 60 godot --headless --fixed-fps 60 --script tests/facing.gd 2>&1 | tee "$run/facing.log"
test "$(grep -c '^PASS ' "$run/facing.log")" = 8
if grep -q 'ERROR:' "$run/facing.log"; then exit 1; fi
timeout 60 godot --headless --fixed-fps 60 --script tests/depth.gd 2>&1 | tee "$run/depth.log"
test "$(grep -c '^PASS ' "$run/depth.log")" = 44
if grep -q 'ERROR:' "$run/depth.log"; then exit 1; fi
# Whitelist game resources only. QA autoload and session files stay outside exports.
mkdir "$run/source"
cp -r art base audio *.gd *.tscn *.gdshader project.godot "$run/source/"
export P="$run/game"
python "$T/stage.py" "$run/source" "$P"
# Allow the dummy audio mixer to release WAV references after scene teardown.
# Only the temporary QA runner changes. Keep its error checks intact.
sed -i '/await _teardown_runtime_scene()/a\\tawait _tree.process_frame\n\tOS.delay_msec(250)' "$P/addons/godot_qa/qa_scenario_executor.gd"
mkdir -p "$P/qa/scenarios"
cp tests/breach.yaml "$P/qa/scenarios/"
godot-qa import --project "$P" --json >"$run/import.json"
godot-qa scenario profile breach --project "$P" --headless --json >"$run/profile.json"
python - "$run/profile.json" <<'PY'
import json, sys
response = json.load(open(sys.argv[1]))
assert response["ok"] and response["data"]["process"]["exit_code"] == 0
assert response["data"]["logs"]["error_count"] == 0
print(response["message"])
PY
timeout 120 python tests/live.py
