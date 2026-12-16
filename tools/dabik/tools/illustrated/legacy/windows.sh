set -eu
cd "$(dirname "$0")"
out=$(realpath ../../../docs/dabik/legacy-polish)
test "$(godot --version)" = "$(cat ../../../.godot-version)"
work=$(mktemp -d)
echo "$work"
cd "$work"
unzip -q "$out/playtest.zip"
cat >export_presets.cfg <<'CFG'
[preset.0]
name="Windows Desktop"
platform="Windows Desktop"
runnable=true
export_filter="all_resources"
include_filter=""
exclude_filter=""
export_path="../Huntix.exe"
[preset.0.options]
binary_format/architecture="x86_64"
application/modify_resources=false
CFG
godot --headless --import >import.log 2>&1
mkdir release
godot --headless --export-release "Windows Desktop" "$work/release/Huntix.exe" >export.log 2>&1
cp README.md release/
cd release
zip -q "$out/Windows.zip" *
ls -lh
