extends Node3D
class_name WorldRegionChunk
## A lightweight streamed district cell. The world layout supplies all positions.

const Layout = preload("res://scripts/mwangaza_world_layout.gd")
var district_data: Dictionary = {}
var instantiated_asset_paths: Array[String] = []
var failed_asset_paths: Array[String] = []

func configure(data: Dictionary) -> void:
    district_data = data.duplicate(true)
    name = "District_" + str(district_data.get("id", "Unknown"))

func _ready() -> void:
    add_to_group("world_district_chunks")
    _build_ground_patch()
    _build_local_roads()
    _build_district_assets()
    _build_landscape_features()
    if district_data.get("kind", "") == "military":
        _build_secure_compound()
    _build_district_sign()

func _build_ground_patch() -> void:
    var ground := MeshInstance3D.new()
    ground.name = "DistrictGround"
    var plane := PlaneMesh.new()
    plane.size = Vector2(Layout.CHUNK_SIZE, Layout.CHUNK_SIZE)
    ground.mesh = plane
    var material := StandardMaterial3D.new()
    material.albedo_color = district_data.get("ground", Color(0.34,0.36,0.32))
    material.roughness = 0.96
    ground.material_override = material
    ground.position.y = 0.012
    add_child(ground)

func _build_local_roads() -> void:
    var road_width := Layout.PRIMARY_ROAD_WIDTH
    if district_data.get("kind", "") in ["rural", "outskirts", "informal"]:
        road_width = 10.0
    _road(Vector3(0.0,0.055,0.0), Vector3(road_width,0.16,Layout.CHUNK_SIZE), Color(0.075,0.085,0.092))
    _road(Vector3(0.0,0.055,0.0), Vector3(Layout.CHUNK_SIZE,0.16,road_width), Color(0.075,0.085,0.092))
    for offset in Layout.LOCAL_STREET_OFFSETS:
        _road(Vector3(offset,0.045,0.0), Vector3(Layout.LOCAL_ROAD_WIDTH,0.14,Layout.CHUNK_SIZE), Color(0.095,0.105,0.108))
        _road(Vector3(0.0,0.045,offset), Vector3(Layout.CHUNK_SIZE,0.14,Layout.LOCAL_ROAD_WIDTH), Color(0.095,0.105,0.108))
    for side in [-1.0, 1.0]:
        _road_visual(Vector3(side * (road_width * 0.5 + 2.0),0.07,0.0), Vector3(2.6,0.12,Layout.CHUNK_SIZE), Color(0.42,0.42,0.38))
        _road_visual(Vector3(0.0,0.07,side * (road_width * 0.5 + 2.0)), Vector3(Layout.CHUNK_SIZE,0.12,2.6), Color(0.42,0.42,0.38))
    # Corridor segments come from the same master registry used by the future map.
    _build_major_corridors()
    # Batch dashed markings into two MultiMeshes to keep mobile draw calls low.
    var vertical_markings := MultiMeshInstance3D.new()
    var vertical_batch := MultiMesh.new()
    vertical_batch.transform_format = MultiMesh.TRANSFORM_3D
    var vertical_dash := BoxMesh.new()
    vertical_dash.size = Vector3(0.18,0.025,4.8)
    vertical_batch.mesh = vertical_dash
    vertical_batch.instance_count = 10
    var horizontal_markings := MultiMeshInstance3D.new()
    var horizontal_batch := MultiMesh.new()
    horizontal_batch.transform_format = MultiMesh.TRANSFORM_3D
    var horizontal_dash := BoxMesh.new()
    horizontal_dash.size = Vector3(4.8,0.025,0.18)
    horizontal_batch.mesh = horizontal_dash
    horizontal_batch.instance_count = 10
    for segment in range(10):
        var offset := -144.0 + float(segment) * 32.0
        vertical_batch.set_instance_transform(segment, Transform3D(Basis(),Vector3(0.0,0.145,offset)))
        horizontal_batch.set_instance_transform(segment, Transform3D(Basis(),Vector3(offset,0.145,0.0)))
    vertical_markings.multimesh = vertical_batch
    vertical_markings.material_override = _material(Color(0.86,0.78,0.54))
    horizontal_markings.multimesh = horizontal_batch
    horizontal_markings.material_override = _material(Color(0.86,0.78,0.54))
    add_child(vertical_markings)
    add_child(horizontal_markings)

