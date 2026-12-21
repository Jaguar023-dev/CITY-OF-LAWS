#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
DEST="$ROOT/UnityProject/Assets/GameAssets"
mkdir -p "$DEST/Characters" "$DEST/People" "$DEST/Vehicles" "$DEST/Buildings"
cp -a "$ROOT/assets/characters/." "$DEST/Characters/"
cp -a "$ROOT/assets/external/people/." "$DEST/People/"
cp -a "$ROOT/assets/external/vehicles/." "$DEST/Vehicles/"
cp -a "$ROOT/assets/external/buildings/." "$DEST/Buildings/"
printf 'Staged offline models and textures into %s\n' "$DEST"
