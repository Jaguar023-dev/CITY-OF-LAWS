extends Node3D
class_name MwangazaVehicleOccupant
## Lightweight visible NPC driver/rider using the same ready-made human library as city citizens.

const Bounds = preload("res://scripts/mesh_bounds_utils.gd")
const HUMAN_MODELS := [
    "res://assets/external/people/casual-man.glb",
    "res://assets/external/people/casual-woman.glb",
    "res://assets/external/people/business-man.glb",
    "res://assets/external/people/business-woman.glb"
]

@export var two_wheeler: bool = false
@export var passenger: bool = false
@export var appearance_seed: int = 0
@export var forward_axis_positive_z: bool = true

var character: Node3D
var helmet: MeshInstance3D

func _ready() -> void:
    var index := posmod(appearance_seed, HUMAN_MODELS.size())
    var packed := load(HUMAN_MODELS[index]) as PackedScene
    if packed == null:
        push_warning("Vehicle occupant model could not be loaded: " + HUMAN_MODELS[index])
        return
    character = packed.instantiate() as Node3D
    if character == null:
        return
    character.name = "NPCVehicleOccupantModel"
    character.rotation.y = 0.0 if forward_axis_positive_z else PI
    var bounds: AABB = Bounds.get_local_bounds(character)
    if bounds.size.y > 0.01:
        var target_height := 1.68 if two_wheeler else 1.48
        var fit := target_height / bounds.size.y
        character.scale *= fit
        character.position.y -= bounds.position.y * fit
    add_child(character)
    if two_wheeler:
        position = Vector3(0.0, 0.12, 0.08 if forward_axis_positive_z else -0.08)
        _add_motorcycle_helmet()
    elif passenger:
        position = Vector3(-0.38, 0.24, 0.55 if forward_axis_positive_z else -0.55)
    else:
        # KENIYAA is right-hand traffic: driver sits on the vehicle's right.
        position = Vector3(0.36, 0.24, 0.38 if forward_axis_positive_z else -0.38)
    for geometry_node in character.find_children("*", "GeometryInstance3D", true, false):
        (geometry_node as GeometryInstance3D).visibility_range_end = 190.0

func _add_motorcycle_helmet() -> void:
    helmet = MeshInstance3D.new()
    helmet.name = "RiderHelmet"
    var helmet_mesh := SphereMesh.new()
    helmet_mesh.radius = 0.16
    helmet_mesh.height = 0.32
    helmet.mesh = helmet_mesh
    helmet.position = Vector3(0.0, 1.43, -0.02)
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.08, 0.12, 0.16) if appearance_seed % 2 == 0 else Color(0.82, 0.16, 0.06)
    material.metallic = 0.24
    material.roughness = 0.28
    helmet.material_override = material
    add_child(helmet)
