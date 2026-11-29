#!/usr/bin/env bash
# Installs the latest stable Godot 4 (linux x86_64) into ~/.local/opt/godot without sudo.
set -euo pipefail
DEST="$HOME/.local/opt/godot"
mkdir -p "$DEST"
URL=$(curl -fsS https://api.github.com/repos/godotengine/godot/releases/latest | python3 -c "import sys,json;print(next(a['browser_download_url'] for a in json.load(sys.stdin)['assets'] if a['name'].endswith('linux.x86_64.zip') and 'mono' not in a['name']))")
TMP=$(mktemp -d)
curl -fsSL "$URL" -o "$TMP/godot.zip"
unzip -oq "$TMP/godot.zip" -d "$TMP"
BIN=$(find "$TMP" -maxdepth 1 -type f -name 'Godot_v*' | head -1)
install -m 755 "$BIN" "$DEST/godot"
rm -rf "$TMP"
"$DEST/godot" --version
