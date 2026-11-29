#!/usr/bin/env bash
# Builds the GitHub Pages site into build/site: the intro page (web/intro) at the root and the
# Godot web export under game/. Needs the Godot web export templates for the installed version.
set -euo pipefail
cd "$(dirname "$0")/.."
G="$HOME/.local/opt/godot/godot"
rm -rf build/web build/site
mkdir -p build/web build/site
"$G" --headless --path . --import >/dev/null 2>&1 || true
"$G" --headless --path . --export-release Web build/web/index.html >/dev/null
cp -r web/intro/. build/site/
mkdir -p build/site/game
cp -r build/web/. build/site/game/
touch build/site/.nojekyll
du -sh build/site
