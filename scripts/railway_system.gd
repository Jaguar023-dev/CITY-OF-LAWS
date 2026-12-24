extends Node3D
class_name MwangazaRailwaySystem
## Persistent, offline, double-track railway. The passenger coach asset contains
## its own seated saloon; players can board it and ride between real stations.

const TransportNetwork = preload("res://scripts/transport_network.gd")
const MeshBoundsUtils = preload("res://scripts/mesh_bounds_utils.gd")

const TRACK_ASSET := "res://assets/external/roads/rail-track-straight-lod2.glb"
const STATION_ASSET := "res://assets/external/buildings/railway-station-lod2.glb"
const LOCOMOTIVE_ASSET := "res://assets/external/vehicles/diesel-locomotive-lod1.glb"
const COACH_ASSET := "res://assets/external/vehicles/passenger-coach-lod1.glb"
const ROUTE_MIN_X := -760.0
const ROUTE_MAX_X := 760.0
const TRACK_SPACING := 4.2
const TRAIN_SPEED := 18.0
const STATION_DWELL_SECONDS := 8.0
const COACH_OFFSET := 23.0

var player: CharacterBody3D
var trains: Array[Dictionary] = []
var stations: Array[Dictionary] = []
var station_x_positions: Array[float] = [-600.0, -280.0, 40.0, 360.0, 680.0]
var crossing_x_positions: Array[float] = [-640.0, -320.0, 0.0, 320.0, 640.0]
var _interior_player: CharacterBody3D
var _aboard_train_id := ""

func _ready() -> void:
    name = "MwangazaRailwaySystem"
    add_to_group("mwangaza_railway_system")
    player = get_tree().get_first_node_in_group("player") as CharacterBody3D
    _build_track_network()
    _build_stations()
    _build_level_crossings()
    _build_train("mwangaza_commuter_eastbound", 0, ROUTE_MIN_X, 1.0)
    _build_train("mwangaza_commuter_westbound", 1, ROUTE_MAX_X, -1.0)
    set_process(true)

func _process(delta: float) -> void:
    _update_trains(delta)
    _update_crossing_gates()
    if Input.is_action_just_pressed("interact"):
        _handle_player_interaction()

func _build_track_network() -> void:
    for track_index in range(2):
        var track_z := 440.0 + (float(track_index) - 0.5) * TRACK_SPACING
        var bed := StaticBody3D.new()
        bed.name = "RailBallastBed_%d" % track_index
        bed.position = Vector3(0.0, 0.09, track_z)
        bed.collision_layer = 1
        bed.collision_mask = 1
        bed.add_to_group("railway_track_surfaces")
        var bed_mesh := BoxMesh.new()
        bed_mesh.size = Vector3(ROUTE_MAX_X - ROUTE_MIN_X, 0.18, 3.8)
        var bed_visual := MeshInstance3D.new()
        bed_visual.mesh = bed_mesh
        bed_visual.material_override = _rail_material(Color(0.24, 0.25, 0.24))
        bed.add_child(bed_visual)
        var bed_collision := CollisionShape3D.new()
        var bed_shape := BoxShape3D.new()
        bed_shape.size = bed_mesh.size
        bed_collision.shape = bed_shape
        bed.add_child(bed_collision)
        add_child(bed)

        var sleeper_batch := MultiMeshInstance3D.new()
        sleeper_batch.name = "RailSleepers_%d" % track_index
        var sleeper_multimesh := MultiMesh.new()
        sleeper_multimesh.transform_format = MultiMesh.TRANSFORM_3D
        var sleeper_mesh := BoxMesh.new()
        sleeper_mesh.size = Vector3(3.0, 0.20, 0.24)
        sleeper_mesh.material = _rail_material(Color(0.30, 0.25, 0.19))
        sleeper_multimesh.mesh = sleeper_mesh
        var sleeper_count := int((ROUTE_MAX_X - ROUTE_MIN_X) / 2.0) + 1
        sleeper_multimesh.instance_count = sleeper_count
        for index in range(sleeper_count):
            var x_value := ROUTE_MIN_X + float(index) * 2.0
            sleeper_multimesh.set_instance_transform(index, Transform3D(Basis(), Vector3(x_value, 0.23, track_z)))
        sleeper_batch.multimesh = sleeper_multimesh
        add_child(sleeper_batch)

        for rail_side in [-1.0, 1.0]:
            var rail_body := StaticBody3D.new()
            rail_body.name = "ContinuousSteelRail"
            rail_body.position = Vector3(0.0, 0.39, track_z + rail_side * 0.7175)
            rail_body.collision_layer = 1
            rail_body.collision_mask = 1
            rail_body.add_to_group("railway_track_surfaces")
            var rail_mesh := BoxMesh.new()
            rail_mesh.size = Vector3(ROUTE_MAX_X - ROUTE_MIN_X, 0.16, 0.14)
            var rail_visual := MeshInstance3D.new()
            rail_visual.mesh = rail_mesh
            rail_visual.material_override = _rail_material(Color(0.43, 0.45, 0.46), 0.42)
            rail_body.add_child(rail_visual)
            var rail_collision := CollisionShape3D.new()
            var rail_shape := BoxShape3D.new()
            rail_shape.size = rail_mesh.size
            rail_collision.shape = rail_shape
            rail_body.add_child(rail_collision)
            add_child(rail_body)

        # Reuse the licensed ready-made track module at station throats; the
        # continuous low-cost rail/sleeper meshes carry the full 1.52 km route.
        if ResourceLoader.exists(TRACK_ASSET):
            for station_x in station_x_positions:
                for offset in [-20.0, -10.0, 0.0, 10.0, 20.0]:
                    var track_scene := load(TRACK_ASSET) as PackedScene
                    if track_scene == null:
                        continue
                    var track_model := track_scene.instantiate() as Node3D
                    if track_model == null:
                        continue
                    track_model.rotation.y = PI * 0.5
                    track_model.position = Vector3(station_x + offset, 0.0, track_z)
                    track_model.name = "ReadyMadeCC0TrackSection"
                    track_model.add_to_group("railway_ready_made_assets")
                    add_child(track_model)

