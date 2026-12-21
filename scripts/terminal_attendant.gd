extends StaticBody3D
class_name TerminalAttendant

@export var npc_name: String = "Daniel"
@export var role: String = "Bus Terminal Attendant"

var conversation_step: int = 0
var idle_clock: float = 0.0
var left_arm_pivot: Node3D
var right_arm_pivot: Node3D

func _ready() -> void:
    name = "TerminalAttendantDaniel"
    _build_appearance()

func _process(delta: float) -> void:
    idle_clock += delta
    if left_arm_pivot != null:
        left_arm_pivot.rotation.x = sin(idle_clock * 1.2) * 0.035
    if right_arm_pivot != null:
        right_arm_pivot.rotation.x = -sin(idle_clock * 1.2 + 0.5) * 0.035

func _build_appearance() -> void:
    var uniform := _material(Color(0.075, 0.22, 0.17), 0.92)
    var uniform_dark := _material(Color(0.035, 0.11, 0.09), 0.9)
    var trousers := _material(Color(0.085, 0.105, 0.13), 0.9)
    var skin := _material(Color(0.34, 0.205, 0.135), 0.88)
    var hair := _material(Color(0.035, 0.028, 0.023), 0.96)
    var shoes := _material(Color(0.035, 0.04, 0.045), 0.72)
    var badge := _material(Color(0.68, 0.57, 0.31), 0.38)
    var eyes := _material(Color(0.91, 0.88, 0.81), 0.5)

    # Tailored uniform with a collar, placket, pockets and a staff badge.
    _capsule_part("Torso", Vector3(0.0, 1.08, 0.0), 0.28, 0.78, uniform)
    _box_part("UniformHem", Vector3(0.0, 0.68, 0.0), Vector3(0.46, 0.11, 0.27), uniform_dark)
    _box_part("UniformPlacket", Vector3(0.0, 1.10, -0.265), Vector3(0.04, 0.48, 0.018), uniform_dark)
    _box_part("LeftCollar", Vector3(-0.07, 1.47, -0.19), Vector3(0.12, 0.09, 0.06), uniform_dark)
    _box_part("RightCollar", Vector3(0.07, 1.47, -0.19), Vector3(0.12, 0.09, 0.06), uniform_dark)
    _box_part("NameBadge", Vector3(0.17, 1.28, -0.285), Vector3(0.10, 0.075, 0.018), badge)
    _box_part("LeftChestPocket", Vector3(-0.17, 1.20, -0.275), Vector3(0.13, 0.16, 0.025), uniform_dark)
    for button_y in [1.32, 1.18, 1.04]:
        _sphere_part("UniformButton", Vector3(0.0, button_y, -0.282), 0.015, badge)

    # Head, close-cropped hair and readable facial features.
    _capsule_part("Neck", Vector3(0.0, 1.53, 0.0), 0.085, 0.18, skin)
    _sphere_part("Head", Vector3(0.0, 1.72, -0.005), 0.19, skin, Vector3(0.9, 1.12, 0.92))
    _sphere_part("HairCap", Vector3(0.0, 1.84, 0.015), 0.19, hair, Vector3(0.96, 0.56, 1.0))
    _box_part("Hairline", Vector3(0.0, 1.81, -0.17), Vector3(0.27, 0.05, 0.035), hair)
    for eye_x in [-0.068, 0.068]:
        _sphere_part("Eye", Vector3(eye_x, 1.75, -0.184), 0.022, eyes, Vector3(1.0, 0.8, 0.5))
        _sphere_part("Pupil", Vector3(eye_x, 1.75, -0.201), 0.011, hair)
        _box_part("Eyebrow", Vector3(eye_x, 1.79, -0.18), Vector3(0.06, 0.012, 0.016), hair)
    _sphere_part("Nose", Vector3(0.0, 1.70, -0.205), 0.03, skin)
    _box_part("Mouth", Vector3(0.0, 1.66, -0.18), Vector3(0.065, 0.01, 0.012), hair)
    for ear_x in [-0.18, 0.18]:
        _sphere_part("Ear", Vector3(ear_x, 1.72, -0.005), 0.045, skin)

    # Separate limb pivots give the attendant a subtle living idle pose.
    left_arm_pivot = _pivot("LeftArm", Vector3(-0.34, 1.39, 0.0))
    right_arm_pivot = _pivot("RightArm", Vector3(0.34, 1.39, 0.0))
    for arm in [left_arm_pivot, right_arm_pivot]:
        _sphere_part_on(arm, "Shoulder", Vector3(0.0, -0.02, 0.0), 0.11, uniform)
        _capsule_part_on(arm, "UpperArm", Vector3(0.0, -0.19, 0.0), 0.09, 0.36, uniform)
        _capsule_part_on(arm, "Forearm", Vector3(0.0, -0.47, -0.01), 0.075, 0.29, skin)
        _sphere_part_on(arm, "Hand", Vector3(0.0, -0.66, -0.015), 0.065, skin)
        _capsule_part_on(arm, "Cuff", Vector3(0.0, -0.34, 0.0), 0.095, 0.22, uniform_dark)

    # Trousers, belt, shoes and polished shoe soles.
    _capsule_part("LeftLeg", Vector3(-0.15, 0.38, 0.0), 0.13, 0.72, trousers)
    _capsule_part("RightLeg", Vector3(0.15, 0.38, 0.0), 0.13, 0.72, trousers)
    _box_part("Belt", Vector3(0.0, 0.70, -0.01), Vector3(0.49, 0.075, 0.29), uniform_dark)
    _box_part("BeltBuckle", Vector3(0.0, 0.70, -0.165), Vector3(0.08, 0.06, 0.025), badge)
    for shoe_x in [-0.15, 0.15]:
        _box_part("Shoe", Vector3(shoe_x, 0.08, -0.06), Vector3(0.23, 0.14, 0.36), shoes)
        _box_part("ShoeSole", Vector3(shoe_x, 0.025, -0.06), Vector3(0.24, 0.045, 0.37), hair)

    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.34
    shape.height = 1.9
    collision.shape = shape
    collision.position.y = 0.95
    add_child(collision)

