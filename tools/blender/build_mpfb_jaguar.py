#!/usr/bin/env python3
"""Build a game-ready Jaguar prototype with MPFB2.

MPFB2 and its CC0 system asset pack are downloaded by CI, not copied into the
proprietary game source. The generated GLB is kept separate until Godot import
and Android runtime tests pass.
"""
import bpy
import importlib
import os
import sys

def arg_value(flag, default):
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    return args[args.index(flag) + 1] if flag in args and args.index(flag) + 1 < len(args) else default

output_path = os.path.abspath(arg_value("--output", "assets/characters/jaguar-mpfb.glb"))
mpfb_src = os.path.abspath(arg_value("--mpfb-src", "third_party/mpfb2/src"))
extension_root = os.path.abspath(arg_value("--extension-root", os.path.expanduser("~/.config/blender/4.2/extensions")))
asset_pack = os.path.abspath(arg_value("--asset-pack", "build/makehuman_system_assets_cc0.zip"))
os.makedirs(os.path.dirname(output_path), exist_ok=True)

if not os.path.isdir(os.path.join(mpfb_src, "mpfb")):
    raise RuntimeError("MPFB2 source package not found: " + mpfb_src)

sys.path.insert(0, extension_root)
package = "bl_ext.user_default.mpfb"
# Let Blender create and register the add-on preferences before MPFB initialises.
if package not in bpy.context.preferences.addons:
    bpy.ops.preferences.addon_enable(module=package)
mpfb = importlib.import_module(package)

HumanService = importlib.import_module(package + ".services.humanservice").HumanService
AssetService = importlib.import_module(package + ".services.assetservice").AssetService
ExportService = importlib.import_module(package + ".services.exportservice").ExportService
ObjectService = importlib.import_module(package + ".services.objectservice").ObjectService
LocationService = importlib.import_module(package + ".services.locationservice").LocationService
HumanObjectProperties = importlib.import_module(package + ".entities.objectproperties").HumanObjectProperties
TargetService = importlib.import_module(package + ".services.targetservice").TargetService

# Install the official CC0 system pack into MPFB's user data directory.
if not os.path.isfile(asset_pack):
    raise RuntimeError("MPFB CC0 system asset pack missing: " + asset_pack)
user_data = LocationService.get_user_data()
ok, error, _fixed, details = AssetService.install_asset_pack_zip(asset_pack, user_data, "INSTALL")
if not ok:
    raise RuntimeError("Could not install MPFB system assets: " + str(error))
AssetService.update_all_asset_lists()

# Create Jaguar as an African male with a game-engine-friendly Mixamo skeleton.
human = HumanService.create_human()
HumanObjectProperties.set_value("african", 1.0, entity_reference=human)
HumanObjectProperties.set_value("asian", 0.0, entity_reference=human)
HumanObjectProperties.set_value("caucasian", 0.0, entity_reference=human)
HumanObjectProperties.set_value("gender", 0.0, entity_reference=human)
TargetService.reapply_macro_details(human)

skin_path = AssetService.find_asset_absolute_path("young_african_male.mhmat", asset_subdir="skins")
if not skin_path:
    african_skins = [
        str(path) for path in AssetService.list_mhmat_assets("skins")
        if "african" in path.name.lower()
    ]
    skin_path = african_skins[0] if african_skins else None
if not skin_path:
    raise RuntimeError("CC0 African male skin was not found after pack installation")
HumanService.set_character_skin(skin_path, human, skin_type="GAMEENGINE")

# Add real eyes, brows, lashes, teeth, hair and clothing; never substitute primitives.
def find_asset(subdir, preferred_names):
    for filename in preferred_names:
        path = AssetService.find_asset_absolute_path(filename, asset_subdir=subdir)
        if path:
            return path
    available = AssetService.list_mhclo_assets(subdir)
    return str(available[0]) if available else None

assets = [
    ("eyes", ["low-poly/low-poly.mhclo", "low-poly.mhclo"], "Eyes"),
    ("eyebrows", ["eyebrow001.mhclo"], "Eyebrows"),
    ("eyelashes", ["eyelashes01.mhclo"], "Eyelashes"),
    ("teeth", ["teeth_base.mhclo"], "Teeth"),
    ("hair", ["long01.mhclo", "short01.mhclo"], "Hair"),
    ("clothes", ["male_casualsuit01.mhclo", "female_casualsuit01.mhclo"], "Clothes"),
]
for subdir, preferred_names, asset_type in assets:
    path = find_asset(subdir, preferred_names)
    if path is None:
        raise RuntimeError("Required MPFB asset category is missing: " + subdir)
    HumanService.add_mhclo_asset(path, human, asset_type=asset_type, material_type="GAMEENGINE")

HumanService.add_builtin_rig(human, "mixamo")

# Stage a clean export copy, bake modifiers, and remove MPFB-only helper geometry.
export_root = ExportService.create_character_copy(human, name_suffix="_city_of_laws")
export_mesh = ObjectService.find_object_of_type_amongst_nearest_relatives(export_root, "Basemesh")
if export_mesh is None:
    raise RuntimeError("MPFB export copy did not contain a basemesh")
ExportService.bake_modifiers_remove_helpers(
    export_mesh, bake_masks=True, bake_subdiv=True, remove_helpers=True, also_proxy=True
)

# Select the complete exported hierarchy for a self-contained GLB.
bpy.ops.object.select_all(action="DESELECT")
def select_tree(node):
    node.select_set(True)
    for child in node.children:
        select_tree(child)
select_tree(export_root)
bpy.context.view_layer.objects.active = export_root

bpy.ops.export_scene.gltf(
    filepath=output_path,
    export_format="GLB",
    use_selection=True,
    export_apply=True,
    export_animations=False,
)
if not os.path.isfile(output_path) or os.path.getsize(output_path) < 100_000:
    raise RuntimeError("MPFB Jaguar export is missing or unexpectedly small")
print("MPFB_JAGUAR_EXPORT_OK", output_path, os.path.getsize(output_path))
