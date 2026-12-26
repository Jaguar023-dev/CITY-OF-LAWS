extends Node3D
class_name WorldRegionChunk
## A lightweight streamed district cell. The world layout supplies all positions.

const Layout = preload("res://scripts/mwangaza_world_layout.gd")
const MeshBoundsUtils = preload("res://scripts/mesh_bounds_utils.gd")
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
    if str(district_data.get("id", "")) == "healthcare_district":
        _build_hospital_ambulance_bay()
    _build_transport_furniture()
    _build_district_assets()
    _build_landscape_features()
    if district_data.get("kind", "") == "military":
        _build_secure_compound()
    _build_district_sign()

func _build_ground_patch() -> void:
    var kind := str(district_data.get("kind", ""))
    if kind == "rural" or kind == "outskirts":
        _build_rolling_terrain(kind)
        _build_natural_tree_scatter()
        return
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

    # Each streamed flat district owns its own collision floor. The world-wide
    # safety floor sits far below the terrain so it cannot mask hills or valleys.
    var ground_body := StaticBody3D.new()
    ground_body.name = "DistrictGroundCollision"
    ground_body.add_to_group("district_ground_collision")
    ground_body.collision_layer = 1
    ground_body.collision_mask = 1
    var ground_shape := CollisionShape3D.new()
    ground_shape.name = "DistrictGroundShape"
    var ground_box := BoxShape3D.new()
    ground_box.size = Vector3(Layout.CHUNK_SIZE, 0.4, Layout.CHUNK_SIZE)
    ground_shape.shape = ground_box
    ground_shape.position.y = -0.2
    ground_body.add_child(ground_shape)
    add_child(ground_body)

func _build_rolling_terrain(kind: String) -> void:
    # A shared deterministic height function keeps adjacent chunk edges aligned.
    # Roads and building pads are deliberately flattened before collision is made.
    const CELLS: int = 16
    var half_size := Layout.CHUNK_SIZE * 0.5
    var step := Layout.CHUNK_SIZE / float(CELLS)
    var surface_tool := SurfaceTool.new()
    surface_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    var edge_height_max := 0.0
    var terrain_heights := PackedFloat32Array()
    for z_index in range(CELLS + 1):
        for x_index in range(CELLS + 1):
            var x := -half_size + float(x_index) * step
            var z := -half_size + float(z_index) * step
            var height := _terrain_height(x, z, kind)
            terrain_heights.append(height)
            if x_index == 0 or z_index == 0 or x_index == CELLS or z_index == CELLS:
                edge_height_max = maxf(edge_height_max, absf(height))
            surface_tool.set_uv(Vector2(float(x_index) / float(CELLS), float(z_index) / float(CELLS)))
            surface_tool.add_vertex(Vector3(x, height, z))
    for z_index in range(CELLS):
        for x_index in range(CELLS):
            var a := z_index * (CELLS + 1) + x_index
            var b := a + 1
            var c := a + CELLS + 1
            var d := c + 1
            surface_tool.add_index(a)
            surface_tool.add_index(c)
            surface_tool.add_index(b)
            surface_tool.add_index(b)
            surface_tool.add_index(c)
            surface_tool.add_index(d)
    surface_tool.generate_normals()
    var terrain_mesh := surface_tool.commit()
    var terrain := MeshInstance3D.new()
    terrain.name = "DistrictTerrain"
    terrain.mesh = terrain_mesh
    var terrain_material := StandardMaterial3D.new()
    terrain_material.albedo_color = Color(0.34, 0.39, 0.27) if kind == "rural" else Color(0.36, 0.42, 0.31)
    terrain_material.roughness = 1.0
    terrain_material.metallic = 0.0
    terrain.material_override = terrain_material
    terrain.set_meta("edge_height_max_abs", edge_height_max)
    terrain.set_meta("height_range", terrain_mesh.get_aabb().size.y)
    add_child(terrain)

    var terrain_body := StaticBody3D.new()
    terrain_body.name = "DistrictTerrainCollision"
    terrain_body.add_to_group("district_terrain_collision")
    terrain_body.collision_layer = 1
    terrain_body.collision_mask = 1
    # HeightMapShape3D is purpose-built for static terrain and gives reliable
    # ray/player contact across the same 17x17 samples used by the render mesh.
    var terrain_shape := HeightMapShape3D.new()
    terrain_shape.map_width = CELLS + 1
    terrain_shape.map_depth = CELLS + 1
    # HeightMapShape3D uses one-metre sample spacing in Godot 4.3. Apply a
    # uniform scale to reach the terrain's 20 m grid spacing, and pre-scale
    # heights inversely so the vertical profile remains in world metres.
    var scaled_heights := PackedFloat32Array()
    for sample_height in terrain_heights:
        scaled_heights.append(sample_height / step)
    terrain_shape.map_data = scaled_heights
    var terrain_collision := CollisionShape3D.new()
    terrain_collision.name = "TerrainCollisionShape"
    terrain_collision.shape = terrain_shape
    terrain_collision.scale = Vector3.ONE * step
    terrain_body.add_child(terrain_collision)
    add_child(terrain_body)

func _terrain_height(x: float, z: float, kind: String) -> float:
    var phase := 0.0 if kind == "rural" else 1.7
    var rolling := sin(x * 0.019 + phase) * cos(z * 0.016 - phase) * 2.0
    rolling += sin((x + z) * 0.011) * 1.25
    var hill_one := exp(-((x + 48.0) * (x + 48.0) + (z - 66.0) * (z - 66.0)) / 2600.0) * 3.2
    var hill_two := exp(-((x - 58.0) * (x - 58.0) + (z + 54.0) * (z + 54.0)) / 3400.0) * 2.4
    var edge_distance := minf(160.0 - absf(x), 160.0 - absf(z))
    var edge_blend := smoothstep(0.0, 34.0, edge_distance)
    var road_clearance := minf(
        minf(absf(x), absf(z)),
        minf(minf(absf(x - 105.0), absf(x + 105.0)), minf(absf(z - 105.0), absf(z + 105.0)))
    )
    road_clearance = minf(road_clearance, absf(z + 120.0))
    # Keep the southern double-track railway right-of-way level in rolling rural terrain.
    road_clearance = minf(road_clearance, absf(z - 120.0))
    var road_blend := smoothstep(9.0, 23.0, road_clearance)
    var building_clearance := minf(
        minf(Vector2(x + 68.0, z + 68.0).length(), Vector2(x - 68.0, z - 68.0).length()),
        minf(Vector2(x + 68.0, z - 68.0).length(), Vector2(x - 68.0, z + 68.0).length())
    )
    var plot_blend := smoothstep(25.0, 39.0, building_clearance)
    return (rolling + hill_one + hill_two) * edge_blend * road_blend * plot_blend

func _build_natural_tree_scatter() -> void:
    var tree_paths := [
        "res://assets/external/packs/stylized-trees-and-rocks-kit/stylized-trees-and-rocks-kit-oak-mature-658d06b2.glb",
        "res://assets/external/packs/stylized-trees-and-rocks-kit/stylized-trees-and-rocks-kit-palm-mature-beca4440.glb"
    ]
    var tree_sites: Array[Vector3] = [
        Vector3(-132.0, 0.0, -42.0),
        Vector3(132.0, 0.0, -42.0),
        Vector3(-42.0, 0.0, 132.0),
        Vector3(42.0, 0.0, 132.0)
    ]
    for index in range(tree_sites.size()):
        var path: String = tree_paths[index % tree_paths.size()]
        if not ResourceLoader.exists(path):
            continue
        var packed := load(path) as PackedScene
        if packed == null:
            continue
        var tree := packed.instantiate() as Node3D
        if tree == null:
            continue
        var bounds: AABB = MeshBoundsUtils.get_local_bounds(tree)
        if bounds.size.y <= 0.01:
            tree.free()
            continue
        var target_height := 6.5 if index % 2 == 0 else 7.5
        var scale_factor := target_height / bounds.size.y
        tree.name = "LandscapeTree_%02d" % index
        tree.add_to_group("wind_vegetation")
        tree.scale = Vector3.ONE * scale_factor
        tree.position = tree_sites[index] + Vector3(
            -(bounds.position.x + bounds.size.x * 0.5) * scale_factor,
            -bounds.position.y * scale_factor + _terrain_height(tree_sites[index].x, tree_sites[index].z, str(district_data.get("kind", ""))),
            -(bounds.position.z + bounds.size.z * 0.5) * scale_factor
        )
        add_child(tree)
        _apply_visibility_range(tree, 300.0)

func _build_local_roads() -> void:
    var road_width := Layout.PRIMARY_ROAD_WIDTH
    if district_data.get("kind", "") in ["rural", "outskirts", "informal"]:
        road_width = 10.0
    if str(district_data.get("kind", "")) == "industrial":
        _build_industrial_roundabout(road_width)
    elif str(district_data.get("kind", "")) == "park":
        # Leave the river channel open. Traffic uses the collision-backed
        # vehicle bridge at local X=18 rather than driving through the water.
        _road(Vector3(0.0,0.055,-52.5), Vector3(road_width,0.16,215.0), Color(0.075,0.085,0.092))
        _road(Vector3(0.0,0.055,122.5), Vector3(road_width,0.16,75.0), Color(0.075,0.085,0.092))
        _road(Vector3(9.0,0.055,55.0), Vector3(18.0,0.16,road_width), Color(0.075,0.085,0.092))
        _road(Vector3(9.0,0.055,85.0), Vector3(18.0,0.16,road_width), Color(0.075,0.085,0.092))
        _road(Vector3(0.0,0.055,0.0), Vector3(Layout.CHUNK_SIZE,0.16,road_width), Color(0.075,0.085,0.092))
    else:
        _road(Vector3(0.0,0.055,0.0), Vector3(road_width,0.16,Layout.CHUNK_SIZE), Color(0.075,0.085,0.092))
        _road(Vector3(0.0,0.055,0.0), Vector3(Layout.CHUNK_SIZE,0.16,road_width), Color(0.075,0.085,0.092))
    for offset in Layout.LOCAL_STREET_OFFSETS:
        _road(Vector3(offset,0.045,0.0), Vector3(Layout.LOCAL_ROAD_WIDTH,0.14,Layout.CHUNK_SIZE), Color(0.095,0.105,0.108))
        _road(Vector3(0.0,0.045,offset), Vector3(Layout.CHUNK_SIZE,0.14,Layout.LOCAL_ROAD_WIDTH), Color(0.095,0.105,0.108))
    var sidewalk_offset: float = road_width * 0.5 + 2.0
    var sidewalk_crossings: Array[Dictionary] = [
        {"center":-105.0,"half_width":3.25},
        {"center":0.0,"half_width":road_width * 0.5},
        {"center":105.0,"half_width":3.25}
    ]
    for side_value in [-1.0,1.0]:
        var side: float = float(side_value)
        _build_streamed_sidewalk_line(true,side * sidewalk_offset,sidewalk_crossings)
        _build_streamed_sidewalk_line(false,side * sidewalk_offset,sidewalk_crossings)
    # Corridor segments come from the same master registry used by the future map.
    _build_major_corridors()
    _build_streamed_pedestrian_crossings(road_width)
    _place_ready_made_road_sections()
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