func _build_stations() -> void:
    var station_names := [
        "Kijiji Rural Railway Station",
        "Mwangaza West Junction",
        "Mwangaza Education Central",
        "Mwangaza Industrial Terminal",
        "Mwangaza Logistics Rail Terminal"
    ]
    for index in range(station_x_positions.size()):
        var station_x := station_x_positions[index]
        var station_id := "mwangaza_station_%02d" % index
        var station := {
            "id": station_id,
            "name": station_names[index],
            "position": Vector3(station_x, 0.0, 440.0),
            "district_id": ["rural_settlements_agriculture", "police_emergency_services", "educational_district", "industrial_manufacturing", "warehouses_logistics"][index]
        }
        stations.append(station)
        _build_station_platforms(station, index)

func _build_station_platforms(station: Dictionary, station_index: int) -> void:
    var station_x: float = station["position"].x
    for track_index in range(2):
        var track_z := 440.0 + (float(track_index) - 0.5) * TRACK_SPACING
        var platform_side := -1.0 if track_index == 0 else 1.0
        var platform_z := track_z + platform_side * 4.7
        var platform := StaticBody3D.new()
        platform.name = "RailPlatform_%02d_%d" % [station_index, track_index]
        platform.position = Vector3(station_x, 0.48, platform_z)
        platform.collision_layer = 1
        platform.collision_mask = 1
        platform.add_to_group("railway_station_platforms")
        var platform_mesh := BoxMesh.new()
        platform_mesh.size = Vector3(74.0, 0.48, 3.8)
        var platform_visual := MeshInstance3D.new()
        platform_visual.mesh = platform_mesh
        platform_visual.material_override = _rail_material(Color(0.47, 0.48, 0.45))
        platform.add_child(platform_visual)
        var platform_collision := CollisionShape3D.new()
        var platform_shape := BoxShape3D.new()
        platform_shape.size = platform_mesh.size
        platform_collision.shape = platform_shape
        platform.add_child(platform_collision)
        add_child(platform)

        var tactile := MeshInstance3D.new()
        var tactile_mesh := BoxMesh.new()
        tactile_mesh.size = Vector3(72.0, 0.035, 0.24)
        tactile.mesh = tactile_mesh
        tactile.position = Vector3(station_x, 0.735, platform_z - platform_side * 1.55)
        tactile.material_override = _rail_material(Color(0.94, 0.72, 0.16))
        add_child(tactile)

        # A shallow sloped access ramp connects ground level to each platform.
        for ramp_direction in [-1.0, 1.0]:
            var ramp := StaticBody3D.new()
            ramp.name = "AccessiblePlatformRamp"
            ramp.position = Vector3(station_x + ramp_direction * 40.0, 0.36, platform_z)
            ramp.rotation.z = -ramp_direction * atan2(0.72, 8.0)
            ramp.collision_layer = 1
            ramp.collision_mask = 1
            ramp.add_to_group("railway_accessible_ramps")
            var ramp_mesh := BoxMesh.new()
            ramp_mesh.size = Vector3(8.0, 0.12, 3.8)
            var ramp_visual := MeshInstance3D.new()
            ramp_visual.mesh = ramp_mesh
            ramp_visual.material_override = _rail_material(Color(0.48, 0.49, 0.47))
            ramp.add_child(ramp_visual)
            var ramp_collision := CollisionShape3D.new()
            var ramp_shape := BoxShape3D.new()
            ramp_shape.size = ramp_mesh.size
            ramp_collision.shape = ramp_shape
            ramp.add_child(ramp_collision)
            add_child(ramp)

        var sign := Label3D.new()
        sign.name = "RailwayStationNameboard"
        sign.text = str(station["name"])
        sign.position = Vector3(station_x, 3.2, platform_z + platform_side * 1.4)
        sign.font_size = 30
        sign.pixel_size = 0.008
        sign.modulate = Color(0.96, 0.91, 0.72)
        sign.outline_size = 6
        sign.outline_modulate = Color(0.06, 0.07, 0.07)
        add_child(sign)

    if ResourceLoader.exists(STATION_ASSET):
        var station_scene := load(STATION_ASSET) as PackedScene
        if station_scene != null:
            var building := station_scene.instantiate() as Node3D
            if building != null:
                building.name = "ReadyMadeCC0RailwayStation"
                building.position = Vector3(station_x - 10.0, 0.0, 452.0)
                building.add_to_group("railway_ready_made_assets")
                building.set_meta("station_id", str(station["id"]))
                add_child(building)

