#!/usr/bin/env bash
# Puts the exact Godot build Huntix pins onto a Linux machine, with a virtual
# display so captures work — headless runs tests, xvfb runs the game.
#
#   bash tools/cloud_godot.sh
#
# Idempotent: run it on every new machine, or once on a persistent one.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PINNED="$(cat "$ROOT/.godot-version")"
BIN_DIR="${HOME}/.local/bin"
ARCH="linux.x86_64"
ZIP="Godot_v4.8-stable_${ARCH}.zip"
URL="https://github.com/godotengine/godot/releases/download/4.8-stable/${ZIP}"

echo "Huntix pins ${PINNED}"

mkdir -p "$BIN_DIR"

if command -v godot >/dev/null 2>&1 && [ "$(godot --version)" = "$PINNED" ]; then
	echo "godot already present: $(command -v godot)"
else
	if command -v apt-get >/dev/null 2>&1; then
		SUDO=""
		if [ "$(id -u)" -ne 0 ]; then SUDO="sudo"; fi
		$SUDO apt-get update -qq
		# X, GL and the audio/udev stubs Godot wants on a bare image.
		$SUDO DEBIAN_FRONTEND=noninteractive apt-get install -y -qq \
			unzip wget ca-certificates xvfb libgl1 libglu1-mesa libxcursor1 \
			libxinerama1 libxi6 libxrandr2 libasound2 libpulse0 libudev1 fonts-dejavu-core
	fi
	echo "downloading ${URL}"
	tmp="$(mktemp -d)"
	wget -q -O "${tmp}/${ZIP}" "$URL"
	unzip -q -o "${tmp}/${ZIP}" -d "$tmp"
	find "$tmp" -maxdepth 1 -name "Godot_v4.8-stable_*" -type f -exec mv {} "${BIN_DIR}/godot" \;
	chmod +x "${BIN_DIR}/godot"
	rm -rf "$tmp"
	case ":$PATH:" in
		*":${BIN_DIR}:"*) ;;
		*) echo "add ${BIN_DIR} to PATH:  export PATH=\"${BIN_DIR}:\$PATH\"" ;;
	esac
fi

GODOT="$(command -v godot || echo "${BIN_DIR}/godot")"
VERSION="$("$GODOT" --version)"
if [ "$VERSION" != "$PINNED" ]; then
	echo "version mismatch: got ${VERSION}, want ${PINNED}" >&2
	exit 1
fi

echo "importing the project"
cd "$ROOT"
"$GODOT" --headless --import || true

cat <<'EOF'

Ready.

  tests (headless)     godot --headless --fixed-fps 60 --script tests/route.gd
  a frame (needs X)    xvfb-run -a godot --path . --fixed-fps 60 --audio-driver Dummy \
                         --resolution 1280x720 --script tools/shot_zone.gd -- \
                         --scene=res://city_breach.tscn --out=city-gameplay.png

xvfb with Mesa's software GL is slow but renders; for a faster frame use a machine
with a GPU, or accept the stills taking a few seconds each.
EOF