func _place_ready_made_road_sections() -> void:
    # Two low-poly CC0 road modules add worn asphalt, edge paint, gutters and
    # drainage grates at each urban district's principal crossroads.
    var kind := str(district_data.get("kind", ""))
    if kind in ["rural","outskirts","informal","industrial"]:
        return
    var asset_path := "res://assets/external/roads/four-lane-city-road-12m.glb"
    if not ResourceLoader.exists(asset_path):
        return
    var packed := load(asset_path) as PackedScene
    if packed == null:
        return
    var long_axis_is_x := false
    var probe := packed.instantiate() as Node3D
    if probe == null:
        return
    var bounds: AABB = MeshBoundsUtils.get_local_bounds(probe)
    probe.free()
    if bounds.size.x <= 0.1 or bounds.size.z <= 0.1:
        return
    long_axis_is_x = bounds.size.x > bounds.size.z
    var north_south_yaw := PI * 0.5 if long_axis_is_x else 0.0
    var east_west_yaw := 0.0 if long_axis_is_x else PI * 0.5
    var sections := [
        {"name":"ReadyMadeRoadSectionNSNorth","yaw":north_south_yaw,"offset":Vector3(0.0,0.0,-10.0)},
        {"name":"ReadyMadeRoadSectionNSSouth","yaw":north_south_yaw,"offset":Vector3(0.0,0.0,10.0)},
        {"name":"ReadyMadeRoadSectionEWWest","yaw":east_west_yaw,"offset":Vector3(-10.0,0.0,0.0)},
        {"name":"ReadyMadeRoadSectionEWEast","yaw":east_west_yaw,"offset":Vector3(10.0,0.0,0.0)}
    ]
    for section in sections:
        var road_model := packed.instantiate() as Node3D
        if road_model == null:
            continue
        road_model.name = str(section["name"])
        var yaw := float(section["yaw"])
        road_model.rotation.y = yaw
        var rotated_center: Vector3 = Basis(Vector3.UP,yaw) * bounds.get_center()
        var section_offset: Vector3 = section["offset"]
        road_model.position = section_offset + Vector3(-rotated_center.x,0.137 - bounds.position.y,-rotated_center.z)
        road_model.add_to_group("transport_ready_made_road_assets")
        road_model.set_meta("source_asset",asset_path)
        add_child(road_model)

func _build_industrial_roundabout(road_width: float) -> void:
    # Four independent approaches feed a one-lane circulating carriageway.
    # Industrial traffic uses offset lanes; the validator exposed a vehicle
    # centre 11 m from the arterial centreline, exactly on the former apron
    # collision edge. A 30 m shared apron keeps both offset lanes and heavy
    # vehicle body clearance on continuous road collision through the junction.
    var approach_width: float = maxf(road_width, 30.0)
    for side in [-1.0, 1.0]:
        _road(Vector3(0.0,0.055,side * 85.0), Vector3(approach_width,0.16,150.0), Color(0.075,0.085,0.092))
        _road(Vector3(side * 85.0,0.055,0.0), Vector3(150.0,0.16,approach_width), Color(0.075,0.085,0.092))
    const RADIUS: float = 8.0
    const SEGMENT_COUNT: int = 16
    for index in range(SEGMENT_COUNT):
        var angle := TAU * (float(index) + 0.5) / float(SEGMENT_COUNT)
        var chord := 2.0 * RADIUS * sin(PI / float(SEGMENT_COUNT))
        var body := StaticBody3D.new()
        body.name = "IndustrialRoundaboutRoadSegment_%02d" % index
        body.position = Vector3(cos(angle) * RADIUS,0.055,sin(angle) * RADIUS)
        body.rotation.y = -angle
        body.collision_layer = 1
        body.collision_mask = 1
        body.add_to_group("city_road_surfaces")
        body.add_to_group("transport_roundabout_surfaces")
        var mesh := BoxMesh.new()
        mesh.size = Vector3(8.0,0.16,chord + 0.35)
        var visual := MeshInstance3D.new()
        visual.mesh = mesh
        visual.material_override = _material(Color(0.075,0.085,0.092))
        body.add_child(visual)
        var collision := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = mesh.size
        collision.shape = shape
        body.add_child(collision)
        add_child(body)
    var island := StaticBody3D.new()
    island.name = "IndustrialRoundaboutCentralIsland"
    island.position.y = 0.12
    island.collision_layer = 1
    island.collision_mask = 1
    island.add_to_group("transport_roundabout_islands")
    var island_mesh := CylinderMesh.new()
    island_mesh.top_radius = 4.5
    island_mesh.bottom_radius = 4.5
    island_mesh.height = 0.24
    var island_visual := MeshInstance3D.new()
    island_visual.mesh = island_mesh
    island_visual.material_override = _material(Color(0.19,0.34,0.20))
    island.add_child(island_visual)
    var island_collision := CollisionShape3D.new()
    var island_shape := CylinderShape3D.new()
    island_shape.radius = 4.5
    island_shape.height = 0.3
    island_collision.shape = island_shape
    island.add_child(island_collision)
    add_child(island)
    for approach in [Vector3(0.0,0.0,-21.0),Vector3(0.0,0.0,21.0),Vector3(-21.0,0.0,0.0),Vector3(21.0,0.0,0.0)]:
        var yield_sign := Label3D.new()
        yield_sign.name = "KENIYAA_RoundaboutGiveWaySign"
        yield_sign.text = "GIVE WAY"
        yield_sign.font_size = 28
        yield_sign.pixel_size = 0.012
        yield_sign.position = approach + Vector3(0.0,2.2,0.0)
        yield_sign.modulate = Color(1.0,0.92,0.78)
        yield_sign.add_to_group("transport_yield_signs")
        add_child(yield_sign)

func _build_transport_furniture() -> void:
    # The signal model and zebra markings are streamed with their district,
    # keeping distant street furniture out of Android memory.
    var district_kind := str(district_data.get("kind", ""))
    var signal_path := "res://assets/external/packs/voxel-city-districts/voxel-city-districts-traffic-signal-20c5e7c5.glb"
    if district_kind != "industrial" and ResourceLoader.exists(signal_path):
        var signal_scene := load(signal_path) as PackedScene
        if signal_scene != null:
            for signal_position in [Vector3(-10.0,0.0,-10.0), Vector3(10.0,0.0,-10.0), Vector3(-10.0,0.0,10.0), Vector3(10.0,0.0,10.0)]:
                var signal_model := signal_scene.instantiate() as Node3D
                if signal_model == null:
                    continue
                signal_model.name = "DistrictTrafficSignal"
                signal_model.position = signal_position
                signal_model.scale = Vector3.ONE * 0.9
                signal_model.add_to_group("transport_traffic_signals")
                signal_model.set_meta("district_id", str(district_data.get("id", "")))
                signal_model.set_meta("junction_id", str(district_data.get("id", "")) + "_central_junction")
                add_child(signal_model)
    # Flush zebra crossings at the main district crossroads. The markings are
    # visual only; the underlying road collider remains continuous and flat.
    var crossing_distance := 18.0 if district_kind == "industrial" else 10.2
    for side in [-1.0, 1.0]:
        for stripe_index in range(8):
            var stripe_offset := -3.4 + float(stripe_index) * 0.96
            _crossing_stripe(Vector3(stripe_offset,0.151,side * crossing_distance), Vector3(0.68,0.025,0.34))
            _crossing_stripe(Vector3(side * crossing_distance,0.151,stripe_offset), Vector3(0.34,0.025,0.68))
    # Transit districts receive real, ready-made shelter models. Stops are
    # deliberately placed beside the arterial, not in the carriageway.
    if district_kind in ["transport", "market"]:
        var shelter_path := "res://assets/external/packs/voxel-city-districts/voxel-city-districts-bus-shelter-7afe36b9.glb"
        if ResourceLoader.exists(shelter_path):
            var shelter_scene := load(shelter_path) as PackedScene
            if shelter_scene != null:
                for stop_position in [Vector3(-22.0,0.0,28.0), Vector3(22.0,0.0,-28.0)]:
                    var shelter := shelter_scene.instantiate() as Node3D
                    if shelter == null:
                        continue
                    shelter.name = "DistrictBusStopShelter"
                    shelter.position = stop_position
                    shelter.add_to_group("transport_bus_stops")
                    shelter.set_meta("district_id", str(district_data.get("id", "")))
                    add_child(shelter)
    # Marked off-street bays are generated only in service-heavy districts.
    if district_kind in ["government", "health", "airport", "transport", "market", "industrial"]:
        var parking := StaticBody3D.new()
        parking.name = "DistrictParkingApron"
        parking.position = Vector3(42.0,0.025,42.0)
        parking.collision_layer = 1
        parking.collision_mask = 1
        parking.add_to_group("transport_parking_surfaces")
        var apron_mesh := BoxMesh.new()
        apron_mesh.size = Vector3(18.0,0.12,10.0)
        var apron_visual := MeshInstance3D.new()
        apron_visual.mesh = apron_mesh
        apron_visual.material_override = _material(Color(0.075,0.085,0.092))
        parking.add_child(apron_visual)
        var apron_collision := CollisionShape3D.new()
        var apron_shape := BoxShape3D.new()
        apron_shape.size = apron_mesh.size
        apron_collision.shape = apron_shape
        parking.add_child(apron_collision)
        add_child(parking)
        for bay_index in range(5):
            var bay_line := MeshInstance3D.new()
            var bay_mesh := BoxMesh.new()
            bay_mesh.size = Vector3(0.12,0.025,4.2)
            bay_line.mesh = bay_mesh
            bay_line.position = Vector3(33.5 + float(bay_index) * 4.2,0.10,42.0)
            bay_line.material_override = _material(Color(0.9,0.88,0.78))
            add_child(bay_line)

func _crossing_stripe(position_value: Vector3, dimensions: Vector3) -> void:
    var stripe := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = dimensions
    stripe.mesh = box
    stripe.position = position_value
    stripe.material_override = _material(Color(0.92,0.91,0.82))
    stripe.add_to_group("pedestrian_crossing_markings")
    add_child(stripe)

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
    body.add_to_group("city_road_surfaces")
    body.position = position_value
    # Road sections meet at district-cell boundaries. A BoxShape3D has vertical
    # end faces; extend only the longitudinal ends so neighbouring road decks
    # overlap. Width, top height, collision layer and barriers remain unchanged.
    var deck_dimensions := dimensions
    if dimensions.x > dimensions.z * 1.5:
        deck_dimensions.x += 24.0
    elif dimensions.z > dimensions.x * 1.5:
        deck_dimensions.z += 24.0
    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = deck_dimensions
    mesh.mesh = box
    mesh.material_override = _material(color)
    body.add_child(mesh)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = deck_dimensions
    collision.shape = shape
    body.add_child(collision)
    add_child(body)

func _build_hospital_ambulance_bay() -> void:
    # The ambulance transfer point is the signed, road-connected bay at the
    # healthcare district's north-west collector intersection (world -425,-105).
    # Markings are visual only; the existing road deck supplies the full
    # collision surface and the bay does not punch a hole in the campus boundary.
    var bay_center := Vector3(-105.0, 0.0, -105.0)
    for side in [-1.0, 1.0]:
        var marking := MeshInstance3D.new()
        marking.name = "HospitalAmbulanceBayEdge_%s" % ("West" if side < 0.0 else "East")
        var stripe := BoxMesh.new()
        stripe.size = Vector3(12.0, 0.025, 0.16)
        marking.mesh = stripe
        marking.position = bay_center + Vector3(0.0, 0.17, side * 4.2)
        marking.material_override = _material(Color(0.95, 0.90, 0.70))
        add_child(marking)
    var bay_label := Label3D.new()
    bay_label.name = "HospitalAmbulanceBaySign"
    bay_label.text = "MWANGAZA GENERAL HOSPITAL  •  AMBULANCE BAY"
    bay_label.font_size = 22
    bay_label.pixel_size = 0.018
    bay_label.position = bay_center + Vector3(0.0, 2.2, -5.5)
    bay_label.modulate = Color(0.96, 0.92, 0.74)
    add_child(bay_label)

