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
    _build_street_furniture()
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
        var road_x := i * BLOCK_SPACING
        var road_z := i * BLOCK_SPACING
        _road(Vector3(road_x, 0.02, 0.0), Vector3(ROAD_WIDTH, 0.08, 160.0))
        _road(Vector3(0.0, 0.03, road_z), Vector3(160.0, 0.08, ROAD_WIDTH))
        _road(Vector3(road_x - ROAD_WIDTH * 0.5 - 1.0, 0.045, 0.0), Vector3(2.0, 0.12, 160.0), Color(0.39, 0.39, 0.36))
        _road(Vector3(road_x + ROAD_WIDTH * 0.5 + 1.0, 0.045, 0.0), Vector3(2.0, 0.12, 160.0), Color(0.39, 0.39, 0.36))
        _road(Vector3(0.0, 0.05, road_z - ROAD_WIDTH * 0.5 - 1.0), Vector3(160.0, 0.12, 2.0), Color(0.39, 0.39, 0.36))
        _road(Vector3(0.0, 0.05, road_z + ROAD_WIDTH * 0.5 + 1.0), Vector3(160.0, 0.12, 2.0), Color(0.39, 0.39, 0.36))
    # Broken centre lines make the road network legible from street level.
    for lane in range(-3, 4):
        for segment in range(-7, 8):
            var mark_z := segment * 10.0
            _road(Vector3(lane * BLOCK_SPACING, 0.075, mark_z), Vector3(0.16, 0.025, 4.2), Color(0.82, 0.78, 0.60))
            var mark_x := segment * 10.0
            _road(Vector3(mark_x, 0.075, lane * BLOCK_SPACING), Vector3(4.2, 0.025, 0.16), Color(0.82, 0.78, 0.60))

func _road(pos: Vector3, size: Vector3, color: Color = Color(0.075, 0.085, 0.095)) -> void:
    var road := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = size
    road.mesh = box
    road.position = pos
    road.material_override = _material(color)
    add_child(road)

func _build_city_blocks() -> void:
    for x in range(-3, 3):
        for z in range(-3, 3):
            # Keep dedicated plots clear for the central tower, civic buildings,
            # bus terminal and Sunrise Guest House.
            if (x == 0 and z == -1) or (x == 1 and z == 1) or (x == -2 and z == 1) or (x == 2 and z == 2):
                continue
            for n in range(rng.randi_range(1, 3)):
                var h := rng.randf_range(5.0, 25.0)
                var w := rng.randf_range(5.0, 8.0)
                var d := rng.randf_range(5.0, 8.0)
                var building := StaticBody3D.new()
                building.position = Vector3(x * BLOCK_SPACING + BLOCK_SPACING * 0.5 + rng.randf_range(-2.0, 2.0), h / 2.0, z * BLOCK_SPACING + BLOCK_SPACING * 0.5 + rng.randf_range(-2.0, 2.0))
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
                _decorate_building(building, Vector3(w, h, d))

