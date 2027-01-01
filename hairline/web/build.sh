#!/bin/sh
# Builds the browser playtest into hairline/build/web.
# Usage: web/build.sh [path to Godot 4.5]   (needs the Web export templates)
set -e
cd "$(dirname "$0")/.."
godot="${1:-godot}"
rm -rf build/web
mkdir -p build/web
"$godot" --headless --path . --import
"$godot" --headless --path . --export-release Web build/web/index.html
# The host takes files up to 32 MB, and serves .pck only as a download.
# shell.html puts both back together.
cd build/web
split -n 2 -a 1 --additional-suffix=.wasm index.wasm index.
base64 -w 0 index.pck > index.pck.txt
rm index.wasm index.pck index.png
ls -l