func _build_streamed_pedestrian_crossings(road_width: float) -> void:
    var road_centers: Array[float] = [-105.0, 0.0, 105.0]
    var sidewalk_offset := road_width * 0.5 + 2.0
    var instance_count := road_centers.size() * road_centers.size() * 2 * 3
    var horizontal_batch := MultiMesh.new()
    horizontal_batch.transform_format = MultiMesh.TRANSFORM_3D
    var horizontal_mesh := BoxMesh.new()
    horizontal_mesh.size = Vector3(road_width, 0.025, 0.22)
    horizontal_batch.mesh = horizontal_mesh
    horizontal_batch.instance_count = instance_count
    var vertical_batch := MultiMesh.new()
    vertical_batch.transform_format = MultiMesh.TRANSFORM_3D
    var vertical_mesh := BoxMesh.new()
    vertical_mesh.size = Vector3(0.22, 0.025, road_width)
    vertical_batch.mesh = vertical_mesh
    vertical_batch.instance_count = instance_count
    var horizontal_index := 0
    var vertical_index := 0
    for road_x in road_centers:
        for road_z in road_centers:
            for side in [-1.0, 1.0]:
                for stripe in [-1.0, 0.0, 1.0]:
                    var z_position: float = float(road_z) + side * sidewalk_offset + stripe * 0.48
                    horizontal_batch.set_instance_transform(horizontal_index, Transform3D(Basis(), Vector3(road_x, 0.15, z_position)))
                    horizontal_index += 1
                    var x_position: float = float(road_x) + side * sidewalk_offset + stripe * 0.48
                    vertical_batch.set_instance_transform(vertical_index, Transform3D(Basis(), Vector3(x_position, 0.15, road_z)))
                    vertical_index += 1
    var material := _material(Color(0.91, 0.88, 0.76))
    var horizontal := MultiMeshInstance3D.new()
    horizontal.name = "DistrictZebraCrossingsEastWest"
    horizontal.multimesh = horizontal_batch
    horizontal.material_override = material
    horizontal.add_to_group("pedestrian_crossing_markings")
    add_child(horizontal)
    var vertical := MultiMeshInstance3D.new()
    vertical.name = "DistrictZebraCrossingsNorthSouth"
    vertical.multimesh = vertical_batch
    vertical.material_override = material
    vertical.add_to_group("pedestrian_crossing_markings")
    add_child(vertical)

func _build_streamed_sidewalk_line(vertical: bool, fixed_position: float, crossings: Array[Dictionary]) -> void:
    var body := StaticBody3D.new()
    body.name = "DistrictSidewalkCollision"
    body.position = Vector3(fixed_position,0.0,0.0) if vertical else Vector3(0.0,0.0,fixed_position)
    # Layer 2 lets validation query the walkable surface independently of terrain.
    # Keep layer 1 as well so the normal player collision mask still sees sidewalks.
    body.collision_layer = 3
    body.collision_mask = 1
    body.add_to_group("city_sidewalk_collision")
    var multimesh := MultiMesh.new()
    multimesh.transform_format = MultiMesh.TRANSFORM_3D
    var unit_box := BoxMesh.new()
    unit_box.size = Vector3.ONE
    multimesh.mesh = unit_box
    multimesh.instance_count = crossings.size() + 1
    var visual := MultiMeshInstance3D.new()
    visual.name = "DistrictSidewalkSegments"
    visual.multimesh = multimesh
    visual.add_to_group("city_sidewalks")
    var sidewalk_material := StandardMaterial3D.new()
    sidewalk_material.albedo_color = Color(0.42,0.42,0.38)
    visual.material_override = sidewalk_material
    body.add_child(visual)
    var cursor: float = -Layout.CHUNK_SIZE * 0.5
    var instance_index: int = 0
    for crossing in crossings:
        var center: float = float(crossing["center"])
        var half_width: float = float(crossing["half_width"])
        var segment_end: float = center - half_width
        if segment_end > cursor:
            _add_streamed_sidewalk_segment(body,multimesh,instance_index,vertical,(cursor + segment_end) * 0.5,segment_end - cursor)
            instance_index += 1
        cursor = maxf(cursor,center + half_width)
    var edge: float = Layout.CHUNK_SIZE * 0.5
    if cursor < edge:
        _add_streamed_sidewalk_segment(body,multimesh,instance_index,vertical,(cursor + edge) * 0.5,edge - cursor)
    add_child(body)

func _add_streamed_sidewalk_segment(body: StaticBody3D, multimesh: MultiMesh, instance_index: int, vertical: bool, center: float, length: float) -> void:
    if length <= 0.1:
        return
    var dimensions := Vector3(2.6,0.12,length) if vertical else Vector3(length,0.12,2.6)
    var offset := Vector3(0.0,0.07,center) if vertical else Vector3(center,0.07,0.0)
    multimesh.set_instance_transform(instance_index,Transform3D(Basis.from_scale(dimensions),offset))
    # The walkable collision follows the visible paving but has a small
    # vertical tolerance above uneven rural height-map interpolation. This
    # prevents terrain triangles from masking the pedestrian surface.
    var collision_dimensions := Vector3(dimensions.x,0.30,dimensions.z)
    var collision_offset := offset + Vector3(0.0,0.16,0.0)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = collision_dimensions
    collision.shape = shape
    collision.position = collision_offset
    body.add_child(collision)


func _road_visual(position_value: Vector3, dimensions: Vector3, color: Color) -> void:
    var body := StaticBody3D.new()
    body.name = "SidewalkOrBankCollision"
    body.position = position_value
    body.collision_layer = 1
    body.collision_mask = 1
    body.add_to_group("city_sidewalk_collision")
    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = dimensions
    mesh.mesh = box
    mesh.add_to_group("city_sidewalks")
    mesh.material_override = _material(color)
    body.add_child(mesh)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = dimensions
    collision.shape = shape
    body.add_child(collision)
    add_child(body)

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
    var bounds: AABB = MeshBoundsUtils.get_local_bounds(model_root)
    if bounds.size.y <= 0.01:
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

    # Use a low-cost perimeter collider instead of a solid bounding box.
    # The north-facing doorway remains open so pedestrians and the player can
    # approach the facade without being blocked by an invisible collision slab.
    var footprint_width := maxf(4.0, bounds.size.x * scale_factor * 0.88)
    var footprint_depth := maxf(4.0, bounds.size.z * scale_factor * 0.88)
    var wall_height := maxf(2.4, bounds.size.y * scale_factor * 0.92)
    var wall_thickness := 0.8
    var doorway_width := minf(4.2, maxf(3.0, footprint_width * 0.28))
    var segment_width := maxf(0.6, (footprint_width - doorway_width) * 0.5)
    var collider := StaticBody3D.new()
    collider.name = label.replace(" ", "") + "PerimeterCollision"
    collider.position = local_position
    collider.collision_layer = 1
    collider.collision_mask = 1
    collider.add_to_group("building_perimeter_collision")
    collider.set_meta("building_label", label)
    collider.set_meta("entrance_probe", local_position + Vector3(0.0, 1.0, -footprint_depth * 0.5 - 0.55))
    _add_building_collision_piece(collider, "WestWall", Vector3(-footprint_width * 0.5 + wall_thickness * 0.5, wall_height * 0.5, 0.0), Vector3(wall_thickness, wall_height, footprint_depth))
    _add_building_collision_piece(collider, "EastWall", Vector3(footprint_width * 0.5 - wall_thickness * 0.5, wall_height * 0.5, 0.0), Vector3(wall_thickness, wall_height, footprint_depth))
    _add_building_collision_piece(collider, "SouthWall", Vector3(0.0, wall_height * 0.5, footprint_depth * 0.5 - wall_thickness * 0.5), Vector3(footprint_width, wall_height, wall_thickness))
    var front_z := -footprint_depth * 0.5 + wall_thickness * 0.5
    _add_building_collision_piece(collider, "NorthWallLeft", Vector3(-(doorway_width + segment_width) * 0.5, wall_height * 0.5, front_z), Vector3(segment_width, wall_height, wall_thickness))
    _add_building_collision_piece(collider, "NorthWallRight", Vector3((doorway_width + segment_width) * 0.5, wall_height * 0.5, front_z), Vector3(segment_width, wall_height, wall_thickness))
    add_child(collider)

    # Interiors are built on first entry, not when a district chunk streams in.
    # The portal retains a lightweight callable and creates the interior on demand.
    var interior_builder := Callable(self, "_build_building_interior").bind(label, local_position, footprint_width, footprint_depth, doorway_width)
    var entrance_z := local_position.z - footprint_depth * 0.5

    var door_pivot := Node3D.new()
    door_pivot.name = label.replace(" ", "") + "DoorLeaf"
    door_pivot.position = Vector3(local_position.x, 1.1, entrance_z - 0.12)
    add_child(door_pivot)
    var door_mesh := MeshInstance3D.new()
    var door_box := BoxMesh.new()
    door_box.size = Vector3(maxf(1.8, doorway_width - 0.18), 2.2, 0.14)
    door_mesh.mesh = door_box
    door_mesh.material_override = _material(Color(0.25, 0.17, 0.11))
    door_pivot.add_child(door_mesh)

    var portal := Area3D.new()
    portal.name = label.replace(" ", "") + "EntrancePortal"
    portal.set_script(load("res://scripts/building_portal.gd"))
    portal.add_to_group("building_interactables")
    portal.collision_layer = 8
    portal.collision_mask = 0
    portal.position = Vector3(local_position.x, 1.1, entrance_z - 0.12)
    var portal_shape := CollisionShape3D.new()
    var portal_box := BoxShape3D.new()
    portal_box.size = Vector3(doorway_width, 2.3, 1.3)
    portal_shape.shape = portal_box
    portal.add_child(portal_shape)
    add_child(portal)
    portal.call(
        "configure",
        model_root,
        collider,
        null,
        Vector3(local_position.x, 0.98, entrance_z + 2.25),
        Vector3(local_position.x, 0.98, entrance_z - 1.8),
        door_pivot,
        label,
        interior_builder
    )
    _build_accessibility_ramp(label, local_position.x, entrance_z, doorway_width)

    # A visible, level pedestrian approach connects the doorway to the nearest
    # main-street sidewalk. The path is deliberately separate from the model
    # and has no raised collision of its own.
    var access_start_z := local_position.z - footprint_depth * 0.5 - 0.8
    var sidewalk_z := -10.0 if local_position.z < 0.0 else 10.0
    var access_length := absf(sidewalk_z - access_start_z)
    if access_length > 1.0:
        var access_path := MeshInstance3D.new()
        access_path.name = label.replace(" ", "") + "AccessPath"
        access_path.add_to_group("building_access_paths")
        var access_mesh := BoxMesh.new()
        access_mesh.size = Vector3(2.4, 0.08, access_length)
        access_path.mesh = access_mesh
        access_path.material_override = _material(Color(0.48, 0.47, 0.41))
        access_path.position = Vector3(local_position.x, 0.10, (access_start_z + sidewalk_z) * 0.5)
        access_path.set_meta("building_label", label)
        access_path.set_meta("entrance_probe", local_position + Vector3(0.0, 1.0, -footprint_depth * 0.5 - 0.55))
        add_child(access_path)