func _build_major_corridors() -> void:
    var half := Layout.CHUNK_SIZE * 0.5
    var min_x := global_position.x - half
    var max_x := global_position.x + half
    var min_z := global_position.z - half
    var max_z := global_position.z + half
    for corridor in Layout.get_road_corridors():
        var from: Vector3 = corridor["from"]
        var to: Vector3 = corridor["to"]
        var width := float(corridor.get("width", Layout.LOCAL_ROAD_WIDTH))
        if is_equal_approx(from.x, to.x):
            var corridor_x := from.x
            if corridor_x < min_x - 0.001 or corridor_x > max_x + 0.001:
                continue
            var start_z := maxf(min_z, minf(from.z, to.z))
            var end_z := minf(max_z, maxf(from.z, to.z))
            if end_z - start_z <= 1.0:
                continue
            var local_x := corridor_x - global_position.x
            if absf(local_x) < 0.01:
                continue
            _road(Vector3(local_x,0.055,(start_z + end_z) * 0.5 - global_position.z), Vector3(width,0.16,end_z - start_z), Color(0.065,0.075,0.082))
        elif is_equal_approx(from.z, to.z):
            var corridor_z := from.z
            if corridor_z < min_z - 0.001 or corridor_z > max_z + 0.001:
                continue
            var start_x := maxf(min_x, minf(from.x, to.x))
            var end_x := minf(max_x, maxf(from.x, to.x))
            if end_x - start_x <= 1.0:
                continue
            var local_z := corridor_z - global_position.z
            if absf(local_z) < 0.01:
                continue
            _road(Vector3((start_x + end_x) * 0.5 - global_position.x,0.055,local_z), Vector3(end_x - start_x,0.16,width), Color(0.065,0.075,0.082))

func _road(position_value: Vector3, dimensions: Vector3, color: Color) -> void:
    var body := StaticBody3D.new()
    body.name = "DistrictRoadCollision"
    body.position = position_value
    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = dimensions
    mesh.mesh = box
    mesh.material_override = _material(color)
    body.add_child(mesh)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = dimensions
    collision.shape = shape
    body.add_child(collision)
    add_child(body)

func _road_visual(position_value: Vector3, dimensions: Vector3, color: Color) -> void:
    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = dimensions
    mesh.mesh = box
    mesh.position = position_value
    mesh.material_override = _material(color)
    add_child(mesh)