func _build_level_crossings() -> void:
    for station_x in crossing_x_positions:
        for side in [-1.0, 1.0]:
            var crossing_signal := Node3D.new()
            crossing_signal.name = "RailLevelCrossingSignal"
            crossing_signal.position = Vector3(station_x + side * 5.0, 0.0, 440.0)
            crossing_signal.add_to_group("railway_crossing_signals")
            crossing_signal.set_meta("crossing_x", station_x)
            var post := MeshInstance3D.new()
            var post_mesh := BoxMesh.new()
            post_mesh.size = Vector3(0.18, 3.0, 0.18)
            post.mesh = post_mesh
            post.position.y = 1.5
            post.material_override = _rail_material(Color(0.14, 0.16, 0.16))
            crossing_signal.add_child(post)
            var lamp := MeshInstance3D.new()
            var lamp_mesh := BoxMesh.new()
            lamp_mesh.size = Vector3(0.65, 0.65, 0.22)
            lamp.mesh = lamp_mesh
            lamp.position = Vector3(0.0, 2.65, 0.0)
            lamp.material_override = _rail_material(Color(0.78, 0.12, 0.08), 0.3)
            crossing_signal.add_child(lamp)
            var arm := MeshInstance3D.new()
            var arm_mesh := BoxMesh.new()
            arm_mesh.size = Vector3(5.0, 0.14, 0.16)
            arm.mesh = arm_mesh
            arm.position = Vector3(side * 2.0, 1.1, 0.0)
            arm.rotation.z = PI * 0.5
            arm.set_meta("barrier_arm", true)
            arm.material_override = _rail_material(Color(0.9, 0.86, 0.72))
            crossing_signal.add_child(arm)
            add_child(crossing_signal)