func _build_building_interior(label: String, local_position: Vector3, footprint_width: float, footprint_depth: float, doorway_width: float) -> Node3D:
    var room_width := clampf(footprint_width - 1.6, 8.0, 22.0)
    var room_depth := clampf(footprint_depth - 1.6, 10.0, 20.0)
    var category := _interior_category(label)

    var interior := Node3D.new()
    interior.name = label.replace(" ", "") + "Interior"
    interior.add_to_group("building_interiors")
    interior.position = local_position + Vector3(0.0, 0.0, (room_depth - footprint_depth) * 0.5)
    interior.visible = false
    interior.set_meta("building_label", label)
    interior.set_meta("facility_category", category)
    interior.set_meta("room_names", _room_names_for_category(category))
    interior.set_meta("has_stairs", true)
    interior.set_meta("has_accessible_route", true)
    add_child(interior)

    _interior_box(interior, "InteriorFloor", Vector3.ZERO, Vector3(room_width, 0.2, room_depth), Color(0.47, 0.43, 0.36))
    var wall_height := 3.4
    var wall_thickness := 0.28
    var wall_color := Color(0.72, 0.69, 0.60)
    _interior_box(interior, "WestInteriorWall", Vector3(-room_width * 0.5 + wall_thickness * 0.5, wall_height * 0.5, 0.0), Vector3(wall_thickness, wall_height, room_depth), wall_color)
    _interior_box(interior, "EastInteriorWall", Vector3(room_width * 0.5 - wall_thickness * 0.5, wall_height * 0.5, 0.0), Vector3(wall_thickness, wall_height, room_depth), wall_color)
    _interior_box(interior, "SouthInteriorWall", Vector3(0.0, wall_height * 0.5, room_depth * 0.5 - wall_thickness * 0.5), Vector3(room_width, wall_height, wall_thickness), wall_color)
    var interior_door_width := minf(doorway_width, room_width * 0.42)
    var side_width := maxf(0.8, (room_width - interior_door_width) * 0.5)
    var north_z := -room_depth * 0.5 + wall_thickness * 0.5
    _interior_box(interior, "NorthWallLeft", Vector3(-(interior_door_width + side_width) * 0.5, wall_height * 0.5, north_z), Vector3(side_width, wall_height, wall_thickness), wall_color)
    _interior_box(interior, "NorthWallRight", Vector3((interior_door_width + side_width) * 0.5, wall_height * 0.5, north_z), Vector3(side_width, wall_height, wall_thickness), wall_color)

    # A continuous collision ramp sits beneath the visible treads so the
    # CharacterBody can climb the stairway without hopping onto every riser.
    var stair_angle := -atan2(1.7, 4.2)
    var stair_body := StaticBody3D.new()
    stair_body.name = "WalkableStairRampCollision"
    stair_body.add_to_group("building_stairs")
    stair_body.collision_layer = 0
    stair_body.collision_mask = 0
    var stair_center_z := room_depth * 0.08
    stair_body.position = Vector3(-room_width * 0.22, 0.9, stair_center_z)
    stair_body.rotation.x = stair_angle
    var stair_mesh := MeshInstance3D.new()
    var stair_box := BoxMesh.new()
    stair_box.size = Vector3(2.5, 0.18, 4.2)
    stair_mesh.mesh = stair_box
    stair_mesh.material_override = _material(Color(0.36, 0.34, 0.30))
    stair_body.add_child(stair_mesh)
    var stair_shape := CollisionShape3D.new()
    var stair_collision_box := BoxShape3D.new()
    stair_collision_box.size = stair_box.size
    stair_shape.shape = stair_collision_box
    stair_body.add_child(stair_shape)
    interior.add_child(stair_body)

    var stair_start_z := stair_center_z - 1.75
    for step_index in range(10):
        var tread := MeshInstance3D.new()
        tread.name = "StairTread_%02d" % step_index
        var tread_mesh := BoxMesh.new()
        tread_mesh.size = Vector3(2.55, 0.12, 0.42)
        tread.mesh = tread_mesh
        tread.material_override = _material(Color(0.56, 0.51, 0.43))
        tread.position = Vector3(-room_width * 0.22, 0.27 + float(step_index) * 0.15, stair_start_z + float(step_index) * 0.40)
        tread.add_to_group("building_stair_treads")
        interior.add_child(tread)
    _interior_box(interior, "UpperFloorLanding", Vector3(-room_width * 0.22, 1.67, stair_center_z + 2.7), Vector3(3.6, 0.2, 1.2), Color(0.43, 0.39, 0.33))
    # A compact mezzanine platform makes the stairway genuinely traversable
    # instead of ending at a decorative floating landing.
    var mezzanine_center := Vector3(-room_width * 0.18, 1.67, stair_center_z + 2.75)
    _interior_box(interior, "UpperMezzanineFloor", mezzanine_center, Vector3(4.4, 0.2, 2.8), Color(0.43, 0.39, 0.33))
    _interior_box(interior, "UpperMezzanineGuardrailNorth", mezzanine_center + Vector3(0.0, 0.65, 1.32), Vector3(4.4, 1.1, 0.12), Color(0.22, 0.25, 0.25))
    _interior_box(interior, "UpperMezzanineGuardrailWest", mezzanine_center + Vector3(-2.12, 0.65, 0.0), Vector3(0.12, 1.1, 2.8), Color(0.22, 0.25, 0.25))
    _interior_box(interior, "UpperMezzanineGuardrailEast", mezzanine_center + Vector3(2.12, 0.65, 0.0), Vector3(0.12, 1.1, 2.8), Color(0.22, 0.25, 0.25))
    _room_sign(interior, "Upper Level", mezzanine_center + Vector3(0.0, 1.2, 1.15))
    for side in [-1.0, 1.0]:
        var rail := MeshInstance3D.new()
        var rail_mesh := BoxMesh.new()
        rail_mesh.size = Vector3(0.12, 0.12, 4.4)
        rail.mesh = rail_mesh
        rail.position = Vector3(-room_width * 0.22 + side * 1.34, 1.0, stair_center_z)
        rail.rotation.x = stair_angle
        rail.material_override = _material(Color(0.20, 0.22, 0.22))
        interior.add_child(rail)

    if _is_shop_building(label):
        var counter_position := Vector3(1.0, 0.62, room_depth * 0.15)
        var counter_body := _interior_box(interior, "ShopCounterVisual", counter_position, Vector3(4.2, 1.0, 0.9), Color(0.34, 0.22, 0.13))
        if _place_interior_asset(interior, "res://assets/external/packs/office-lobby-and-facilities/office-lobby-and-facilities-coffee-point-557fed7a.glb", "ReadyMadeShopCounter", Vector3(1.0, 0.0, room_depth * 0.15), 1.2, 4.2):
            _hide_interior_placeholder(counter_body)
        for shelf_index in range(3):
            var shelf_position := Vector3(room_width * 0.34, 1.15, -room_depth * 0.30 + float(shelf_index) * 2.0)
            var shelf_body := _interior_box(interior, "ShopShelf_%02d" % shelf_index, shelf_position, Vector3(0.55, 2.1, 1.5), Color(0.40, 0.34, 0.25))
            if _place_interior_asset(interior, "res://assets/external/packs/office-lobby-and-facilities/office-lobby-and-facilities-cleaners-store-shelving-907f7a98.glb", "ReadyMadeShopShelf_%02d" % shelf_index, Vector3(shelf_position.x, 0.0, shelf_position.z), 2.0, 1.5):
                _hide_interior_placeholder(shelf_body)
        var counter := Area3D.new()
        counter.name = "ShopCounterInteraction"
        counter.add_to_group("shop_counters")
        counter.set_script(load("res://scripts/shop_counter.gd"))
        counter.set("shop_name", label)
        counter.collision_layer = 8
        counter.collision_mask = 0
        counter.monitoring = false
        counter.monitorable = false
        counter.position = Vector3(1.0, 1.1, room_depth * 0.15 - 0.7)
        var counter_shape := CollisionShape3D.new()
        var counter_box := BoxShape3D.new()
        counter_box.size = Vector3(4.4, 2.2, 1.4)
        counter_shape.shape = counter_box
        counter.add_child(counter_shape)
        interior.add_child(counter)
    else:
        var desk_position := Vector3(room_width * 0.20, 0.58, -room_depth * 0.18)
        var desk_body := _interior_box(interior, "InteriorServiceDesk", desk_position, Vector3(3.2, 0.9, 1.0), Color(0.34, 0.25, 0.18))
        if _place_interior_asset(interior, "res://assets/external/packs/bedroom-and-living-room-furniture/bedroom-and-living-room-furniture-desk-writing-2f6be817.glb", "ReadyMadeServiceDesk", Vector3(desk_position.x, 0.0, desk_position.z), 0.9, 2.8):
            _hide_interior_placeholder(desk_body)
        var chair_position := Vector3(desk_position.x, 0.5, desk_position.z + 1.35)
        var chair_body := _interior_box(interior, "InteriorDeskChair", chair_position, Vector3(0.9, 1.0, 0.9), Color(0.22, 0.24, 0.24))
        if _place_interior_asset(interior, "res://assets/external/packs/bedroom-and-living-room-furniture/bedroom-and-living-room-furniture-desk-task-chair-e1320da0.glb", "ReadyMadeDeskChair", Vector3(chair_position.x, 0.0, chair_position.z), 1.0, 0.95):
            _hide_interior_placeholder(chair_body)
        var bookcase_position := Vector3(room_width * 0.34, 0.9, room_depth * 0.20)
        var bookcase_body := _interior_box(interior, "InteriorBookcase", bookcase_position, Vector3(1.3, 1.8, 0.55), Color(0.35, 0.25, 0.17))
        if _place_interior_asset(interior, "res://assets/external/packs/bedroom-and-living-room-furniture/bedroom-and-living-room-furniture-bookcase-5-shelf-8af13000.glb", "ReadyMadeBookcase", Vector3(bookcase_position.x, 0.0, bookcase_position.z), 1.8, 1.3):
            _hide_interior_placeholder(bookcase_body)
        var sofa_position := Vector3(room_width * 0.10, 0.5, room_depth * 0.20)
        var sofa_body := _interior_box(interior, "InteriorSofa", sofa_position, Vector3(2.4, 1.0, 1.0), Color(0.29, 0.31, 0.30))
        if _place_interior_asset(interior, "res://assets/external/packs/bedroom-and-living-room-furniture/bedroom-and-living-room-furniture-sofa-two-seat-904fa140.glb", "ReadyMadeSofa", Vector3(sofa_position.x, 0.0, sofa_position.z), 1.0, 2.4):
            _hide_interior_placeholder(sofa_body)
    _add_category_specific_rooms(interior, label, category, room_width, room_depth)
    _add_category_ready_made_assets(interior, category, room_width, room_depth)
    if _is_passenger_airport_terminal(label):
        interior.set_meta("room_names", ["Departures Hall", "Check-in", "Security Screening", "Immigration", "Boarding Gates", "Arrivals Hall", "Baggage Reclaim", "Customs"])
        _add_airport_terminal_assets(interior, label, room_width, room_depth)
    _add_interior_lighting(interior, category)
    _add_facility_interaction(interior, label, category, room_width, room_depth)
    _add_facility_navigation_points(interior, room_width, room_depth)
    return interior

func _is_passenger_airport_terminal(label: String) -> bool:
    var normalized_label := label.to_lower()
    return normalized_label.contains("mwangaza international airport terminal") or normalized_label.contains("passenger terminal")

func _interior_category(label: String) -> String:
    var value := label.to_lower()
    var district_kind := str(district_data.get("kind", "")).to_lower()
    if value.contains("fire") or value.contains("rescue") or value.contains("ambulance") or value.contains("medical response"):
        return "emergency"
    if value.contains("police") or district_kind == "emergency":
        return "police"
    if value.contains("military") or value.contains("defence") or value.contains("barrack") or district_kind == "military":
        return "military"
    if value.contains("hospital") or value.contains("clinic") or value.contains("medical") or district_kind == "health":
        return "health"
    if value.contains("school") or value.contains("college") or value.contains("university") or district_kind == "education":
        return "education"
    if value.contains("hotel") or value.contains("lodge") or value.contains("guest") or value.contains("restaurant") or district_kind == "hospitality":
        return "hospitality"
    if value.contains("cargo") or value.contains("freight") or value.contains("warehouse"):
        return "industrial"
    if value.contains("administration") or value.contains("airline office") or value.contains("crew") or value.contains("staff"):
        return "office"
    if value.contains("barn") or value.contains("farm") or value.contains("factory") or value.contains("warehouse") or value.contains("workshop") or value.contains("motor") or value.contains("hangar") or district_kind in ["industrial", "logistics"]:
        return "industrial"
    if value.contains("market") or value.contains("shop") or value.contains("store") or value.contains("grocery") or value.contains("supermarket") or value.contains("arcade"):
        return "retail"
    if value.contains("house") or value.contains("home") or value.contains("apartment") or district_kind in ["high_residential", "middle_residential", "informal", "rural", "outskirts"]:
        return "residential"
    if value.contains("terminal") or value.contains("airport") or district_kind in ["transport", "airport"]:
        return "transport"
    if value.contains("arena") or value.contains("gymnasium") or value.contains("sports") or district_kind == "sports":
        return "recreation"
    if district_kind == "market":
        return "retail"
    if value.contains("government") or value.contains("presidential") or value.contains("ministry") or value.contains("administration") or district_kind == "government":
        return "government"
    if value.contains("bank") or district_kind == "finance":
        return "finance"
    return "office"

