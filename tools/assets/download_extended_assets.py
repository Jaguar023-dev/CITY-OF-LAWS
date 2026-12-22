#!/usr/bin/env python3
"""Download pinned, licence-checked CC0 GLB libraries for CITY OF LAWS.

All files are stored locally for offline play. This script never fetches assets at runtime.
"""
from __future__ import annotations
import json
import re
import sys
import time
import urllib.request
from pathlib import Path

ROOT = Path("assets/external")
PACK_ROOT = ROOT / "packs"
PACKS = [
    ("airport-terminal-and-ground-operations", "all"),
    ("bedroom-and-living-room-furniture", "all"),
    ("fitted-kitchen-and-bathroom-builder", "all"),
    ("restaurant-kitchen-and-dining", "all"),
    ("stylized-trees-and-rocks-kit", "all"),
    ("aircraft-fleet-and-airfield", "aircraft"),
    ("battle-royale-town-and-airfield", "all"),
    ("fps-weapon-set-and-firing-range", "all"),
    ("armoured-column-and-field-camp", "all"),
    ("rural-scavenging-settlements", "all"),
    ("voxel-city-districts", "all"),
    ("japanese-school-and-city-street", "all"),
    ("office-lobby-and-facilities", "all"),
    ("cold-war-missile-silo-and-command-bunker", "all"),
]
AIRCRAFT_RE = re.compile(
    r"airliner|aircraft|airplane|aeroplane|plane|jet|regional|commuter|business.jet|narrow.body|freighter|"
    r"helicopter|rotorcraft|glider|sailplane|pushback|tug|fuel|baggage|stairs|runway|taxiway|apron|"
    r"windsock|threshold|hangar|control.tower|airfield|ground.power",
    re.I,
)

def fetch(url: str, destination: Path) -> None:
    destination.parent.mkdir(parents=True, exist_ok=True)
    request = urllib.request.Request(url, headers={"User-Agent": "CITY-OF-LAWS-asset-builder/1.0"})
    last_error = None
    for attempt in range(4):
        try:
            with urllib.request.urlopen(request, timeout=90) as response:
                data = response.read()
            if len(data) < 128 or not data.startswith(b"glTF"):
                raise ValueError(f"Not a valid binary glTF file: {url} ({len(data)} bytes)")
            destination.write_bytes(data)
            return
        except Exception as exc:
            last_error = exc
            if attempt < 3:
                time.sleep(2 ** attempt)
    raise RuntimeError(f"Download failed: {url}: {last_error}")

def main() -> None:
    inventory = []
    for slug, mode in PACKS:
        api = f"https://3dassets.dev/api/v1/packs/{slug}"
        request = urllib.request.Request(api, headers={"User-Agent": "CITY-OF-LAWS-asset-builder/1.0"})
        with urllib.request.urlopen(request, timeout=60) as response:
            payload = json.loads(response.read().decode("utf-8"))
        data = payload.get("data", {})
        pack_license = (data.get("licenseLabel") or "").lower()
        if "cc0" not in pack_license:
            raise RuntimeError(f"Pack licence is not explicitly CC0: {slug} ({pack_license})")
        folder = PACK_ROOT / slug
        assets = data.get("assets", [])
        downloaded = 0
        for asset in assets:
            if asset.get("status") != "published":
                continue
            license_slug = (asset.get("license") or {}).get("slug", "")
            if license_slug != "cc0-1.0":
                continue
            title = asset.get("title", "")
            if mode == "aircraft" and not AIRCRAFT_RE.search(title):
                continue
            url = asset.get("cdnUrl", "")
            if not url.endswith(".glb"):
                continue
            name = re.sub(r"[^a-z0-9]+", "-", asset.get("slug", title).lower()).strip("-")
            path = folder / f"{name}.glb"
            fetch(url, path)
            inventory.append({
                "pack": slug, "title": title, "file": str(path),
                "url": url, "license": "CC0 1.0 Universal",
                "triangles": (asset.get("stats") or {}).get("triangles"),
            })
            downloaded += 1
        starter = data.get("starterScene") or {}
        starter_url = starter.get("cdnUrl", "")
        if starter_url.endswith(".glb"):
            path = folder / "starter-scene.glb"
            fetch(starter_url, path)
            inventory.append({
                "pack": slug, "title": starter.get("title", "Starter scene"),
                "file": str(path), "url": starter_url,
                "license": "CC0 1.0 Universal",
                "triangles": (starter.get("stats") or {}).get("triangles"),
            })
        if downloaded == 0:
            raise RuntimeError(f"No published CC0 GLBs downloaded from {slug}")
        print(f"{slug}: downloaded {downloaded} individual CC0 models")
    (PACK_ROOT / "ASSET_INVENTORY.json").write_text(
        json.dumps(inventory, indent=2), encoding="utf-8"
    )
    print(f"Validated and downloaded {len(inventory)} CC0 GLB files.")

if __name__ == "__main__":
    try:
        main()
    except Exception as error:
        print(f"ASSET DOWNLOAD ERROR: {error}", file=sys.stderr)
        raise
