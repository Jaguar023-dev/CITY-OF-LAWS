extends Node3D
class_name CityWorld

const BLOCK_SPACING: float = 18.0
const ROAD_WIDTH: float = 8.0

var rng := RandomNumberGenerator.new()

func _ready() -> void:
    rng.seed = 20261221
    _build_ground()
    _build_roads()
    _build_city_blocks()
    _build_landmarks()
    _spawn_terminal_attendant()

func _build_ground() -> void:
    var ground := StaticBody3D.new()
    ground.name = "Ground"
    add_child(ground)
    var mesh := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(180.0, 180.0)
    mesh.mesh = plane
    mesh.material_override = _material(Color(0.16, 0.23, 0.18))
    ground.add_child(mesh)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(180.0, 0.4, 180.0)
    collision.shape = shape
    collision.position.y = -0.2
    ground.add_child(collision)

func _build_roads() -> void:
    for i in range(-3, 4):
        _road(Vector3(i * BLOCK_SPACING, 0.02, 0.0), Vector3(ROAD_WIDTH, 0.08, 160.0))
        _road(Vector3(0.0, 0.03, i * BLOCK_SPACING), Vector3(160.0, 0.08, ROAD_WIDTH))

func _road(pos: Vector3, size: Vector3) -> void:
    var road := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = size
    road.mesh = box
    road.position = pos
    road.material_override = _material(Color(0.075, 0.085, 0.095))
    add_child(road)

func _build_city_blocks() -> void:
    for x in range(-3, 4):
        for z in range(-3, 4):
            if abs(x) <= 1 and abs(z) <= 1:
                continue
            for n in range(rng.randi_range(1, 3)):
                var h := rng.randf_range(5.0, 25.0)
                var w := rng.randf_range(5.0, 8.0)
                var d := rng.randf_range(5.0, 8.0)
                var building := StaticBody3D.new()
                building.position = Vector3(x * BLOCK_SPACING + rng.randf_range(-4.0, 4.0), h / 2.0, z * BLOCK_SPACING + rng.randf_range(-4.0, 4.0))
                add_child(building)
                var mesh := MeshInstance3D.new()
                var box := BoxMesh.new()
                box.size = Vector3(w, h, d)
                mesh.mesh = box
                mesh.material_override = _material(Color(rng.randf_range(0.22, 0.48), rng.randf_range(0.25, 0.48), rng.randf_range(0.28, 0.52)))
                building.add_child(mesh)
                var collision := CollisionShape3D.new()
                var shape := BoxShape3D.new()
                shape.size = box.size
                collision.shape = shape
                building.add_child(collision)

func _build_landmarks() -> void:
    _labelled_building("MWANGAZA CENTRAL", Vector3(0.0, 0.0, -18.0), Vector3(13.0, 30.0, 13.0), Color(0.48, 0.52, 0.57))
    _labelled_building("CITY POLICE STATION", Vector3(36.0, 0.0, 18.0), Vector3(12.0, 9.0, 10.0), Color(0.16, 0.25, 0.34))
    _labelled_building("BUS TERMINAL", Vector3(-36.0, 0.0, 18.0), Vector3(16.0, 7.0, 12.0), Color(0.52, 0.38, 0.2))
    _create_welcome_interaction()

func _create_welcome_interaction() -> void:
    var kiosk := StaticBody3D.new()
    kiosk.name = "BusTerminalInformationKiosk"
    kiosk.position = Vector3(-27.0, 1.2, 11.0)
    add_child(kiosk)
    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = Vector3(1.2, 2.4, 0.35)
    mesh.mesh = box
    mesh.material_override = _material(Color(0.08, 0.22, 0.18))
    kiosk.add_child(mesh)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = box.size
    collision.shape = shape
    kiosk.add_child(collision)
    kiosk.set_script(load("res://scripts/interactable.gd"))
    kiosk.set("interaction_title", "Mwangaza City Information Kiosk")
    kiosk.set("interaction_text", "Welcome to Mwangaza City. If you need somewhere to sleep, ask around the bus terminal. The city is big, but everyone starts somewhere.")
    kiosk.set("mission_update", "Ask around the bus terminal for a place to stay.")

func _spawn_terminal_attendant() -> void:
    var attendant_script: Script = load("res://scripts/terminal_attendant.gd")
    var attendant := StaticBody3D.new()
    attendant.set_script(attendant_script)
    attendant.position = Vector3(-30.0, 0.0, 15.0)
    add_child(attendant)

func _labelled_building(label: String, pos: Vector3, size: Vector3, color: Color) -> void:
    var body := StaticBody3D.new()
    body.position = pos + Vector3(0.0, size.y / 2.0, 0.0)
    body.name = label
    add_child(body)
    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = size
    mesh.mesh = box
    mesh.material_override = _material(color)
    body.add_child(mesh)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    collision.shape = shape
    body.add_child(collision)

func _material(color: Color) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = 0.82
    return mat