func _room_names_for_category(category: String) -> Array[String]:
    match category:
        "government": return ["Public Reception", "Administrative Offices", "Records and Conference Room"]
        "police": return ["Police Reception", "Officer Workspace", "Interview and Processing Room"]
        "emergency": return ["Fire Dispatch", "Crew and Welfare", "Appliance and Equipment Bay"]
        "military": return ["Command Briefing", "Barracks and Welfare", "Equipment Stores"]
        "health": return ["Patient Reception", "Consultation and Examination", "Ward and Nurses Station"]
        "education": return ["Classroom", "Learning Resource Library", "Staff and Laboratory Area"]
        "hospitality": return ["Guest Reception", "Lounge and Dining", "Guest Room"]
        "residential": return ["Living Room", "Kitchen and Dining", "Bedroom and Bathroom"]
        "industrial": return ["Workshop Bay", "Parts and Storage", "Staff Office"]
        "transport": return ["Ticketing Hall", "Passenger Waiting", "Operations Office"]
        "recreation": return ["Public Reception", "Sports Hall", "Changing and Welfare Rooms"]
        "retail": return ["Sales Floor", "Service Counter", "Stock Shelves"]
        "finance": return ["Banking Hall", "Customer Service", "Records Office"]
        _: return ["Reception", "Work Area", "Meeting and Records"]

func _add_category_specific_rooms(interior: Node3D, label: String, category: String, room_width: float, room_depth: float) -> void:
    var partition_color := Color(0.66, 0.68, 0.65)
    var floor_z := room_depth * 0.08
    # Two short partitions create distinct, navigable zones while preserving
    # a wide central circulation aisle from the entrance to the rear rooms.
    if category in ["government", "police", "emergency", "military", "health", "education", "finance", "office", "recreation"]:
        var partition_x := room_width * 0.22
        _interior_box(interior, "RoomDividerNorth", Vector3(partition_x, 1.55, -room_depth * 0.22), Vector3(0.18, 3.1, room_depth * 0.34), partition_color)
        _interior_box(interior, "RoomDividerSouth", Vector3(-partition_x, 1.55, room_depth * 0.27), Vector3(0.18, 3.1, room_depth * 0.32), partition_color)
    elif category in ["hospitality", "residential"]:
        _interior_box(interior, "PrivateRoomPartition", Vector3(room_width * 0.18, 1.5, room_depth * 0.25), Vector3(0.16, 3.0, room_depth * 0.42), partition_color)
        _interior_box(interior, "KitchenDivider", Vector3(-room_width * 0.28, 1.5, -room_depth * 0.12), Vector3(room_width * 0.34, 3.0, 0.16), partition_color)
    elif category == "industrial":
        _interior_box(interior, "WorkshopSafetyPartition", Vector3(-room_width * 0.30, 1.5, 0.0), Vector3(0.16, 3.0, room_depth * 0.68), Color(0.43, 0.47, 0.43))

    match category:
        "government":
            _interior_box(interior, "PublicReceptionCounter", Vector3(0.0, 0.58, -room_depth * 0.18), Vector3(4.2, 1.05, 0.85), Color(0.30, 0.24, 0.18))
            _interior_box(interior, "ConferenceTable", Vector3(0.0, 0.48, room_depth * 0.29), Vector3(4.8, 0.12, 1.8), Color(0.30, 0.22, 0.15))
            _interior_box(interior, "RecordsCabinet", Vector3(room_width * 0.36, 1.0, room_depth * 0.28), Vector3(0.75, 2.0, 2.4), Color(0.38, 0.34, 0.28))
        "emergency":
            _interior_box(interior, "FireDispatchCounter", Vector3(0.0, 0.58, -room_depth * 0.18), Vector3(3.6, 1.0, 0.9), Color(0.62, 0.24, 0.16))
            _interior_box(interior, "FireCrewBench", Vector3(-room_width * 0.28, 0.48, room_depth * 0.25), Vector3(2.4, 0.16, 0.7), Color(0.28, 0.30, 0.29))
            _interior_box(interior, "FireEquipmentRack", Vector3(room_width * 0.34, 1.1, room_depth * 0.22), Vector3(0.7, 2.2, 2.8), Color(0.60, 0.20, 0.14))
        "recreation":
            _interior_box(interior, "SportsReceptionCounter", Vector3(0.0, 0.58, -room_depth * 0.18), Vector3(3.8, 1.0, 0.9), Color(0.26, 0.34, 0.28))
            _interior_box(interior, "SportsEquipmentStore", Vector3(room_width * 0.34, 1.0, room_depth * 0.24), Vector3(0.75, 2.0, 2.4), Color(0.34, 0.39, 0.31))
            _interior_box(interior, "ChangingBench", Vector3(-room_width * 0.28, 0.45, room_depth * 0.26), Vector3(2.2, 0.12, 0.65), Color(0.34, 0.32, 0.28))
        "police":
            _interior_box(interior, "OfficerProcessingDesk", Vector3(0.0, 0.55, -room_depth * 0.16), Vector3(3.5, 1.0, 0.9), Color(0.22, 0.27, 0.29))
            _interior_box(interior, "InterviewTable", Vector3(-room_width * 0.27, 0.48, room_depth * 0.28), Vector3(2.1, 0.12, 1.2), Color(0.30, 0.26, 0.20))
            for bar_index in range(5):
                _interior_box(interior, "HoldingCellBar_%02d" % bar_index, Vector3(room_width * 0.34, 1.35, room_depth * 0.12 + float(bar_index) * 0.48), Vector3(0.07, 2.7, 0.07), Color(0.25, 0.29, 0.30))
            _interior_box(interior, "HoldingCellHeader", Vector3(room_width * 0.34, 2.7, room_depth * 0.12 + 0.96), Vector3(0.12, 0.12, 2.0), Color(0.25, 0.29, 0.30))
        "military":
            _interior_box(interior, "CommandBriefingTable", Vector3(0.0, 0.52, -room_depth * 0.12), Vector3(4.6, 0.14, 1.8), Color(0.24, 0.28, 0.22))
            for bunk_index in range(2):
                _interior_box(interior, "BarracksBunk_%d" % bunk_index, Vector3(room_width * 0.34, 0.48, -room_depth * 0.24 + float(bunk_index) * 3.2), Vector3(1.8, 0.72, 2.4), Color(0.34, 0.39, 0.31))
            _interior_box(interior, "EquipmentLocker", Vector3(-room_width * 0.34, 1.0, room_depth * 0.30), Vector3(0.85, 2.0, 2.2), Color(0.26, 0.31, 0.27))
        "health":
            _interior_box(interior, "NursesStation", Vector3(0.0, 0.56, -room_depth * 0.18), Vector3(3.6, 1.0, 0.9), Color(0.77, 0.79, 0.75))
            for bed_index in range(2):
                _interior_box(interior, "ExaminationBed_%d" % bed_index, Vector3(room_width * 0.31, 0.38, -room_depth * 0.02 + float(bed_index) * 3.4), Vector3(1.25, 0.55, 2.25), Color(0.82, 0.84, 0.81))
            _interior_box(interior, "MedicalSupplyCabinet", Vector3(-room_width * 0.34, 1.0, room_depth * 0.29), Vector3(0.72, 2.0, 2.0), Color(0.78, 0.80, 0.76))
        "education":
            for row_index in range(3):
                for seat_index in range(2):
                    _interior_box(interior, "ClassroomDesk_%d_%d" % [row_index, seat_index], Vector3(-room_width * 0.22 + float(seat_index) * room_width * 0.42, 0.48, -room_depth * 0.02 + float(row_index) * 2.4), Vector3(1.35, 0.12, 0.65), Color(0.43, 0.31, 0.20))
            _interior_box(interior, "TeacherBoard", Vector3(0.0, 1.8, room_depth * 0.40), Vector3(3.8, 1.15, 0.08), Color(0.12, 0.20, 0.17))
            _interior_box(interior, "LibraryShelving", Vector3(room_width * 0.36, 1.1, -room_depth * 0.24), Vector3(0.55, 2.1, 3.4), Color(0.35, 0.26, 0.18))
        "hospitality":
            _interior_box(interior, "HotelReceptionDesk", Vector3(0.0, 0.58, -room_depth * 0.17), Vector3(3.8, 1.05, 0.9), Color(0.36, 0.27, 0.18))
            _interior_box(interior, "DiningTable", Vector3(-room_width * 0.28, 0.48, room_depth * 0.28), Vector3(2.4, 0.12, 1.4), Color(0.38, 0.28, 0.18))
            _interior_box(interior, "GuestBed", Vector3(room_width * 0.31, 0.35, room_depth * 0.27), Vector3(2.0, 0.45, 2.5), Color(0.76, 0.72, 0.64))
        "residential":
            _interior_box(interior, "LivingRoomCoffeeTable", Vector3(-room_width * 0.27, 0.42, -room_depth * 0.12), Vector3(1.5, 0.12, 0.9), Color(0.37, 0.27, 0.18))
            _interior_box(interior, "BedroomBed", Vector3(room_width * 0.30, 0.35, room_depth * 0.27), Vector3(2.0, 0.45, 2.5), Color(0.73, 0.70, 0.64))
            _interior_box(interior, "KitchenWorktop", Vector3(-room_width * 0.31, 0.9, room_depth * 0.27), Vector3(2.8, 0.12, 0.7), Color(0.50, 0.49, 0.44))
            _interior_box(interior, "BathroomFixture", Vector3(room_width * 0.34, 0.35, -room_depth * 0.28), Vector3(0.65, 0.65, 0.85), Color(0.82, 0.83, 0.79))
        "industrial":
            _interior_box(interior, "WorkshopWorkBench", Vector3(0.0, 0.62, -room_depth * 0.18), Vector3(4.0, 1.2, 1.0), Color(0.34, 0.30, 0.23))
            _interior_box(interior, "PartsStorageRack", Vector3(room_width * 0.34, 1.1, room_depth * 0.25), Vector3(0.65, 2.2, 3.0), Color(0.33, 0.37, 0.36))
            _interior_box(interior, "LoadingBayMarking", Vector3(-room_width * 0.27, 0.02, room_depth * 0.29), Vector3(2.6, 0.03, 2.2), Color(0.83, 0.66, 0.24))
        "transport":
            _interior_box(interior, "TicketCounter", Vector3(0.0, 0.58, -room_depth * 0.18), Vector3(4.4, 1.0, 0.9), Color(0.24, 0.32, 0.34))
            for bench_index in range(2):
                _interior_box(interior, "PassengerBench_%d" % bench_index, Vector3(-room_width * 0.30, 0.48, room_depth * 0.12 + float(bench_index) * 2.6), Vector3(2.4, 0.16, 0.72), Color(0.29, 0.33, 0.35))
            _interior_box(interior, "OperationsBoard", Vector3(room_width * 0.32, 1.6, room_depth * 0.32), Vector3(2.2, 1.2, 0.08), Color(0.12, 0.21, 0.24))
        "retail":
            _interior_box(interior, "RetailStockIsland", Vector3(-room_width * 0.28, 1.0, room_depth * 0.05), Vector3(0.6, 1.8, 3.2), Color(0.43, 0.36, 0.25))
        "finance":
            _interior_box(interior, "BankTellerCounter", Vector3(0.0, 0.62, -room_depth * 0.18), Vector3(4.4, 1.1, 0.9), Color(0.27, 0.32, 0.31))
            _interior_box(interior, "CustomerQueueDivider", Vector3(0.0, 0.55, room_depth * 0.12), Vector3(2.8, 0.9, 0.10), Color(0.36, 0.39, 0.37))
            _interior_box(interior, "BankRecordsCabinet", Vector3(room_width * 0.34, 1.0, room_depth * 0.28), Vector3(0.75, 2.0, 2.2), Color(0.32, 0.36, 0.35))
            _interior_box(interior, "BankCustomerWritingDesk", Vector3(-room_width * 0.30, 0.58, room_depth * 0.28), Vector3(2.4, 0.9, 0.85), Color(0.30, 0.34, 0.33))
    _room_sign(interior, _room_names_for_category(category)[0], Vector3(0.0, 3.05, -room_depth * 0.42))
    interior.set_meta("category_layout_complete", true)