func _build_train(train_id: String, track_index: int, start_x: float, direction: float) -> void:
    if not ResourceLoader.exists(LOCOMOTIVE_ASSET) or not ResourceLoader.exists(COACH_ASSET):
        push_error("Railway rolling-stock assets are missing; train service cannot start.")
        return
    var track_z := 440.0 + (float(track_index) - 0.5) * TRACK_SPACING
    var train_root := Node3D.new()
    train_root.name = train_id
    train_root.position = Vector3(start_x, 0.47, track_z)
    train_root.rotation.y = 0.0
    train_root.add_to_group("mwangaza_operational_trains")
    train_root.set_meta("train_id", train_id)
    add_child(train_root)

    var train_yaw := -PI * 0.5 if direction > 0.0 else PI * 0.5
    var locomotive := _instantiate_rail_asset(LOCOMOTIVE_ASSET, train_root, Vector3.ZERO, train_yaw)
    if locomotive != null:
        locomotive.name = "ReadyMadeCC0DieselLocomotive"
        locomotive.add_to_group("railway_ready_made_assets")

    var coaches: Array[Node3D] = []
    for coach_index in range(2):
        var coach_pivot := Node3D.new()
        coach_pivot.name = "PassengerCoachInterior_%d" % coach_index
        coach_pivot.position = Vector3(0.0, 0.0, COACH_OFFSET + float(coach_index) * 28.0)
        coach_pivot.rotation.y = train_yaw
        coach_pivot.add_to_group("railway_accessible_coaches")
        coach_pivot.set_meta("train_id", train_id)
        coach_pivot.set_meta("platform_side", -1.0 if track_index == 0 else 1.0)
        train_root.add_child(coach_pivot)
        var coach_model := _instantiate_rail_asset(COACH_ASSET, coach_pivot, Vector3.ZERO, 0.0)
        if coach_model != null:
            coach_model.name = "ReadyMadeCC0PassengerCoachWithSeatedSaloon"
            coach_model.add_to_group("railway_ready_made_assets")
        var platform_side := -1.0 if track_index == 0 else 1.0
        _add_coach_walkable_interior(coach_pivot, platform_side * direction)
        coaches.append(coach_pivot)

    trains.append({
        "id": train_id,
        "root": train_root,
        "direction": direction,
        "track_index": track_index,
        "track_z": track_z,
        "platform_side": -1.0 if track_index == 0 else 1.0,
        "dwell": 0.0,
        "station_id": "",
        "next_station_index": 0 if direction > 0.0 else station_x_positions.size() - 1,
        "coaches": coaches
    })

func _instantiate_rail_asset(path: String, parent: Node3D, local_position: Vector3, yaw: float) -> Node3D:
    var packed := load(path) as PackedScene
    if packed == null:
        push_error("Could not import railway asset: " + path)
        return null
    var model := packed.instantiate() as Node3D
    if model == null:
        return null
    var bounds: AABB = MeshBoundsUtils.get_local_bounds(model)
    if bounds.size.length() < 0.1:
        model.queue_free()
        push_error("Railway asset has no measurable geometry: " + path)
        return null
    model.rotation.y = yaw
    var rotated_center: Vector3 = Basis(Vector3.UP, yaw) * bounds.get_center()
    model.position = local_position - rotated_center
    model.position.y = local_position.y - bounds.position.y
    parent.add_child(model)
    model.set_meta("source_asset", path)
    return model

func _add_coach_walkable_interior(coach: Node3D, local_platform_side: float) -> void:
    # The ready-made coach already includes its seated passenger saloon. These
    # low-cost colliders provide a continuous walkable aisle without replacing it.
    var floor_body := StaticBody3D.new()
    floor_body.name = "PassengerSaloonWalkableFloor"
    floor_body.position.y = 0.56
    floor_body.collision_layer = 1
    floor_body.collision_mask = 1
    var floor_mesh := BoxMesh.new()
    floor_mesh.size = Vector3(2.15, 0.16, 24.0)
    var floor_collision := CollisionShape3D.new()
    var floor_shape := BoxShape3D.new()
    floor_shape.size = floor_mesh.size
    floor_collision.shape = floor_shape
    floor_body.add_child(floor_collision)
    coach.add_child(floor_body)
    for side in [-1.0, 1.0]:
        var wall := StaticBody3D.new()
        wall.name = "PassengerSaloonInteriorGuardWall"
        wall.position = Vector3(side * 1.18, 1.45, 0.0)
        wall.collision_layer = 1
        wall.collision_mask = 1
        var wall_collision := CollisionShape3D.new()
        var wall_shape := BoxShape3D.new()
        wall_shape.size = Vector3(0.12, 2.0, 24.0)
        wall_collision.shape = wall_shape
        wall.add_child(wall_collision)
        coach.add_child(wall)

    var boarding_ramp := StaticBody3D.new()
    boarding_ramp.name = "PassengerBoardingRamp"
    boarding_ramp.position = Vector3(local_platform_side * 2.15, 0.405, 0.0)
    boarding_ramp.rotation.z = -local_platform_side * atan2(0.39, 1.5)
    boarding_ramp.visible = false
    boarding_ramp.collision_layer = 0
    boarding_ramp.collision_mask = 1
    boarding_ramp.add_to_group("railway_train_boarding_ramps")
    var ramp_mesh := BoxMesh.new()
    ramp_mesh.size = Vector3(1.5, 0.10, 1.4)
    var ramp_visual := MeshInstance3D.new()
    ramp_visual.mesh = ramp_mesh
    ramp_visual.material_override = _rail_material(Color(0.48, 0.49, 0.47))
    boarding_ramp.add_child(ramp_visual)
    var ramp_collision := CollisionShape3D.new()
    var ramp_shape := BoxShape3D.new()
    ramp_shape.size = ramp_mesh.size
    ramp_collision.shape = ramp_shape
    boarding_ramp.add_child(ramp_collision)
    coach.add_child(boarding_ramp)

