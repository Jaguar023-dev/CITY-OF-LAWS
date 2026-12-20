extends StaticBody3D
class_name TerminalAttendant

@export var npc_name: String = "Daniel"
@export var role: String = "Bus Terminal Attendant"

var conversation_step: int = 0

func _ready() -> void:
    name = "TerminalAttendantDaniel"
    _build_appearance()

func _build_appearance() -> void:
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.34
    capsule.height = 1.75
    var visual := MeshInstance3D.new()
    visual.name = "AttendantBody"
    visual.mesh = capsule
    visual.position.y = 0.88
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.12, 0.28, 0.22)
    material.roughness = 0.9
    visual.material_override = material
    add_child(visual)

    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.34
    shape.height = 1.75
    collision.shape = shape
    collision.position.y = 0.88
    add_child(collision)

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