func _add_category_ready_made_assets(interior: Node3D, category: String, room_width: float, room_depth: float) -> void:
    # The imported CC0 collections below are real GLBs with Godot import
    # sidecars; these are additional to the four shared core furniture models.
    match category:
        "residential":
            _place_interior_asset(interior, "res://assets/external/packs/bedroom-and-living-room-furniture/bedroom-and-living-room-furniture-double-bed-upholster-4c7d1e0e.glb", "ReadyMadeResidentialBed", Vector3(room_width * 0.28, 0.0, room_depth * 0.30), 1.1, 2.8)
            _place_interior_asset(interior, "res://assets/external/packs/bedroom-and-living-room-furniture/bedroom-and-living-room-furniture-wardrobe-2-door-de288b64.glb", "ReadyMadeResidentialWardrobe", Vector3(-room_width * 0.34, 0.0, room_depth * 0.30), 2.0, 1.5)
            _place_interior_asset(interior, "res://assets/external/packs/fitted-kitchen-and-bathroom-builder/fitted-kitchen-and-bathroom-builder-base-800-853beeb9.glb", "ReadyMadeResidentialKitchenUnit", Vector3(-room_width * 0.30, 0.0, -room_depth * 0.28), 1.0, 2.8)
            _place_interior_asset(interior, "res://assets/external/packs/fitted-kitchen-and-bathroom-builder/fitted-kitchen-and-bathroom-builder-wc-unit-60520db4.glb", "ReadyMadeResidentialBathroomFixture", Vector3(room_width * 0.34, 0.0, -room_depth * 0.28), 0.9, 1.2)
        "hospitality":
            _place_interior_asset(interior, "res://assets/external/packs/bedroom-and-living-room-furniture/bedroom-and-living-room-furniture-double-bed-upholster-4c7d1e0e.glb", "ReadyMadeGuestBed", Vector3(room_width * 0.28, 0.0, room_depth * 0.28), 1.1, 2.8)
            _place_interior_asset(interior, "res://assets/external/packs/restaurant-kitchen-and-dining/restaurant-kitchen-and-dining-service-counter-77fd2e19.glb", "ReadyMadeHotelServiceCounter", Vector3(0.0, 0.0, -room_depth * 0.25), 1.1, 3.4)
            _place_interior_asset(interior, "res://assets/external/packs/restaurant-kitchen-and-dining/restaurant-kitchen-and-dining-side-chair-634bf42c.glb", "ReadyMadeDiningChair", Vector3(-room_width * 0.30, 0.0, room_depth * 0.28), 0.9, 1.1)
            _place_interior_asset(interior, "res://assets/external/packs/restaurant-kitchen-and-dining/restaurant-kitchen-and-dining-prep-table-21e16598.glb", "ReadyMadeRestaurantPrepTable", Vector3(-room_width * 0.28, 0.0, -room_depth * 0.30), 1.0, 3.0)
            _place_interior_asset(interior, "res://assets/external/packs/restaurant-kitchen-and-dining/restaurant-kitchen-and-dining-prep-sink-58aded03.glb", "ReadyMadeRestaurantPrepSink", Vector3(room_width * 0.30, 0.0, -room_depth * 0.30), 1.0, 1.8)
        "military":
            _place_interior_asset(interior, "res://assets/external/packs/bedroom-and-living-room-furniture/bedroom-and-living-room-furniture-bunk-bed-twin-1f611645.glb", "ReadyMadeBarracksBunk", Vector3(room_width * 0.30, 0.0, room_depth * 0.28), 1.9, 2.8)
            _place_interior_asset(interior, "res://assets/external/packs/bedroom-and-living-room-furniture/bedroom-and-living-room-furniture-wardrobe-2-door-de288b64.glb", "ReadyMadeBarracksLocker", Vector3(-room_width * 0.34, 0.0, room_depth * 0.28), 2.0, 1.5)
        "health":
            _place_interior_asset(interior, "res://assets/external/packs/bedroom-and-living-room-furniture/bedroom-and-living-room-furniture-single-bed-timber-bf8bfbfb.glb", "ReadyMadePatientBed", Vector3(room_width * 0.30, 0.0, room_depth * 0.25), 1.0, 2.6)
            _place_interior_asset(interior, "res://assets/external/packs/office-lobby-and-facilities/office-lobby-and-facilities-lobby-armchair-b7009456.glb", "ReadyMadeClinicWaitingChair", Vector3(-room_width * 0.30, 0.0, room_depth * 0.25), 1.0, 1.3)
        "government", "police", "emergency", "finance", "office":
            _place_interior_asset(interior, "res://assets/external/packs/office-lobby-and-facilities/office-lobby-and-facilities-lobby-armchair-b7009456.glb", "ReadyMadePublicWaitingChair", Vector3(-room_width * 0.30, 0.0, room_depth * 0.28), 1.0, 1.3)
            _place_interior_asset(interior, "res://assets/external/packs/office-lobby-and-facilities/office-lobby-and-facilities-magazine-rack-e7ba6895.glb", "ReadyMadePublicInformationRack", Vector3(room_width * 0.34, 0.0, room_depth * 0.28), 1.6, 1.2)
        "education":
            _place_interior_asset(interior, "res://assets/external/packs/office-lobby-and-facilities/office-lobby-and-facilities-canteen-bench-90709384.glb", "ReadyMadeSchoolCommonBench", Vector3(-room_width * 0.30, 0.0, room_depth * 0.28), 0.8, 2.8)
            _place_interior_asset(interior, "res://assets/external/packs/bedroom-and-living-room-furniture/bedroom-and-living-room-furniture-desk-writing-2f6be817.glb", "ReadyMadeTeacherDesk", Vector3(room_width * 0.30, 0.0, room_depth * 0.28), 0.9, 2.8)
            _place_interior_asset(interior, "res://assets/external/packs/japanese-school-and-city-street/japanese-school-and-city-street-student-desk-9e5d008a.glb", "ReadyMadeStudentDesk", Vector3(-room_width * 0.25, 0.0, -room_depth * 0.28), 0.9, 1.4)
            _place_interior_asset(interior, "res://assets/external/packs/japanese-school-and-city-street/japanese-school-and-city-street-student-chair-826ccbf4.glb", "ReadyMadeStudentChair", Vector3(-room_width * 0.05, 0.0, -room_depth * 0.28), 0.9, 0.9)
            _place_interior_asset(interior, "res://assets/external/packs/japanese-school-and-city-street/japanese-school-and-city-street-lectern-f8b909de.glb", "ReadyMadeClassroomLectern", Vector3(0.0, 0.0, room_depth * 0.34), 1.2, 1.3)
        "transport":
            _place_interior_asset(interior, "res://assets/external/packs/office-lobby-and-facilities/office-lobby-and-facilities-tripod-turnstile-fbbdb7fc.glb", "ReadyMadePassengerTurnstile", Vector3(room_width * 0.30, 0.0, -room_depth * 0.12), 1.2, 1.5)
            _place_interior_asset(interior, "res://assets/external/packs/office-lobby-and-facilities/office-lobby-and-facilities-queue-post-belt-3388b708.glb", "ReadyMadePassengerQueuePost", Vector3(-room_width * 0.30, 0.0, -room_depth * 0.12), 1.0, 1.0)
        "industrial":
            _place_interior_asset(interior, "res://assets/external/packs/restaurant-kitchen-and-dining/restaurant-kitchen-and-dining-prep-table-21e16598.glb", "ReadyMadeWorkshopPreparationBench", Vector3(0.0, 0.0, room_depth * 0.30), 1.0, 3.0)
        "finance":
            _place_interior_asset(interior, "res://assets/external/packs/bedroom-and-living-room-furniture/bedroom-and-living-room-furniture-desk-writing-2f6be817.glb", "ReadyMadeBankCustomerDesk", Vector3(-room_width * 0.30, 0.0, room_depth * 0.28), 0.9, 2.4)
            _place_interior_asset(interior, "res://assets/external/packs/bedroom-and-living-room-furniture/bedroom-and-living-room-furniture-desk-task-chair-e1320da0.glb", "ReadyMadeBankCustomerChair", Vector3(-room_width * 0.30, 0.0, room_depth * 0.36), 1.0, 0.95)
            _place_interior_asset(interior, "res://assets/external/packs/office-lobby-and-facilities/office-lobby-and-facilities-magazine-rack-e7ba6895.glb", "ReadyMadeBankFormsRack", Vector3(room_width * 0.34, 0.0, room_depth * 0.28), 1.6, 1.2)
        "recreation":
            _place_interior_asset(interior, "res://assets/external/packs/office-lobby-and-facilities/office-lobby-and-facilities-lobby-armchair-b7009456.glb", "ReadyMadeSportsReceptionChair", Vector3(-room_width * 0.30, 0.0, room_depth * 0.28), 1.0, 1.3)

func _add_airport_terminal_assets(interior: Node3D, label: String, room_width: float, room_depth: float) -> void:
    var pack := "res://assets/external/packs/airport-terminal-and-ground-operations/"
    var checkin_z := -room_depth * 0.27
    for index in range(3):
        var x := -room_width * 0.30 + float(index) * room_width * 0.22
        _place_interior_asset(interior, pack + "airport-terminal-and-ground-operations-check-in-desk-ba7d92dc.glb", "AirportCheckInDesk_%02d" % index, Vector3(x,0.0,checkin_z), 1.35, 2.6)
    _place_interior_asset(interior, pack + "airport-terminal-and-ground-operations-bag-drop-unit-b308cf76.glb", "AirportBagDrop", Vector3(room_width * 0.30,0.0,checkin_z), 1.3, 1.8)
    _place_interior_asset(interior, pack + "airport-terminal-and-ground-operations-self-service-ki-70dc7b17.glb", "AirportSelfServiceKiosk", Vector3(-room_width * 0.34,0.0,-room_depth * 0.02), 1.6, 1.1)
    _place_interior_asset(interior, pack + "airport-terminal-and-ground-operations-security-lane-cf25b289.glb", "AirportSecurityLaneWest", Vector3(-room_width * 0.25,0.0,0.0), 1.7, 3.2)
    _place_interior_asset(interior, pack + "airport-terminal-and-ground-operations-security-lane-cf25b289.glb", "AirportSecurityLaneEast", Vector3(room_width * 0.20,0.0,0.0), 1.7, 3.2)
    _place_interior_asset(interior, pack + "airport-terminal-and-ground-operations-gate-seating-ro-3acd8edd.glb", "AirportGateSeatingWest", Vector3(-room_width * 0.27,0.0,room_depth * 0.23), 1.1, 3.6)
    _place_interior_asset(interior, pack + "airport-terminal-and-ground-operations-gate-seating-ro-f5ea1800.glb", "AirportGateSeatingEast", Vector3(room_width * 0.22,0.0,room_depth * 0.23), 1.1, 3.6)
    _place_interior_asset(interior, pack + "airport-terminal-and-ground-operations-gate-desk-b36323bf.glb", "AirportBoardingGateDesk", Vector3(0.0,0.0,room_depth * 0.37), 1.4, 2.4)
    _place_interior_asset(interior, pack + "airport-terminal-and-ground-operations-departure-board-a77781b2.glb", "AirportDeparturesBoard", Vector3(0.0,0.0,-room_depth * 0.42), 2.1, 3.2)
    _place_interior_asset(interior, pack + "airport-terminal-and-ground-operations-departure-board-f2dd52f8.glb", "AirportArrivalsBoard", Vector3(room_width * 0.30,0.0,room_depth * 0.37), 2.1, 3.2)
    _place_interior_asset(interior, pack + "airport-terminal-and-ground-operations-baggage-belt-mo-c0ca14ec.glb", "AirportBaggageHandlingBelt", Vector3(-room_width * 0.30,0.0,room_depth * 0.39), 1.2, 3.0)
    _place_interior_asset(interior, pack + "airport-terminal-and-ground-operations-reclaim-carouse-67c68a17.glb", "AirportBaggageReclaimCarousel", Vector3(0.0,0.0,room_depth * 0.10), 1.3, 4.0)
    _room_sign(interior, "Departures / Check In", Vector3(0.0,2.6,-room_depth * 0.40))
    _room_sign(interior, "Arrivals / Baggage Reclaim", Vector3(0.0,2.6,room_depth * 0.40))
    _airport_terminal_interaction(interior, label, "CheckIn", Vector3(-room_width * 0.28,1.0,-room_depth * 0.18))
    _airport_terminal_interaction(interior, label, "SecurityScreening", Vector3(-room_width * 0.05,1.0,-room_depth * 0.02))
    _airport_terminal_interaction(interior, label, "Immigration", Vector3(room_width * 0.26,1.0,-room_depth * 0.02))
    _airport_terminal_interaction(interior, label, "BoardingGate", Vector3(room_width * 0.25,1.0,room_depth * 0.24))
    _airport_terminal_interaction(interior, label, "BaggageClaim", Vector3(-room_width * 0.25,1.0,room_depth * 0.30))
    _airport_terminal_interaction(interior, label, "Customs", Vector3(0.0,1.0,room_depth * 0.40))