func _update_trains(delta: float) -> void:
    for train in trains:
        var train_root: Node3D = train["root"]
        if not is_instance_valid(train_root):
            continue
        var dwell: float = float(train["dwell"])
        if dwell > 0.0:
            dwell = maxf(0.0, dwell - delta)
            train["dwell"] = dwell
            if dwell == 0.0:
                train["station_id"] = ""
                _set_train_doors(train, false)
            continue
        var direction: float = float(train["direction"])
        var next_x: float = train_root.position.x + direction * TRAIN_SPEED * delta
        if direction > 0.0 and next_x >= ROUTE_MAX_X:
            direction = -1.0
            train["direction"] = direction
            train["next_station_index"] = station_x_positions.size() - 1
            _rotate_train_coaches(train_root, PI * 0.5)
        elif direction < 0.0 and next_x <= ROUTE_MIN_X:
            direction = 1.0
            train["direction"] = direction
            train["next_station_index"] = 0
            _rotate_train_coaches(train_root, -PI * 0.5)
        var station_index: int = int(train["next_station_index"])
        if station_index >= 0 and station_index < station_x_positions.size():
            var stop_x := station_x_positions[station_index] + direction * COACH_OFFSET
            if (direction > 0.0 and next_x >= stop_x) or (direction < 0.0 and next_x <= stop_x):
                next_x = stop_x
                train["dwell"] = STATION_DWELL_SECONDS
                train["station_id"] = str(stations[station_index]["id"])
                _set_train_doors(train, true)
                train["next_station_index"] = station_index + int(direction)
        train_root.position.x = next_x


func _set_train_doors(train: Dictionary, open_doors: bool) -> void:
    for coach in train.get("coaches", []):
        if not is_instance_valid(coach):
            continue
        var boarding_ramp := coach.get_node_or_null("PassengerBoardingRamp") as StaticBody3D
        if boarding_ramp != null:
            boarding_ramp.visible = open_doors
            boarding_ramp.collision_layer = 1 if open_doors else 0
        for door_node in coach.find_children("*", "Node3D", true, false):
            var door_name := str(door_node.name).to_lower()
            if door_name.contains("door"):
                door_node.visible = not open_doors

func _update_crossing_gates() -> void:
    for crossing_signal in get_tree().get_nodes_in_group("railway_crossing_signals"):
        var crossing_x := float(crossing_signal.get_meta("crossing_x", 0.0))
        var train_approaching := false
        for train in trains:
            var root: Node3D = train.get("root")
            if not is_instance_valid(root):
                continue
            var direction := float(train.get("direction", 1.0))
            var leading_end := root.global_position.x + direction * 10.0
            var trailing_end := root.global_position.x - direction * 64.0
            var train_min_x := minf(leading_end, trailing_end)
            var train_max_x := maxf(leading_end, trailing_end)
            if crossing_x >= train_min_x - 25.0 and crossing_x <= train_max_x + 25.0:
                train_approaching = true
                break
        for child in crossing_signal.get_children():
            if child is MeshInstance3D and child.has_meta("barrier_arm"):
                (child as MeshInstance3D).rotation.z = 0.0 if train_approaching else PI * 0.5