func _decorate_building(building: StaticBody3D, dimensions: Vector3) -> void:
    var width := dimensions.x
    var height := dimensions.y
    var depth := dimensions.z
    var floor_count := clampi(int(height / 3.2), 1, 7)
    var columns := clampi(int(width / 2.0), 2, 4)
    var glass := _material(Color(0.12, 0.23, 0.29))
    glass.metallic = 0.18
    glass.roughness = 0.28
    var frame := _material(Color(0.70, 0.66, 0.56))
    var dark := _material(Color(0.12, 0.14, 0.15))
    # Recessed-looking windows on the street-facing and side elevations.
    for floor_index in range(floor_count):
        var y := -height * 0.5 + 1.65 + floor_index * 3.0
        if y > height * 0.5 - 0.55:
            continue
        for column in range(columns):
            var x := -width * 0.5 + (column + 0.5) * width / columns
            _add_facade_panel(building, Vector3(x, y, -depth * 0.5 - 0.045), Vector3(0.92, 1.15, 0.055), glass)
            _add_facade_panel(building, Vector3(x, y, depth * 0.5 + 0.045), Vector3(0.92, 1.15, 0.055), glass)
        for side_index in range(2):
            var side_x := -width * 0.5 - 0.045 if side_index == 0 else width * 0.5 + 0.045
            for column in range(2):
                var z := -depth * 0.5 + (column + 0.5) * depth / 2.0
                var side_window := MeshInstance3D.new()
                var side_mesh := BoxMesh.new()
                side_mesh.size = Vector3(0.055, 1.05, 0.82)
                side_window.mesh = side_mesh
                side_window.position = Vector3(side_x, y, z)
                side_window.material_override = glass
                building.add_child(side_window)
                _add_facade_panel(building, Vector3(side_x * 1.015, y, z), Vector3(0.025, 1.17, 0.94), frame)
    # Shopfront, door and canopy at street level.
    var storefront := MeshInstance3D.new()
    var storefront_mesh := BoxMesh.new()
    storefront_mesh.size = Vector3(minf(width * 0.72, 4.2), 1.8, 0.07)
    storefront.mesh = storefront_mesh
    storefront.position = Vector3(0.0, -height * 0.5 + 1.05, -depth * 0.5 - 0.06)
    storefront.material_override = glass
    building.add_child(storefront)
    var entrance := MeshInstance3D.new()
    var entrance_mesh := BoxMesh.new()
    entrance_mesh.size = Vector3(0.82, 1.85, 0.09)
    entrance.mesh = entrance_mesh
    entrance.position = Vector3(width * 0.28, -height * 0.5 + 0.95, -depth * 0.5 - 0.11)
    entrance.material_override = dark
    building.add_child(entrance)
    if width > 6.0:
        var canopy := MeshInstance3D.new()
        var canopy_mesh := BoxMesh.new()
        canopy_mesh.size = Vector3(minf(width * 0.82, 5.4), 0.16, 1.0)
        canopy.mesh = canopy_mesh
        canopy.position = Vector3(0.0, -height * 0.5 + 2.0, -depth * 0.5 - 0.45)
        canopy.material_override = _material(Color(0.12, 0.29, 0.23))
        building.add_child(canopy)
    # A simple parapet and rooftop service unit break up flat roof silhouettes.
    _add_facade_panel(building, Vector3(0.0, height * 0.5 + 0.22, -depth * 0.5), Vector3(width, 0.42, 0.22), frame)
    if height > 9.0:
        var rooftop_unit := MeshInstance3D.new()
        var unit_mesh := BoxMesh.new()
        unit_mesh.size = Vector3(1.3, 0.85, 1.0)
        rooftop_unit.mesh = unit_mesh
        rooftop_unit.position = Vector3(width * 0.22, height * 0.5 + 0.55, depth * 0.18)
        rooftop_unit.material_override = dark
        building.add_child(rooftop_unit)

func _add_facade_panel(parent: Node3D, panel_position: Vector3, panel_size: Vector3, material: Material) -> void:
    var panel := MeshInstance3D.new()
    var panel_mesh := BoxMesh.new()
    panel_mesh.size = panel_size
    panel.mesh = panel_mesh
    panel.position = panel_position
    panel.material_override = material
    parent.add_child(panel)

func _build_street_furniture() -> void:
    for index in range(-3, 4):
        for offset in [-1, 1]:
            var lamp_x := index * BLOCK_SPACING + offset * 6.0
            var lamp_z := -72.0
            _build_street_lamp(Vector3(lamp_x, 0.0, lamp_z))
            _build_street_lamp(Vector3(lamp_x, 0.0, 72.0))
        for offset in [-1, 1]:
            var tree_x := index * BLOCK_SPACING + offset * 6.5
            _build_tree(Vector3(tree_x, 0.0, -52.0))
            _build_tree(Vector3(tree_x, 0.0, 52.0))