func _airport_terminal_interaction(interior: Node3D, label: String, role: String, at: Vector3) -> void:
    var point := Area3D.new()
    point.name = "AirportService_" + role
    point.set_script(load("res://scripts/facility_interaction.gd"))
    point.set("facility_name", label)
    point.set("interaction_role", role)
    point.add_to_group("facility_interaction_points")
    point.collision_layer = 8
    point.collision_mask = 0
    point.monitoring = false
    point.monitorable = true
    point.position = at
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(2.2,2.0,2.2)
    shape.shape = box
    point.add_child(shape)
    interior.add_child(point)

func _room_sign(parent: Node3D, text_value: String, at: Vector3) -> void:
    var sign := Label3D.new()
    sign.name = "RoomSign_" + text_value.to_snake_case()
    sign.text = text_value.to_upper()
    sign.font_size = 24
    sign.pixel_size = 0.009
    sign.position = at
    sign.modulate = Color(0.95, 0.90, 0.75)
    sign.add_to_group("interior_room_signs")
    parent.add_child(sign)

func _add_interior_lighting(interior: Node3D, category: String) -> void:
    var light := OmniLight3D.new()
    light.name = "FacilityCeilingLight"
    light.position = Vector3(0.0, 3.0, 0.0)
    light.light_color = Color(0.84, 0.91, 1.0) if category in ["health", "police", "finance"] else Color(1.0, 0.86, 0.68)
    light.light_energy = 1.15
    light.omni_range = 15.0
    light.shadow_enabled = false
    interior.add_child(light)

func _add_facility_interaction(interior: Node3D, label: String, category: String, room_width: float, room_depth: float) -> void:
    if category == "retail":
        return # Shops retain their existing live counter interaction.
    if _is_passenger_airport_terminal(label):
        return # Passenger terminals use dedicated check-in, security, immigration, gate, baggage and customs stations.
    var role := "Reception"
    match category:
        "government": role = "Records"
        "police": role = "Processing"
        "military": role = "Briefing"
        "emergency": role = "Dispatch"
        "health": role = "Consultation"
        "education": role = "Classroom"
        "hospitality": role = "GuestServices"
        "residential": role = "Residential"
        "industrial": role = "Workshop"
        "transport": role = "Ticketing"
        "finance": role = "Banking"
        "recreation": role = "SportsServices"
        "office": role = "Reception"
    var point := Area3D.new()
    point.name = "FacilityServiceInteraction"
    point.set_script(load("res://scripts/facility_interaction.gd"))
    point.set("facility_name", label)
    point.set("interaction_role", role)
    point.add_to_group("facility_interaction_points")
    point.collision_layer = 8
    point.collision_mask = 0
    point.position = Vector3(-room_width * 0.28, 1.0, room_depth * 0.30)
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(2.0, 2.0, 2.0)
    shape.shape = box
    point.add_child(shape)
    interior.add_child(point)

func _add_facility_navigation_points(interior: Node3D, room_width: float, room_depth: float) -> void:
    var positions := [
        Vector3(0.0, 0.1, -room_depth * 0.30),
        Vector3(room_width * 0.20, 0.1, 0.0),
        Vector3(-room_width * 0.20, 0.1, room_depth * 0.30)
    ]
    for index in range(positions.size()):
        var marker := Marker3D.new()
        marker.name = "FacilityNavigationPoint_%02d" % index
        marker.position = positions[index]
        marker.add_to_group("facility_npc_navigation_points")
        interior.add_child(marker)

func _place_interior_asset(parent: Node3D, path: String, label: String, local_position: Vector3, target_height: float, max_horizontal: float) -> bool:
    if not ResourceLoader.exists(path):
        failed_asset_paths.append(path)
        push_warning("Interior furniture asset missing: " + path)
        return false
    var packed := load(path) as PackedScene
    if packed == null:
        failed_asset_paths.append(path)
        push_warning("Interior furniture asset did not import as a PackedScene: " + path)
        return false
    var model_root := packed.instantiate() as Node3D
    if model_root == null:
        failed_asset_paths.append(path)
        return false
    var bounds: AABB = MeshBoundsUtils.get_local_bounds(model_root)
    if bounds.size.y <= 0.01:
        failed_asset_paths.append(path)
        model_root.queue_free()
        return false
    var material_surface_count := 0
    var imported_meshes := model_root.find_children("*", "MeshInstance3D", true, false)
    if model_root is MeshInstance3D:
        imported_meshes.append(model_root)
    for imported_mesh_candidate in imported_meshes:
        var imported_mesh := imported_mesh_candidate as MeshInstance3D
        if imported_mesh.mesh == null:
            continue
        for surface_index in range(imported_mesh.mesh.get_surface_count()):
            if imported_mesh.get_active_material(surface_index) != null:
                material_surface_count += 1
    if material_surface_count == 0:
        failed_asset_paths.append(path)
        model_root.queue_free()
        return false
    var horizontal_size := maxf(bounds.size.x, bounds.size.z)
    var scale_factor := minf(target_height / bounds.size.y, max_horizontal / maxf(horizontal_size, 0.01))
    model_root.name = label
    model_root.scale = Vector3.ONE * scale_factor
    model_root.position = local_position + Vector3(
        -(bounds.position.x + bounds.size.x * 0.5) * scale_factor,
        -bounds.position.y * scale_factor,
        -(bounds.position.z + bounds.size.z * 0.5) * scale_factor
    )
    model_root.add_to_group("interior_ready_made_assets")
    model_root.set_meta("asset_path", path)
    parent.add_child(model_root)
    _apply_visibility_range(model_root, 100.0)
    return true

func _is_shop_building(label: String) -> bool:
    var lowered := label.to_lower()
    return lowered.contains("market") or lowered.contains("shop") or lowered.contains("store") or lowered.contains("grocery") or lowered.contains("supermarket") or lowered.contains("arcade")

func _hide_interior_placeholder(body: StaticBody3D) -> void:
    if body == null or body.get_child_count() == 0:
        return
    var visual := body.get_child(0) as MeshInstance3D
    if visual != null:
        visual.visible = false

func _interior_box(parent: Node3D, label: String, local_position: Vector3, dimensions: Vector3, color: Color) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.name = label
    body.add_to_group("building_interior_geometry")
    body.collision_layer = 0
    body.collision_mask = 0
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
    parent.add_child(body)
    return body

func _build_accessibility_ramp(label: String, local_x: float, entrance_z: float, width: float) -> void:
    var ramp := StaticBody3D.new()
    ramp.name = label.replace(" ", "") + "AccessibleEntranceRamp"
    ramp.add_to_group("building_accessibility_ramps")
    ramp.position = Vector3(local_x, 0.0, entrance_z - 0.9)
    ramp.rotation.x = -atan2(0.15, 1.8)
    ramp.collision_layer = 1
    ramp.collision_mask = 1
    var ramp_mesh := MeshInstance3D.new()
    var ramp_box := BoxMesh.new()
    ramp_box.size = Vector3(width, 0.16, 1.8)
    ramp_mesh.mesh = ramp_box
    ramp_mesh.material_override = _material(Color(0.56, 0.55, 0.50))
    ramp.add_child(ramp_mesh)
    var ramp_shape := CollisionShape3D.new()
    var ramp_collision_box := BoxShape3D.new()
    ramp_collision_box.size = ramp_box.size
    ramp_shape.shape = ramp_collision_box
    ramp.add_child(ramp_shape)
    add_child(ramp)

func _add_building_collision_piece(parent: StaticBody3D, piece_name: String, local_offset: Vector3, dimensions: Vector3) -> void:
    var collision := CollisionShape3D.new()
    collision.name = piece_name
    var shape := BoxShape3D.new()
    shape.size = dimensions
    collision.shape = shape
    collision.position = local_offset
    parent.add_child(collision)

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
    if MeshBoundsUtils.sanitize_meshes(instance) <= 0:
        failed_asset_paths.append(path)
        instance.free()
        push_warning("District prop has no renderable meshes: " + path)
        return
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
    var water_shader := Shader.new()
    water_shader.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;
