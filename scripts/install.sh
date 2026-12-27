#!/bin/bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_SOURCE="$ROOT_DIR/build/MoleBar.app"
APP_DEST="/Applications/MoleBar.app"

if [[ ! -d "$APP_SOURCE" ]]; then
    "$ROOT_DIR/scripts/build_app.sh"
fi

echo "Installing MoleBar.app to /Applications..."
rm -rf "$APP_DEST"
cp -R "$APP_SOURCE" "$APP_DEST"

echo "Opening MoleBar..."
open "$APP_DEST"