func _build_street_lamp(position: Vector3) -> void:
    var pole := MeshInstance3D.new()
    var pole_mesh := CylinderMesh.new()
    pole_mesh.top_radius = 0.055
    pole_mesh.bottom_radius = 0.085
    pole_mesh.height = 5.2
    pole.mesh = pole_mesh
    pole.position = position + Vector3(0.0, 2.6, 0.0)
    pole.material_override = _material(Color(0.16, 0.18, 0.18), 0.48)
    add_child(pole)
    var arm := MeshInstance3D.new()
    var arm_mesh := BoxMesh.new()
    arm_mesh.size = Vector3(0.85, 0.07, 0.07)
    arm.mesh = arm_mesh
    arm.position = position + Vector3(0.35, 5.05, 0.0)
    arm.material_override = pole.material_override
    add_child(arm)
    var lamp := MeshInstance3D.new()
    var lamp_mesh := BoxMesh.new()
    lamp_mesh.size = Vector3(0.42, 0.16, 0.28)
    lamp.mesh = lamp_mesh
    lamp.position = position + Vector3(0.72, 4.98, 0.0)
    lamp.material_override = _material(Color(0.95, 0.78, 0.43))
    add_child(lamp)

func _build_tree(position: Vector3) -> void:
    var trunk := MeshInstance3D.new()
    var trunk_mesh := CylinderMesh.new()
    trunk_mesh.top_radius = 0.16
    trunk_mesh.bottom_radius = 0.24
    trunk_mesh.height = 2.2
    trunk.mesh = trunk_mesh
    trunk.position = position + Vector3(0.0, 1.1, 0.0)
    trunk.material_override = _material(Color(0.25, 0.16, 0.10))
    add_child(trunk)
    var crown := MeshInstance3D.new()
    var crown_mesh := SphereMesh.new()
    crown_mesh.radius = 1.25
    crown_mesh.height = 2.2
    crown.mesh = crown_mesh
    crown.position = position + Vector3(0.0, 2.65, 0.0)
    crown.material_override = _material(Color(0.13, 0.29, 0.16))
    add_child(crown)

func _build_landmarks() -> void:
    _labelled_building("MWANGAZA CENTRAL", Vector3(9.0, 0.0, -9.0), Vector3(13.0, 30.0, 13.0), Color(0.48, 0.52, 0.57))
    _labelled_building("CITY POLICE STATION", Vector3(27.0, 0.0, 27.0), Vector3(12.0, 9.0, 10.0), Color(0.16, 0.25, 0.34))
    _labelled_building("BUS TERMINAL", Vector3(-27.0, 0.0, 27.0), Vector3(16.0, 7.0, 12.0), Color(0.52, 0.38, 0.2))
    _create_welcome_interaction()

func _create_welcome_interaction() -> void:
    var kiosk := StaticBody3D.new()
    kiosk.name = "BusTerminalInformationKiosk"
    kiosk.position = Vector3(-27.0, 1.2, 20.0)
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
    attendant.position = Vector3(-30.0, 0.0, 20.0)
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
    _decorate_building(body, size)
    var sign := Label3D.new()
    sign.text = label
    sign.position = Vector3(0.0, size.y * 0.5 + 0.8, -size.z * 0.5 - 0.12)
    sign.font_size = 32
    sign.pixel_size = 0.009
    sign.modulate = Color(0.96, 0.90, 0.72)
    body.add_child(sign)

func _material(color: Color, roughness: float = 0.82) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = roughness
    return mat

func _build_sunrise_guest_house() -> void:
    var exterior := StaticBody3D.new()
    exterior.name = "SunriseGuestHouse"
    exterior.position = Vector3(45.0, 0.0, 45.0)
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

    var entrance := _make_door("GuestHouseEntrance", Vector3(45.0, 1.1, 38.9), Vector3(1.8, 2.2, 0.25))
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
    var room_light := OmniLight3D.new()
    room_light.name = "GuestHouseCeilingLight"
    room_light.position = Vector3(0.0, 3.65, 0.0)
    room_light.light_color = Color(1.0, 0.84, 0.64)
    room_light.light_energy = 1.35
    room_light.omni_range = 11.0
    room.add_child(room_light)

    var exit_door := _make_door("GuestHouseExit", Vector3(240.0, 1.1, -5.65), Vector3(1.8, 2.2, 0.25))
    exit_door.set("destination", Vector3(45.0, 1.0, 42.0))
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