void fragment() {
    vec2 uv = UV;
    float ripple = sin(uv.x * 34.0 + TIME * 0.55) * 0.018 + cos(uv.y * 21.0 - TIME * 0.38) * 0.014;
    ALBEDO = vec3(0.08, 0.27, 0.34) + vec3(ripple);
    ROUGHNESS = 0.24;
    METALLIC = 0.04;
    ALPHA = 0.88;
}
"""
    var water_shader_material := ShaderMaterial.new()
    water_shader_material.shader = water_shader
    water.material_override = water_shader_material
    add_child(water)
    var water_volume := Area3D.new()
    water_volume.name = "MwangazaRiverWaterVolume"
    water_volume.add_to_group("water_areas")
    water_volume.collision_layer = 0
    water_volume.collision_mask = 1
    var water_shape := CollisionShape3D.new()
    var water_box := BoxShape3D.new()
    water_box.size = Vector3(90.0, 2.0, 13.0)
    water_shape.shape = water_box
    water_shape.position = Vector3(0.0, -0.7, 70.0)
    water_volume.add_child(water_shape)
    add_child(water_volume)
    _road_visual(Vector3(0.0,0.08,61.5), Vector3(90.0,0.14,1.2), Color(0.36,0.39,0.31))
    _road_visual(Vector3(0.0,0.08,78.5), Vector3(90.0,0.14,1.2), Color(0.36,0.39,0.31))
    _build_pedestrian_bridge_over_river()
    _build_vehicle_bridge_over_river()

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
            trunk.add_to_group("wind_vegetation")
            add_child(trunk)
            var crown := MeshInstance3D.new()
            var crown_mesh := SphereMesh.new()
            crown_mesh.radius = 2.0
            crown_mesh.height = 3.4
            crown.mesh = crown_mesh
            crown.position = Vector3(x,3.8,z)
            crown.material_override = tree_material
            crown.add_to_group("wind_vegetation")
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

func _build_pedestrian_bridge_over_river() -> void:
    # A continuous 4 m footbridge crosses the existing 13 m river corridor.
    # Long, shallow approach ramps meet both river banks and all segments collide.
    var south_bank := Vector3(0.0,0.0,55.0)
    var south_deck := Vector3(0.0,0.6,63.5)
    var north_deck := Vector3(0.0,0.6,76.5)
    var north_bank := Vector3(0.0,0.0,85.0)
    _bridge_segment(south_bank,south_deck,"RiverBridgeSouthApproach")
    _bridge_segment(south_deck,north_deck,"RiverBridgeDeck")
    _bridge_segment(north_deck,north_bank,"RiverBridgeNorthApproach")
    for segment in [[south_bank,south_deck],[south_deck,north_deck],[north_deck,north_bank]]:
        var start: Vector3 = segment[0]
        var finish: Vector3 = segment[1]
        var delta := finish - start
        var length := delta.length()
        var midpoint := (start + finish) * 0.5
        var slope_rotation := -atan2(delta.y,delta.z)
        for side in [-1.0,1.0]:
            var rail := StaticBody3D.new()
            rail.name = "RiverBridgePedestrianGuardrail"
            rail.position = midpoint + Vector3(side * 2.1,0.55,0.0)
            rail.rotation.x = slope_rotation
            rail.collision_layer = 1
            rail.collision_mask = 1
            rail.add_to_group("transport_bridge_barriers")
            var rail_mesh := BoxMesh.new()
            rail_mesh.size = Vector3(0.16,0.9,length)
            var rail_visual := MeshInstance3D.new()
            rail_visual.mesh = rail_mesh
            rail_visual.material_override = _material(Color(0.42,0.47,0.46))
            rail.add_child(rail_visual)
            var rail_collision := CollisionShape3D.new()
            var rail_shape := BoxShape3D.new()
            rail_shape.size = rail_mesh.size
            rail_collision.shape = rail_shape
            rail.add_child(rail_collision)
            add_child(rail)
    for z_value in [67.0,73.0]:
        var support := StaticBody3D.new()
        support.name = "RiverBridgePier"
        support.position = Vector3(0.0,0.25,z_value)
        support.collision_layer = 1
        support.collision_mask = 1
        support.add_to_group("transport_bridge_supports")
        var support_mesh := BoxMesh.new()
        support_mesh.size = Vector3(0.65,0.5,0.65)
        var support_visual := MeshInstance3D.new()
        support_visual.mesh = support_mesh
        support_visual.material_override = _material(Color(0.48,0.49,0.47))
        support.add_child(support_visual)
        var support_collision := CollisionShape3D.new()
        var support_shape := BoxShape3D.new()
        support_shape.size = support_mesh.size
        support_collision.shape = support_shape
        support.add_child(support_collision)
        add_child(support)
    _add_ready_made_truss_bridge()

func _build_vehicle_bridge_over_river() -> void:
    # A separate two-way road bridge follows the north-south collector at
    # local X=54. The shallow approaches land on the existing bank roads.
    var south_bank := Vector3(18.0,0.0,55.0)
    var south_deck := Vector3(18.0,0.6,63.5)
    var north_deck := Vector3(18.0,0.6,76.5)
    var north_bank := Vector3(18.0,0.0,85.0)
    _vehicle_bridge_segment(south_bank,south_deck,"RiverVehicleBridgeSouthApproach")
    _vehicle_bridge_segment(south_deck,north_deck,"RiverVehicleBridgeDeck")
    _vehicle_bridge_segment(north_deck,north_bank,"RiverVehicleBridgeNorthApproach")
    for segment in [[south_bank,south_deck],[south_deck,north_deck],[north_deck,north_bank]]:
        var start: Vector3 = segment[0]
        var finish: Vector3 = segment[1]
        var delta := finish - start
        var midpoint := (start + finish) * 0.5
        for side in [-1.0,1.0]:
            var rail := StaticBody3D.new()
            rail.name = "RiverVehicleBridgeBarrier"
            rail.position = midpoint + Vector3(side * 4.65,0.78,0.0)
            rail.rotation.x = -atan2(delta.y,delta.z)
            rail.collision_layer = 1
            rail.collision_mask = 1
            rail.add_to_group("transport_vehicle_bridge_barriers")
            var rail_mesh := BoxMesh.new()
            rail_mesh.size = Vector3(0.18,1.15,delta.length())
            var rail_visual := MeshInstance3D.new()
            rail_visual.mesh = rail_mesh
            rail_visual.material_override = _material(Color(0.32,0.36,0.37))
            rail.add_child(rail_visual)
            var rail_collision := CollisionShape3D.new()
            var rail_shape := BoxShape3D.new()
            rail_shape.size = rail_mesh.size
            rail_collision.shape = rail_shape
            rail.add_child(rail_collision)
            add_child(rail)
    for z_value in [67.0,73.0]:
        var pier := StaticBody3D.new()
        pier.name = "RiverVehicleBridgePier"
        pier.position = Vector3(18.0,0.25,z_value)
        pier.collision_layer = 1
        pier.collision_mask = 1
        pier.add_to_group("transport_vehicle_bridge_supports")
        var pier_mesh := BoxMesh.new()
        pier_mesh.size = Vector3(0.9,0.5,0.9)
        var pier_visual := MeshInstance3D.new()
        pier_visual.mesh = pier_mesh
        pier_visual.material_override = _material(Color(0.43,0.46,0.45))
        pier.add_child(pier_visual)
        var pier_collision := CollisionShape3D.new()
        var pier_shape := BoxShape3D.new()
        pier_shape.size = pier_mesh.size
        pier_collision.shape = pier_shape
        pier.add_child(pier_collision)
        add_child(pier)
    _add_ready_made_vehicle_bridge()

func _vehicle_bridge_segment(start: Vector3, finish: Vector3, segment_name: String) -> void:
    var delta := finish - start
    var body := StaticBody3D.new()
    body.name = segment_name
    body.position = (start + finish) * 0.5
    body.rotation.x = -atan2(delta.y,delta.z)
    body.collision_layer = 1
    body.collision_mask = 1
    body.add_to_group("transport_vehicle_bridge_surfaces")
    var mesh := BoxMesh.new()
    mesh.size = Vector3(9.0,0.28,delta.length() + 0.2)
    var visual := MeshInstance3D.new()
    visual.mesh = mesh
    visual.material_override = _material(Color(0.105,0.115,0.12))
    body.add_child(visual)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = mesh.size
    collision.shape = shape
    body.add_child(collision)
    add_child(body)

func _add_ready_made_vehicle_bridge() -> void:
    var asset_path := "res://assets/external/roads/steel-truss-bridge.glb"
    if not ResourceLoader.exists(asset_path):
        return
    var packed := load(asset_path) as PackedScene
    if packed == null:
        return
    var model := packed.instantiate() as Node3D
    if model == null:
        return
    var bounds: AABB = MeshBoundsUtils.get_local_bounds(model)
    var horizontal_length := maxf(bounds.size.x,bounds.size.z)
    if horizontal_length <= 0.1:
        model.queue_free()
        return
    var yaw := PI * 0.5 if bounds.size.x > bounds.size.z else 0.0
    var scale_factor := 13.0 / horizontal_length
    model.rotation.y = yaw
    model.scale = Vector3.ONE * scale_factor
    var rotated_center: Vector3 = Basis(Vector3.UP,yaw) * bounds.get_center()
    model.position = Vector3(18.0 - rotated_center.x * scale_factor,0.6 - bounds.position.y * scale_factor,-rotated_center.z * scale_factor + 70.0)
    model.name = "ReadyMadeCC0RiverVehicleBridge"
    model.add_to_group("transport_ready_made_road_assets")
    model.set_meta("source_asset",asset_path)
    add_child(model)

func _bridge_segment(start: Vector3, finish: Vector3, segment_name: String) -> void:
    var delta := finish - start
    var body := StaticBody3D.new()
    body.name = segment_name
    body.position = (start + finish) * 0.5
    body.rotation.x = -atan2(delta.y,delta.z)
    body.collision_layer = 1
    body.collision_mask = 1
    body.add_to_group("transport_bridge_surfaces")
    var mesh := BoxMesh.new()
    mesh.size = Vector3(4.0,0.22,delta.length() + 0.15)
    var visual := MeshInstance3D.new()
    visual.mesh = mesh
    visual.material_override = _material(Color(0.27,0.30,0.29))
    body.add_child(visual)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = mesh.size
    collision.shape = shape
    body.add_child(collision)
    add_child(body)

func _add_ready_made_truss_bridge() -> void:
    var asset_path := "res://assets/external/roads/steel-truss-bridge.glb"
    if not ResourceLoader.exists(asset_path):
        return
    var packed := load(asset_path) as PackedScene
    if packed == null:
        return
    var model := packed.instantiate() as Node3D
    if model == null:
        return
    var bounds: AABB = MeshBoundsUtils.get_local_bounds(model)
    var horizontal_length := maxf(bounds.size.x,bounds.size.z)
    if horizontal_length <= 0.1:
        model.queue_free()
        return
    var yaw := PI * 0.5 if bounds.size.x > bounds.size.z else 0.0
    var scale_factor := 13.0 / horizontal_length
    model.rotation.y = yaw
    model.scale = Vector3.ONE * scale_factor
    var rotated_center: Vector3 = Basis(Vector3.UP,yaw) * bounds.get_center()
    model.position = Vector3(-rotated_center.x * scale_factor,0.6 - bounds.position.y * scale_factor,-rotated_center.z * scale_factor + 70.0)
    model.name = "ReadyMadeCC0RiverTrussBridge"
    model.add_to_group("transport_ready_made_road_assets")
    model.set_meta("source_asset",asset_path)
    add_child(model)

func _build_drainage_ditch() -> void:
    var channel := MeshInstance3D.new()
    channel.name = "DrainageCorridor"
    var plane := PlaneMesh.new()
    plane.size = Vector2(90.0,5.0)
    channel.mesh = plane
    channel.position = Vector3(0.0,0.018,-120.0)
    channel.material_override = _material(Color(0.12,0.25,0.27))
    channel.add_to_group("drainage_channels")
    add_child(channel)
    var runoff_area := Area3D.new()
    runoff_area.name = "DrainageRunoffVolume"
    runoff_area.add_to_group("drainage_runoff_areas")
    runoff_area.collision_layer = 0
    runoff_area.collision_mask = 0
    var runoff_shape := CollisionShape3D.new()
    var runoff_box := BoxShape3D.new()
    runoff_box.size = Vector3(90.0, 0.45, 5.0)
    runoff_shape.shape = runoff_box
    runoff_shape.position = Vector3(0.0, -0.20, -120.0)
    runoff_area.add_child(runoff_shape)
    add_child(runoff_area)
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
    _build_defence_access_gate()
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


func _build_defence_access_gate() -> void:
    var pivot := Node3D.new()
    pivot.name = "DefenceCampusSwingGate"
    pivot.position = Vector3(0.0, 1.0, 100.0)
    add_child(pivot)
    var gate_body := StaticBody3D.new()
    gate_body.name = "DefenceGateCollision"
    gate_body.collision_layer = 1
    gate_body.collision_mask = 1
    pivot.add_child(gate_body)
    var gate_mesh := MeshInstance3D.new()
    gate_mesh.name = "DefenceGateVisual"
    var gate_box := BoxMesh.new()
    gate_box.size = Vector3(28.0, 2.0, 1.0)
    gate_mesh.mesh = gate_box
    gate_mesh.material_override = _material(Color(0.13, 0.19, 0.16))
    gate_body.add_child(gate_mesh)
    var gate_shape := CollisionShape3D.new()
    var gate_collision := BoxShape3D.new()
    gate_collision.size = gate_box.size
    gate_shape.shape = gate_collision
    gate_body.add_child(gate_shape)
    var checkpoint := Area3D.new()
    checkpoint.name = "DefenceCampusCheckpointInteraction"
    checkpoint.set_script(load("res://scripts/security_checkpoint.gd"))
    checkpoint.set("gate_pivot", pivot)
    checkpoint.collision_layer = 8
    checkpoint.collision_mask = 0
    checkpoint.monitoring = false
    checkpoint.monitorable = true
    checkpoint.position = Vector3(0.0, 1.0, 94.0)
    var interaction_shape := CollisionShape3D.new()
    var interaction_sphere := SphereShape3D.new()
    interaction_sphere.radius = 2.8
    interaction_shape.shape = interaction_sphere
    checkpoint.add_child(interaction_shape)
    add_child(checkpoint)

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