func _rotate_train_coaches(train_root: Node3D, yaw: float) -> void:
    var locomotive := train_root.get_node_or_null("ReadyMadeCC0DieselLocomotive") as Node3D
    if locomotive != null:
        locomotive.rotation.y = yaw
    for coach in train_root.get_children():
        if coach is Node3D and coach.is_in_group("railway_accessible_coaches"):
            var coach_node := coach as Node3D
            coach_node.rotation.y = yaw
            var direction := -1.0 if yaw > 0.0 else 1.0
            var local_side := float(coach_node.get_meta("platform_side", -1.0)) * direction
            var boarding_ramp := coach_node.get_node_or_null("PassengerBoardingRamp") as StaticBody3D
            if boarding_ramp != null:
                boarding_ramp.position.x = local_side * 2.15
                boarding_ramp.rotation.z = -local_side * atan2(0.39, 1.5)

func _handle_player_interaction() -> void:
    if player == null or not is_instance_valid(player):
        return
    if player.has_meta("aboard_train"):
        _try_exit_train()
        return
    for train in trains:
        if float(train["dwell"]) <= 0.0 or str(train["station_id"]).is_empty():
            continue
        var coaches: Array = train["coaches"]
        if coaches.is_empty():
            continue
        var coach := coaches[0] as Node3D
        var platform_side: float = float(train["platform_side"])
        var boarding_point := coach.global_position + Vector3(0.0, 0.0, platform_side * 2.6)
        if player.global_position.distance_to(boarding_point) <= 6.0:
            _board_train(str(train["id"]), coach)
            return

func _board_train(train_id: String, coach: Node3D) -> void:
    if player == null or not is_instance_valid(player):
        return
    player.reparent(coach, true)
    player.position = Vector3(0.0, 1.55, 0.0)
    player.rotation = Vector3.ZERO
    player.velocity = Vector3.ZERO
    player.set_meta("aboard_train", train_id)
    _aboard_train_id = train_id
    _interior_player = player
    _show_rail_message("MWANGAZA RAIL", "You boarded the passenger coach. Walk through the seated saloon and wait for the next station.")

func _try_exit_train() -> void:
    if _interior_player == null or not is_instance_valid(_interior_player):
        return
    for train in trains:
        if str(train["id"]) != _aboard_train_id:
            continue
        if float(train["dwell"]) <= 0.0 or str(train["station_id"]).is_empty():
            _show_rail_message("MWANGAZA RAIL", "The train is moving. Please wait until it stops at a station before exiting.")
            return
        var coaches: Array = train["coaches"]
        var coach := coaches[0] as Node3D
        var exit_position := coach.global_position + Vector3(0.0, 1.15, float(train["platform_side"]) * 4.5)
        var destination: Node = get_tree().current_scene
        if destination == null:
            destination = get_parent()
        _interior_player.reparent(destination, true)
        _interior_player.global_position = exit_position
        _interior_player.velocity = Vector3.ZERO
        _interior_player.remove_meta("aboard_train")
        _aboard_train_id = ""
        _interior_player = null
        _show_rail_message("MWANGAZA RAIL", "You have arrived at %s." % str(stations[_station_index_for_id(str(train["station_id"]))]["name"]))
        return

func _station_index_for_id(station_id: String) -> int:
    for index in range(stations.size()):
        if str(stations[index]["id"]) == station_id:
            return index
    return 0

func _show_rail_message(speaker: String, message: String) -> void:
    var hud := get_tree().get_first_node_in_group("game_hud")
    if hud != null and hud.has_method("show_world_message"):
        hud.call("show_world_message", speaker, message)

func get_train_count() -> int:
    return trains.size()

func get_station_count() -> int:
    return stations.size()

func get_operational_status() -> Dictionary:
    return {
        "operational": trains.size() == 2 and stations.size() == 5,
        "train_count": trains.size(),
        "station_count": stations.size(),
        "track_count": 2,
        "accessible_coach_count": trains.size() * 2,
        "route_length_m": ROUTE_MAX_X - ROUTE_MIN_X,
        "speed_mps": TRAIN_SPEED
    }

func _rail_material(color: Color, roughness: float = 0.86) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = roughness
    return material

# Railway crossing gate identifiers and transport path types are explicitly Godot 4.3 compatible.
