#!/usr/bin/env bash
# Builds the browser version into builds/web on a Linux host (Render runs this on every push).
set -euo pipefail
cd "$(dirname "$0")/.."
version=4.8
release="https://github.com/godotengine/godot/releases/download/$version-stable"
work="$(mktemp -d)"
templates="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/$version.stable"
mkdir -p "$templates" builds/web
curl -fsSL -o "$work/godot.zip" "$release/Godot_v$version-stable_linux.x86_64.zip"
unzip -q "$work/godot.zip" -d "$work"
curl -fsSL -o "$work/templates.tpz" "$release/Godot_v$version-stable_export_templates.tpz"
unzip -qjo "$work/templates.tpz" templates/version.txt templates/web_nothreads_release.zip -d "$templates"
rm "$work/templates.tpz"
godot="$work/Godot_v$version-stable_linux.x86_64"
"$godot" --headless --path . --import
"$godot" --headless --path . --export-release Web builds/web/index.html
test -s builds/web/index.pck && test -s builds/web/index.wasm
ls -la builds/web
