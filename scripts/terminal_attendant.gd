extends StaticBody3D
class_name TerminalAttendant

@export var npc_name: String = "Daniel"
@export var role: String = "Bus Terminal Attendant"

var conversation_step: int = 0

func _ready() -> void:
    name = "TerminalAttendantDaniel"
    _build_appearance()

func _build_appearance() -> void:
    var uniform := _material(Color(0.12, 0.28, 0.22))
    var trousers := _material(Color(0.10, 0.13, 0.17))
    var skin := _material(Color(0.38, 0.23, 0.15))

    _add_capsule_part("Torso", Vector3(0.0, 1.05, 0.0), 0.30, 0.95, uniform)
    _add_sphere_part("Head", Vector3(0.0, 1.83, 0.0), 0.23, skin)
    _add_capsule_part("LeftArm", Vector3(-0.39, 1.08, 0.0), 0.105, 0.72, uniform)
    _add_capsule_part("RightArm", Vector3(0.39, 1.08, 0.0), 0.105, 0.72, uniform)
    _add_capsule_part("LeftLeg", Vector3(-0.16, 0.39, 0.0), 0.14, 0.78, trousers)
    _add_capsule_part("RightLeg", Vector3(0.16, 0.39, 0.0), 0.14, 0.78, trousers)

    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.34
    shape.height = 1.9
    collision.shape = shape
    collision.position.y = 0.95
    add_child(collision)

func _add_capsule_part(part_name: String, part_position: Vector3, radius: float, height: float, material: Material) -> void:
    var mesh_instance := MeshInstance3D.new()
    mesh_instance.name = part_name
    var capsule := CapsuleMesh.new()
    capsule.radius = radius
    capsule.height = height
    mesh_instance.mesh = capsule
    mesh_instance.position = part_position
    mesh_instance.material_override = material
    add_child(mesh_instance)

func _add_sphere_part(part_name: String, part_position: Vector3, radius: float, material: Material) -> void:
    var mesh_instance := MeshInstance3D.new()
    mesh_instance.name = part_name
    var sphere := SphereMesh.new()
    sphere.radius = radius
    sphere.height = radius * 2.0
    mesh_instance.mesh = sphere
    mesh_instance.position = part_position
    mesh_instance.material_override = material
    add_child(mesh_instance)

func _material(color: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.9
    return material

func interact(_actor: Node) -> void:
    match conversation_step:
        0:
            MissionState.dialogue_requested.emit(npc_name, "Morning, friend. First time in Mwangaza City? You look like you have just arrived.")
            MissionState.update_objective("Talk to Daniel and ask about somewhere affordable to stay.")
        1:
            MissionState.dialogue_requested.emit(npc_name, "There are a few guest houses near Market Street. Try the Sunrise Guest House. Ask for a room before it gets dark.")
            MissionState.update_objective("Find Sunrise Guest House near Market Street.")
        2:
            MissionState.dialogue_requested.emit(npc_name, "Market Street is east of the terminal. Follow the main road and look for the green market sign. Good luck, Jaguar.")
            MissionState.update_objective("Reach Market Street and locate Sunrise Guest House.")
        _:
            MissionState.dialogue_requested.emit(npc_name, "You found your feet in the city. Keep your eyes open, Jaguar. Mwangaza has opportunities, but nothing comes free.")
    conversation_step = mini(conversation_step + 1, 3)
