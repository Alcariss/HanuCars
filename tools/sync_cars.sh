#!/usr/bin/env bash
# Copies the modelled Duplo cars into the game project.
set -euo pipefail
SRC="${1:-$HOME/projects/duplo-cars/out}"
DST="$(dirname "$0")/../assets/cars"
mkdir -p "$DST"
for id in car2 car3 car4 car6 car7 car8 car9; do cp "$SRC/$id.glb" "$DST/$id.glb"; done
ls -la "$DST"
