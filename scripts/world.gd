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
    _build_sunrise_guest_house()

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

func _build_sunrise_guest_house() -> void:
    var exterior := StaticBody3D.new()
    exterior.name = "SunriseGuestHouse"
    exterior.position = Vector3(63.0, 0.0, 63.0)
    add_child(exterior)
    _add_box_mesh(exterior, "GuestHouseBuilding", Vector3(0.0, 3.0, 0.0), Vector3(14.0, 6.0, 12.0), Color(0.72, 0.61, 0.43), true)
    _add_box_mesh(exterior, "FrontAwning", Vector3(0.0, 4.1, -6.3), Vector3(5.0, 0.25, 1.4), Color(0.12, 0.30, 0.22), false)
    _add_box_mesh(exterior, "SignBoard", Vector3(0.0, 5.0, -6.15), Vector3(5.4, 0.8, 0.18), Color(0.08, 0.20, 0.15), false)
    var sign_text := Label3D.new()
    sign_text.text = "SUNRISE GUEST HOUSE"
    sign_text.position = Vector3(0.0, 5.0, -6.27)
    sign_text.font_size = 48
    sign_text.pixel_size = 0.008
    sign_text.modulate = Color(0.95, 0.88, 0.65)
    exterior.add_child(sign_text)

    var entrance := _make_door("GuestHouseEntrance", Vector3(63.0, 1.1, 56.9), Vector3(1.8, 2.2, 0.25))
    entrance.set("destination", Vector3(240.0, 1.0, -1.0))
    entrance.set("arrival_message", "Welcome to Sunrise Guest House. Your temporary room is ready. Use the exit door to return to Market Street.")
    entrance.set("mission_objective", "You have found temporary accommodation. Explore Mwangaza City and look for your first job.")
    add_child(entrance)

    _build_guest_house_interior()

func _build_guest_house_interior() -> void:
    var room := Node3D.new()
    room.name = "SunriseGuestHouseInterior"
    room.position = Vector3(240.0, 0.0, 0.0)
    add_child(room)

    _add_box_mesh(room, "RoomFloor", Vector3(0.0, -0.2, 0.0), Vector3(12.0, 0.4, 12.0), Color(0.48, 0.39, 0.29), true)
    _add_box_mesh(room, "BackWall", Vector3(0.0, 2.0, 5.9), Vector3(12.0, 4.0, 0.2), Color(0.78, 0.72, 0.60), true)
    _add_box_mesh(room, "LeftWall", Vector3(-5.9, 2.0, 0.0), Vector3(0.2, 4.0, 12.0), Color(0.78, 0.72, 0.60), true)
    _add_box_mesh(room, "RightWall", Vector3(5.9, 2.0, 0.0), Vector3(0.2, 4.0, 12.0), Color(0.78, 0.72, 0.60), true)
    _add_box_mesh(room, "Ceiling", Vector3(0.0, 4.1, 0.0), Vector3(12.0, 0.2, 12.0), Color(0.68, 0.62, 0.52), false)

    _add_box_mesh(room, "BedFrame", Vector3(-2.7, 0.35, 1.8), Vector3(2.8, 0.45, 4.0), Color(0.25, 0.16, 0.10), false)
    _add_box_mesh(room, "Mattress", Vector3(-2.7, 0.68, 1.8), Vector3(2.65, 0.25, 3.8), Color(0.83, 0.81, 0.73), false)
    _add_box_mesh(room, "Pillow", Vector3(-2.7, 0.86, 3.1), Vector3(1.25, 0.18, 0.65), Color(0.92, 0.90, 0.84), false)
    _add_box_mesh(room, "BedsideTable", Vector3(-4.4, 0.55, -1.1), Vector3(1.0, 1.1, 0.9), Color(0.30, 0.20, 0.12), false)
    _add_box_mesh(room, "Wardrobe", Vector3(4.4, 1.3, 3.7), Vector3(1.8, 2.6, 1.1), Color(0.31, 0.22, 0.15), false)
    _add_box_mesh(room, "SmallDesk", Vector3(3.8, 0.65, -2.0), Vector3(2.6, 1.3, 1.0), Color(0.35, 0.25, 0.17), false)
    _add_box_mesh(room, "Window", Vector3(0.0, 2.4, 5.78), Vector3(2.5, 1.5, 0.05), Color(0.22, 0.42, 0.55), false)

    var exit_door := _make_door("GuestHouseExit", Vector3(240.0, 1.1, -5.65), Vector3(1.8, 2.2, 0.25))
    exit_door.set("destination", Vector3(63.0, 1.0, 60.0))
    exit_door.set("arrival_message", "You step back outside onto Market Street.")
    exit_door.set("mission_objective", "Explore Mwangaza City and look for your first job.")
    add_child(exit_door)

func _make_door(door_name: String, door_position: Vector3, dimensions: Vector3) -> StaticBody3D:
    var door := StaticBody3D.new()
    door.name = door_name
    door.position = door_position
    door.set_script(load("res://scripts/guest_house_door.gd"))
    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = dimensions
    mesh.mesh = box
    mesh.material_override = _material(Color(0.24, 0.15, 0.09))
    door.add_child(mesh)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = dimensions
    collision.shape = shape
    door.add_child(collision)
    return door

func _add_box_mesh(parent: Node3D, part_name: String, part_position: Vector3, dimensions: Vector3, color: Color, with_collision: bool) -> void:
    var part: Node3D
    if with_collision:
        part = StaticBody3D.new()
    else:
        part = Node3D.new()
    part.name = part_name
    part.position = part_position
    parent.add_child(part)

    var mesh_instance := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = dimensions
    mesh_instance.mesh = box
    mesh_instance.material_override = _material(color)
    part.add_child(mesh_instance)

    if with_collision:
        var collision := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = dimensions
        collision.shape = shape
        part.add_child(collision)