func _material(color: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.9
    return material

func _build_district_assets() -> void:
    var buildings: Array = district_data.get("buildings", [])
    for item in buildings:
        _place_building(
            str(item.get("path", "")),
            str(item.get("name", "DistrictBuilding")),
            item.get("position", Vector3.ZERO),
            float(item.get("height", 12.0))
        )
    var props: Array = district_data.get("props", [])
    for item in props:
        _place_prop(
            str(item.get("path", "")),
            str(item.get("name", "DistrictProp")),
            item.get("position", Vector3.ZERO),
            float(item.get("scale", 1.0)),
            float(item.get("yaw", 0.0))
        )

func _place_building(path: String, label: String, local_position: Vector3, target_height: float) -> void:
    if not ResourceLoader.exists(path):
        failed_asset_paths.append(path)
        push_warning("District asset missing: " + path)
        return
    var packed := load(path) as PackedScene
    if packed == null:
        failed_asset_paths.append(path)
        push_warning("District asset did not import as a PackedScene: " + path)
        return
    var model_root := packed.instantiate() as Node3D
    if model_root == null:
        failed_asset_paths.append(path)
        push_warning("District asset root is not Node3D: " + path)
        return
    var bounds := AABB()
    var found := false
    var mesh_nodes: Array[MeshInstance3D] = []
    if model_root is MeshInstance3D:
        mesh_nodes.append(model_root as MeshInstance3D)
    for child in model_root.find_children("*", "MeshInstance3D", true, false):
        mesh_nodes.append(child as MeshInstance3D)
    for mesh_instance in mesh_nodes:
        # Some imported glTF scenes contain empty MeshInstance3D nodes; ignore them.
        if mesh_instance.mesh == null:
            continue
        var mesh_bounds := mesh_instance.get_aabb()
        # Build the child-to-root transform from local transforms. to_global()
        # is invalid before this instantiated model has entered the scene tree.
        var transform_to_root := Transform3D()
        if mesh_instance != model_root:
            transform_to_root = mesh_instance.transform
            var ancestor: Node = mesh_instance.get_parent()
            while ancestor != null and ancestor != model_root:
                if ancestor is Node3D:
                    transform_to_root = (ancestor as Node3D).transform * transform_to_root
                ancestor = ancestor.get_parent()
        for corner_index in range(8):
            var point: Vector3 = transform_to_root * mesh_bounds.get_endpoint(corner_index)
            if not found:
                bounds = AABB(point, Vector3.ZERO)
                found = true
            else:
                bounds = bounds.expand(point)
    if not found or bounds.size.y <= 0.01:
        failed_asset_paths.append(path)
        push_warning("District building has no measurable mesh bounds: " + path)
        model_root.queue_free()
        return
    var footprint := maxf(bounds.size.x, bounds.size.z)
    var scale_factor := minf(target_height / bounds.size.y, 58.0 / maxf(footprint, 0.01))
    model_root.name = label.replace(" ", "")
    model_root.scale = Vector3.ONE * scale_factor
    model_root.position = local_position + Vector3(
        -(bounds.position.x + bounds.size.x * 0.5) * scale_factor,
        -bounds.position.y * scale_factor,
        -(bounds.position.z + bounds.size.z * 0.5) * scale_factor
    )
    add_child(model_root)
    instantiated_asset_paths.append(path)
    _apply_visibility_range(model_root, 520.0)

    # A single measured box collider is cheaper than per-triangle imported mesh collision.
    var collider := StaticBody3D.new()
    collider.name = label.replace(" ", "") + "Collision"
    collider.position = local_position + Vector3(0.0, bounds.size.y * scale_factor * 0.5, 0.0)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(
        maxf(2.5, bounds.size.x * scale_factor * 0.88),
        maxf(2.0, bounds.size.y * scale_factor * 0.92),
        maxf(2.5, bounds.size.z * scale_factor * 0.88)
    )
    collision.shape = shape
    collider.add_child(collision)
    add_child(collider)

func _place_prop(path: String, label: String, local_position: Vector3, scale_value: float, yaw: float) -> void:
    if not ResourceLoader.exists(path):
        failed_asset_paths.append(path)
        push_warning("District prop missing: " + path)
        return
    var packed := load(path) as PackedScene
    if packed == null:
        failed_asset_paths.append(path)
        push_warning("District prop did not import as PackedScene: " + path)
        return
    var instance := packed.instantiate() as Node3D
    if instance == null:
        failed_asset_paths.append(path)
        push_warning("District prop root is not Node3D: " + path)
        return
    instance.name = label.replace(" ", "")
    instance.position = local_position
    instance.rotation.y = yaw
    instance.scale = Vector3.ONE * scale_value
    add_child(instance)
    instantiated_asset_paths.append(path)
    _apply_visibility_range(instance, 420.0)

func _apply_visibility_range(root: Node3D, distance: float) -> void:
    for child in root.find_children("*", "GeometryInstance3D", true, false):
        var geometry := child as GeometryInstance3D
        geometry.visibility_range_end = distance

func _build_landscape_features() -> void:
    var kind := str(district_data.get("kind", ""))
    if kind == "park":
        _build_river_corridor()
        _build_park_greenery()
    elif kind == "rural" or kind == "outskirts":
        _build_rolling_ground()
        _build_drainage_ditch()
    elif kind == "industrial" or kind == "logistics":
        _build_drainage_ditch()

func _build_river_corridor() -> void:
    var water := MeshInstance3D.new()
    water.name = "MwangazaRiverGreenbelt"
    var plane := PlaneMesh.new()
    plane.size = Vector2(90.0, 13.0)
    water.mesh = plane
    water.position = Vector3(0.0,0.025,70.0)
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(0.10,0.31,0.39,0.86)
    material.roughness = 0.22
    material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    water.material_override = material
    add_child(water)
    _road_visual(Vector3(0.0,0.08,61.5), Vector3(90.0,0.14,1.2), Color(0.36,0.39,0.31))
    _road_visual(Vector3(0.0,0.08,78.5), Vector3(90.0,0.14,1.2), Color(0.36,0.39,0.31))

func _build_park_greenery() -> void:
    var tree_material := _material(Color(0.19,0.31,0.18))
    for x in [-112.0,-88.0,88.0,112.0]:
        for z in [-112.0,112.0]:
            var trunk := MeshInstance3D.new()
            var trunk_mesh := CylinderMesh.new()
            trunk_mesh.height = 3.0
            trunk_mesh.top_radius = 0.14
            trunk_mesh.bottom_radius = 0.22
            trunk.mesh = trunk_mesh
            trunk.position = Vector3(x,1.5,z)
            trunk.material_override = _material(Color(0.28,0.18,0.11))
            add_child(trunk)
            var crown := MeshInstance3D.new()
            var crown_mesh := SphereMesh.new()
            crown_mesh.radius = 2.0
            crown_mesh.height = 3.4
            crown.mesh = crown_mesh
            crown.position = Vector3(x,3.8,z)
            crown.material_override = tree_material
            add_child(crown)

func _build_rolling_ground() -> void:
    for index in range(2):
        var hill := StaticBody3D.new()
        hill.name = "LowRollingTerrain"
        hill.position = Vector3(-42.0 + float(index) * 84.0, -4.0, 72.0)
        var visual := MeshInstance3D.new()
        var sphere_mesh := SphereMesh.new()
        sphere_mesh.radius = 1.0
        sphere_mesh.height = 2.0
        visual.mesh = sphere_mesh
        visual.scale = Vector3(24.0,8.0,22.0)
        visual.material_override = _material(Color(0.34,0.40,0.28))
        hill.add_child(visual)
        var collision := CollisionShape3D.new()
        var sphere := SphereShape3D.new()
        sphere.radius = 1.0
        collision.shape = sphere
        collision.scale = Vector3(24.0,8.0,22.0)
        hill.add_child(collision)
        add_child(hill)

func _build_drainage_ditch() -> void:
    var channel := MeshInstance3D.new()
    channel.name = "DrainageCorridor"
    var plane := PlaneMesh.new()
    plane.size = Vector2(90.0,5.0)
    channel.mesh = plane
    channel.position = Vector3(0.0,0.018,-120.0)
    channel.material_override = _material(Color(0.12,0.25,0.27))
    add_child(channel)
    for side in [-1.0,1.0]:
        _road_visual(Vector3(0.0,0.09,-120.0 + side * 3.0), Vector3(90.0,0.18,0.6), Color(0.38,0.39,0.32))

func _build_secure_compound() -> void:
    # Perimeter walls and a controlled front gate make the defence campus read
    # as a distinct secured district without expensive mesh collision.
    var wall_color := Color(0.35,0.38,0.34)
    _solid_wall(Vector3(-100.0,1.6,0.0), Vector3(0.8,3.2,200.0), wall_color)
    _solid_wall(Vector3(100.0,1.6,0.0), Vector3(0.8,3.2,200.0), wall_color)
    _solid_wall(Vector3(0.0,1.6,-100.0), Vector3(200.0,3.2,0.8), wall_color)
    _solid_wall(Vector3(-60.0,1.6,100.0), Vector3(80.0,3.2,0.8), wall_color)
    _solid_wall(Vector3(60.0,1.6,100.0), Vector3(80.0,3.2,0.8), wall_color)
    _solid_wall(Vector3(0.0,1.0,100.0), Vector3(28.0,2.0,1.2), Color(0.18,0.22,0.20))
    var gate_sign := Label3D.new()
    gate_sign.name = "DefenceCampusGateSign"
    gate_sign.text = "REPUBLIC OF KENIYAA • DEFENCE FORCES"
    gate_sign.position = Vector3(0.0,5.0,94.0)
    gate_sign.font_size = 25
    gate_sign.pixel_size = 0.006
    gate_sign.modulate = Color(0.96,0.91,0.75)
    gate_sign.outline_size = 5
    gate_sign.outline_modulate = Color(0.05,0.06,0.05)
    add_child(gate_sign)

func _solid_wall(local_position: Vector3, dimensions: Vector3, color: Color) -> void:
    var body := StaticBody3D.new()
    body.name = "DefenceCampusPerimeterCollision"
    body.position = local_position
    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = dimensions
    mesh.mesh = box
    mesh.material_override = _material(color)
    body.add_child(mesh)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = dimensions
    collision.shape = shape
    body.add_child(collision)
    add_child(body)

func _build_district_sign() -> void:
    var sign := Label3D.new()
    sign.name = "DistrictIdentitySign"
    sign.text = str(district_data.get("name", "Mwangaza District")).to_upper()
    sign.position = Vector3(0.0,8.0,-126.0)
    sign.font_size = 30
    sign.pixel_size = 0.006
    sign.modulate = Color(0.96,0.90,0.74)
    sign.outline_size = 5
    sign.outline_modulate = Color(0.05,0.06,0.05)
    add_child(sign)
