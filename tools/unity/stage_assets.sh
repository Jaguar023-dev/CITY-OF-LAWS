#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
DEST="$ROOT/UnityProject/Assets/GameAssets"
mkdir -p "$DEST/Characters" "$DEST/People" "$DEST/Vehicles" "$DEST/Buildings" "$DEST/Vegetation" "$DEST/Aircraft" "$DEST/Interiors"
mkdir -p "$ROOT/assets/external/grab3d-people"

# CC0 high-detail rigged human base model (includes Walk and Run takes).
if [[ ! -s "$ROOT/assets/characters/man-base-character-rigged.glb" ]]; then
  curl --fail --location --retry 3 --retry-delay 2 https://grab3d.com/dl/man-base-character-rigged/man-base-character-rigged.glb --output "$ROOT/assets/characters/man-base-character-rigged.glb"
fi

copy_models_and_textures() {
  local source="$1"
  local destination="$2"
  find "$source" -maxdepth 1 -type f \( -iname '*.glb' -o -iname '*.gltf' -o -iname '*.bin' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname 'CREDITS.txt' \) -exec cp -f {} "$destination/" \;
}

copy_models_and_textures "$ROOT/assets/characters" "$DEST/Characters"
copy_models_and_textures "$ROOT/assets/external/grab3d-people" "$DEST/People"
copy_models_and_textures "$ROOT/assets/external/vehicles" "$DEST/Vehicles"
copy_models_and_textures "$ROOT/assets/external/buildings" "$DEST/Buildings"
copy_models_and_textures "$ROOT/assets/external/vegetation" "$DEST/Vegetation"
copy_models_and_textures "$ROOT/assets/external/aircraft" "$DEST/Aircraft"
copy_models_and_textures "$ROOT/assets/external/interiors" "$DEST/Interiors"

printf 'Staged offline models and textures into %s\n' "$DEST"