func _pivot(part_name: String, part_position: Vector3) -> Node3D:
    var pivot := Node3D.new()
    pivot.name = part_name
    pivot.position = part_position
    add_child(pivot)
    return pivot

func _capsule_part(part_name: String, part_position: Vector3, radius: float, height: float, material: Material) -> void:
    _capsule_part_on(self, part_name, part_position, radius, height, material)

func _capsule_part_on(parent: Node3D, part_name: String, part_position: Vector3, radius: float, height: float, material: Material) -> void:
    var mesh_instance := MeshInstance3D.new()
    mesh_instance.name = part_name
    var capsule := CapsuleMesh.new()
    capsule.radius = radius
    capsule.height = height
    mesh_instance.mesh = capsule
    mesh_instance.position = part_position
    mesh_instance.material_override = material
    parent.add_child(mesh_instance)

func _sphere_part(part_name: String, part_position: Vector3, radius: float, material: Material, scale: Vector3 = Vector3.ONE) -> void:
    _sphere_part_on(self, part_name, part_position, radius, material, scale)

func _sphere_part_on(parent: Node3D, part_name: String, part_position: Vector3, radius: float, material: Material, scale: Vector3 = Vector3.ONE) -> void:
    var mesh_instance := MeshInstance3D.new()
    mesh_instance.name = part_name
    var sphere := SphereMesh.new()
    sphere.radius = radius
    sphere.height = radius * 2.0
    mesh_instance.mesh = sphere
    mesh_instance.scale = scale
    mesh_instance.position = part_position
    mesh_instance.material_override = material
    parent.add_child(mesh_instance)

func _box_part(part_name: String, part_position: Vector3, dimensions: Vector3, material: Material) -> void:
    var mesh_instance := MeshInstance3D.new()
    mesh_instance.name = part_name
    var box := BoxMesh.new()
    box.size = dimensions
    mesh_instance.mesh = box
    mesh_instance.position = part_position
    mesh_instance.material_override = material
    add_child(mesh_instance)

func _material(color: Color, roughness: float = 0.9) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = roughness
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
