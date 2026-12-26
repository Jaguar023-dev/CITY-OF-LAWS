extends CharacterBody3D
class_name TrafficVehicle

const MeshBoundsUtils = preload("res://scripts/mesh_bounds_utils.gd")

@export var travel_axis: Vector3 = Vector3(1.0, 0.0, 0.0)
@export var cruise_speed: float = 9.0
@export var lane_offset: float = 2.0
@export var paint: Color = Color(0.72, 0.16, 0.10)
@export var vehicle_kind: String = "Sedan"
@export var route_points: Array[Vector3] = []
@export var route_index: int = 0
@export var is_emergency_vehicle: bool = false
@export var route_is_loop: bool = true
@export var route_completed: bool = false

var route_limit: float = 76.0
var wheel_nodes: Array[Node3D] = []
var using_external_model: bool = false
var body_root: Node3D
var engine_player: AudioStreamPlayer3D
var npc_driver: Node3D
var forward_sensor: RayCast3D
var current_speed: float = 0.0
var blocked_timer: float = 0.0
var suspension_rays: Array[RayCast3D] = []
var suspension_clock: float = 0.0
var last_blocker_name: String = "none"
var last_blocker_groups: Array[String] = []
var last_blocker_normal: Vector3 = Vector3.ZERO
var last_blocker_position: Vector3 = Vector3.ZERO
var last_collision_point: Vector3 = Vector3.ZERO
var emergency_flash_clock: float = 0.0
var emergency_flash_phase: bool = false
var emergency_beacons: Array[MeshInstance3D] = []

func _ready() -> void:
    add_to_group("ai_traffic_vehicles")
    if is_emergency_vehicle:
        add_to_group("emergency_vehicles")
        add_to_group("emergency_response_vehicles")
    travel_axis = travel_axis.normalized()
    collision_layer = 2
    # Highway and ramp lanes are independently routed on a grade-level
    # expressway junction. Keep those vehicles collision-bound to static
    # road, barriers and buildings, but out of the city-car collision layer:
    # perpendicular carriageways otherwise shove each other off their lanes
    # at the central cross junction. Ordinary city traffic keeps full
    # vehicle-to-vehicle collision and braking.
    collision_mask = 1 if (is_emergency_vehicle or is_in_group("highway_ramp_traffic") or is_in_group("highway_traffic")) else 7
    floor_snap_length = 0.22
    floor_max_angle = deg_to_rad(35.0)
    floor_stop_on_slope = false
    # The ramp asphalt collider has its top at y=0.125 m. A lower
    # safe margin prevents CharacterBody3D from being continuously depenetrated
    # upward by the road surface while retaining physical rail collisions.
    safe_margin = 0.015 if is_in_group("highway_ramp_traffic") else 0.06
    max_slides = 6
    current_speed = cruise_speed
    _build_vehicle()
    _build_traffic_headlights()
    _add_vehicle_collision()
    _spawn_npc_occupants()
    _build_forward_sensor()
    if not is_in_group("highway_ramp_traffic"):
        _build_suspension_rays()
        engine_player = AudioStreamPlayer3D.new()
        engine_player.name = "EngineAudio"
        engine_player.volume_db = -24.0
        engine_player.max_distance = 34.0
        var engine_path := "res://assets/audio/vehicle_engine.wav"
        if ResourceLoader.exists(engine_path):
            engine_player.stream = load(engine_path)
            engine_player.finished.connect(_loop_engine)
        add_child(engine_player)
        if engine_player.stream != null:
            engine_player.play()
    if using_external_model:
        if travel_axis.x > 0.5:
            rotation.y = PI * 0.5
        elif travel_axis.x < -0.5:
            rotation.y = -PI * 0.5
        elif travel_axis.z > 0.5:
            rotation.y = 0.0
        else:
            rotation.y = PI
    else:
        if travel_axis.x > 0.5:
            rotation.y = -PI * 0.5
        elif travel_axis.x < -0.5:
            rotation.y = PI * 0.5
        elif travel_axis.z > 0.5:
            rotation.y = PI
        else:
            rotation.y = 0.0

func _process(delta: float) -> void:
    if not is_emergency_vehicle or emergency_beacons.is_empty():
        return
    emergency_flash_clock += delta
    if emergency_flash_clock >= 0.18:
        emergency_flash_clock = 0.0
        emergency_flash_phase = not emergency_flash_phase
        for beacon in emergency_beacons:
            if is_instance_valid(beacon):
                beacon.visible = beacon.name.ends_with("Red") == emergency_flash_phase

func _physics_process(delta: float) -> void:
    if route_completed and not route_is_loop:
        current_speed = 0.0
        velocity = Vector3.ZERO
        move_and_slide()
        return
    var signal_hold := false
    if route_points.size() >= 2 and blocked_timer <= 0.0:
        var target := route_points[route_index % route_points.size()]
        var offset := target - global_position
        offset.y = 0.0
        # Ramp vehicles must reach the actual bend vertex before turning.
        # The normal 2.4 m look-ahead cuts across the narrow interchange ramps.
        # City traffic must reach the junction vertex before turning. A 2.4 m
        # early switch cuts corners and leaves the registered street surface.
        var waypoint_tolerance: float = 0.55
        if is_in_group("highway_ramp_traffic"):
            waypoint_tolerance = 0.45
        elif is_in_group("highway_traffic"):
            waypoint_tolerance = 0.55
        if offset.length() < 12.0 and not is_emergency_vehicle and not is_in_group("highway_ramp_traffic") and not is_in_group("highway_traffic"):
            var signal_controller := get_tree().get_first_node_in_group("city_traffic_signals")
            if signal_controller != null and not bool(signal_controller.call("is_green_for", travel_axis)):
                signal_hold = true
        if offset.length() < waypoint_tolerance and not signal_hold:
            if not route_is_loop and route_index >= route_points.size() - 1:
                route_completed = true
                route_points.clear()
                current_speed = 0.0
                velocity = Vector3.ZERO
                return
            if route_is_loop:
                route_index = (route_index + 1) % route_points.size()
            else:
                route_index += 1
            target = route_points[route_index]
            offset = target - global_position
            offset.y = 0.0
        if offset.length_squared() > 0.01:
            travel_axis = offset.normalized()
            _update_heading()

    if blocked_timer > 0.0:
        blocked_timer = maxf(0.0, blocked_timer - delta)
        # Brake to a stop when a fixed obstacle blocks the lane. Reversing
        # blindly sent cars backwards across junctions and sidewalks.
        current_speed = move_toward(current_speed, 0.0, delta * 18.0)
    else:
        var rain_intensity := clampf(float(get_meta("environment_rain_intensity", 0.0)), 0.0, 1.0)
        var wet_road_speed_factor := 1.0 - 0.08 * rain_intensity
        var desired_speed := 0.0 if signal_hold else cruise_speed * wet_road_speed_factor
        if is_emergency_vehicle:
            desired_speed = maxf(desired_speed, 13.0 * (1.0 - 0.04 * rain_intensity))
        if forward_sensor != null:
            forward_sensor.force_raycast_update()
            if forward_sensor.is_colliding():
                var obstacle_distance := global_position.distance_to(forward_sensor.get_collision_point())
                desired_speed = minf(desired_speed, maxf(0.0, (obstacle_distance - 3.0) * 1.45))
        var acceleration_rate := 12.0 if desired_speed < current_speed else 2.0
        current_speed = move_toward(current_speed, desired_speed, delta * acceleration_rate)

    if not is_on_floor():
        velocity.y -= 22.0 * delta
    else:
        velocity.y = minf(0.0, velocity.y)

    velocity.x = travel_axis.x * current_speed
    velocity.z = travel_axis.z * current_speed
    move_and_slide()

    # A real physics body now collides with the player, other cars and building colliders.
    # Traffic brakes for another vehicle and backs away briefly from fixed obstacles.
    for collision_index in range(get_slide_collision_count()):
        var hit := get_slide_collision(collision_index)
        var normal := hit.get_normal()
        var collider := hit.get_collider()
        if normal.y < 0.45:
            last_blocker_name = str((collider as Node).name) if collider is Node else str(collider)
            last_blocker_groups.clear()
            if collider is Node:
                for group_name in (collider as Node).get_groups():
                    last_blocker_groups.append(str(group_name))
            last_blocker_normal = normal
            last_blocker_position = (collider as Node3D).global_position if collider is Node3D else Vector3.ZERO
            last_collision_point = hit.get_position()
            if collider is TrafficVehicle:
                # Reduce contact impulses without steering out of the lane.
                current_speed = minf(current_speed, 0.6)
            else:
                blocked_timer = 0.75
                current_speed = 0.0
            break

    _update_suspension(delta)
    for wheel in wheel_nodes:
        wheel.rotate_x(delta * current_speed / 0.32)

func _build_forward_sensor() -> void:
    forward_sensor = RayCast3D.new()
    forward_sensor.name = "TrafficFollowingSensor"
    forward_sensor.position = Vector3(0.0, 0.82, 0.0)
    forward_sensor.target_position = Vector3(0.0, 0.0, 9.0 if using_external_model else -9.0)
    # Interchange ramp and expressway actors use independent, fixed
    # carriageway paths. They must not brake for vehicles on crossing or
    # adjacent lanes (the sensor previously saw those cars even though the
    # physics body intentionally does not collide with them), which could
    # leave several ramp vehicles stopped indefinitely at the junction.
    # Static road barriers remain on layer 1 and are still detected.
    forward_sensor.collision_mask = 1 if (is_emergency_vehicle or is_in_group("highway_ramp_traffic") or is_in_group("highway_traffic")) else 7
    forward_sensor.collide_with_areas = false
    forward_sensor.add_exception(self)
    forward_sensor.enabled = true
    add_child(forward_sensor)

func _build_suspension_rays() -> void:
    for x in [-0.78, 0.78]:
        for z in [-1.32, 1.32]:
            var ray := RayCast3D.new()
            ray.position = Vector3(x, 0.58, z)
            ray.target_position = Vector3(0.0, -0.72, 0.0)
            ray.collision_mask = 1
            ray.enabled = true
            add_child(ray)
            suspension_rays.append(ray)

func _update_suspension(delta: float) -> void:
    suspension_clock += delta * maxf(1.0, absf(current_speed))
    var compression_total := 0.0
    var contact_count := 0
    for ray in suspension_rays:
        ray.force_raycast_update()
        if ray.is_colliding():
            var distance := ray.global_position.distance_to(ray.get_collision_point())
            compression_total += clampf((0.58 - distance) / 0.72, 0.0, 1.0)
            contact_count += 1
    var compression := compression_total / maxf(1.0, float(contact_count))
    if body_root != null:
        var road_bump := sin(suspension_clock * 0.65) * 0.008
        body_root.position.y = lerpf(body_root.position.y, road_bump + compression * 0.018, delta * 8.0)
        var turn_roll := clampf(travel_axis.x * travel_axis.z, -0.3, 0.3) * 0.035
        body_root.rotation.z = lerpf(body_root.rotation.z, turn_roll, delta * 5.0)

func _loop_engine() -> void:
    if engine_player != null and engine_player.stream != null:
        engine_player.play()

func _spawn_npc_occupants() -> void:
    if body_root == null:
        return
    var is_bike := vehicle_kind.to_lower() in ["motorcycle", "scooter"]
    npc_driver = Node3D.new()
    npc_driver.name = "NPCDriver" if not is_bike else "NPCRider"
    npc_driver.set_script(load("res://scripts/vehicle_occupant.gd"))
    npc_driver.set("two_wheeler", is_bike)
    npc_driver.set("forward_axis_positive_z", using_external_model)
    npc_driver.set("appearance_seed", int(get_instance_id() % 4))
    body_root.add_child(npc_driver)
    set_meta("has_npc_driver", true)
    set_meta("npc_driver_kind", "rider" if is_bike else "driver")
    if vehicle_kind.to_lower() == "bus":
        for passenger_index in range(3):
            var passenger := Node3D.new()
            passenger.name = "NPCPassenger_%02d" % passenger_index
            passenger.set_script(load("res://scripts/vehicle_occupant.gd"))
            passenger.set("passenger", true)
            passenger.set("appearance_seed", passenger_index + 1)
            body_root.add_child(passenger)
            passenger.position = Vector3(-0.38 if passenger_index % 2 == 0 else 0.38, 0.28, 0.55 + float(passenger_index / 2) * 0.7)

func _add_vehicle_collision() -> void:
    var collision := CollisionShape3D.new()
    collision.name = "VehicleCollision"
    var shape := BoxShape3D.new()
    if vehicle_kind.to_lower() in ["motorcycle", "scooter"]:
        shape.size = Vector3(0.65, 1.25, 2.05)
    elif is_in_group("highway_ramp_traffic"):
        # The interchange ramps have tight, collision-backed 45-degree bends.
        # A full-size 4.7 m traffic box clips the inside/outside guardrails
        # while the visual vehicle is turning. Use a compact low-speed
        # collision footprint for ramp actors; rails and road remain solid.
        shape.size = Vector3(1.75, 1.45, 3.2)
    elif vehicle_kind == "Bus":
        shape.size = Vector3(2.5, 2.8, 7.0)
    elif vehicle_kind.to_lower() == "fireengine":
        # Fire appliances need a tighter low-speed collision footprint at
        # right-angle city junctions; the imported body remains full-size.
        shape.size = Vector3(2.1, 2.35, 4.8)
    elif vehicle_kind == "Truck":
        shape.size = Vector3(2.5, 2.7, 6.0)
    elif vehicle_kind.to_lower() == "ambulance":
        shape.size = Vector3(2.2, 2.35, 5.6)
    elif vehicle_kind.to_lower() in ["militaryapc", "militarymrap"]:
        shape.size = Vector3(2.7, 2.7, 6.8)
    elif vehicle_kind.to_lower() == "militarytruck":
        shape.size = Vector3(2.6, 3.0, 7.2)
    else:
        shape.size = Vector3(2.15, 1.9, 4.7)
    collision.shape = shape
    collision.position.y = shape.size.y * 0.5
    add_child(collision)

func _update_heading() -> void:
    if travel_axis.x > 0.5:
        rotation.y = PI * 0.5 if using_external_model else -PI * 0.5
    elif travel_axis.x < -0.5:
        rotation.y = -PI * 0.5 if using_external_model else PI * 0.5
    elif travel_axis.z > 0.5:
        rotation.y = 0.0 if using_external_model else PI
    else:
        rotation.y = PI if using_external_model else 0.0

func _build_traffic_headlights() -> void:
    for side in [-1.0, 1.0]:
        var headlight := SpotLight3D.new()
        headlight.name = "TrafficHeadlight_%s" % ("L" if side < 0.0 else "R")
        headlight.position = Vector3(side * 0.58, 0.72, -1.72)
        headlight.rotation.x = deg_to_rad(-6.0)
        headlight.light_color = Color(1.0, 0.91, 0.72)
        headlight.light_energy = 1.15
        headlight.spot_range = 28.0
        headlight.spot_angle = 34.0
        headlight.shadow_enabled = false
        headlight.visible = false
        add_child(headlight)

func set_environment_night(is_night: bool) -> void:
    for light in find_children("TrafficHeadlight_*", "SpotLight3D", true, false):
        (light as SpotLight3D).visible = is_night

func _build_vehicle() -> void:
    if _build_external_vehicle():
        return
    body_root = Node3D.new()
    add_child(body_root)
    var body_material := _material(paint, 0.28, 0.22)
    var glass := _material(Color(0.035, 0.085, 0.12), 0.16, 0.28)
    var rubber := _material(Color(0.018, 0.020, 0.022), 0.96)
    var alloy := _material(Color(0.48, 0.52, 0.55), 0.24, 0.78)
    var trim := _material(Color(0.10, 0.115, 0.12), 0.52, 0.25)
    var chrome := _material(Color(0.68, 0.70, 0.69), 0.22, 0.82)

    # Rounded continuous lower body and raised cabin replace the old stack of boxes.
    var chassis := MeshInstance3D.new()
    var chassis_mesh := CapsuleMesh.new()
    chassis_mesh.radius = 0.86
    chassis_mesh.height = 4.15
    chassis.mesh = chassis_mesh
    chassis.rotation.x = PI * 0.5
    chassis.scale = Vector3(1.08, 0.78, 1.0)
    chassis.position = Vector3(0.0, 0.61, 0.0)
    chassis.material_override = body_material
    body_root.add_child(chassis)

    var cabin := MeshInstance3D.new()
    var cabin_mesh := CapsuleMesh.new()
    cabin_mesh.radius = 0.64
    cabin_mesh.height = 2.35
    cabin.mesh = cabin_mesh
    cabin.rotation.x = PI * 0.5
    cabin.scale = Vector3(0.94, 0.68, 1.0)
    cabin.position = Vector3(0.0, 1.13, 0.16)
    cabin.material_override = body_material
    body_root.add_child(cabin)

    # Windscreens, side glazing, pillars and door seams.
    _box(body_root, "FrontWindscreen", Vector3(0.0, 1.25, -0.91), Vector3(1.22, 0.48, 0.045), glass)
    _box(body_root, "RearWindscreen", Vector3(0.0, 1.25, 1.22), Vector3(1.18, 0.43, 0.045), glass)
    for side in [-1.0, 1.0]:
        _box(body_root, "FrontSideWindow", Vector3(side * 0.665, 1.27, -0.38), Vector3(0.035, 0.42, 0.78), glass)
        _box(body_root, "RearSideWindow", Vector3(side * 0.665, 1.27, 0.56), Vector3(0.035, 0.40, 0.72), glass)
        _box(body_root, "WindowPillar", Vector3(side * 0.69, 1.27, 0.10), Vector3(0.055, 0.52, 0.07), trim)
        _box(body_root, "DoorSeamFront", Vector3(side * 0.83, 0.72, -0.22), Vector3(0.018, 0.52, 0.018), trim)
        _box(body_root, "DoorSeamRear", Vector3(side * 0.83, 0.72, 0.72), Vector3(0.018, 0.52, 0.018), trim)
        _box(body_root, "DoorHandle", Vector3(side * 0.86, 0.91, 0.18), Vector3(0.035, 0.045, 0.16), chrome)
        _box(body_root, "SideMirror", Vector3(side * 0.91, 1.28, -0.83), Vector3(0.16, 0.12, 0.22), trim)

    _box(body_root, "FrontBumper", Vector3(0.0, 0.39, -2.03), Vector3(1.75, 0.15, 0.16), trim)
    _box(body_root, "RearBumper", Vector3(0.0, 0.39, 2.03), Vector3(1.75, 0.15, 0.16), trim)
    _box(body_root, "FrontGrille", Vector3(0.0, 0.65, -2.02), Vector3(0.72, 0.22, 0.045), trim)
    _box(body_root, "GrilleChrome", Vector3(0.0, 0.65, -2.05), Vector3(0.46, 0.025, 0.02), chrome)
    _box(body_root, "FrontPlate", Vector3(0.0, 0.43, -2.12), Vector3(0.42, 0.13, 0.025), chrome)
    _box(body_root, "RearPlate", Vector3(0.0, 0.48, 2.08), Vector3(0.42, 0.13, 0.025), chrome)

    for side in [-1.0, 1.0]:
        _box(body_root, "Headlamp", Vector3(side * 0.67, 0.72, -1.94), Vector3(0.36, 0.17, 0.06), _material(Color(0.96,0.89,0.68),0.18,0.08))
        _box(body_root, "TailLamp", Vector3(side * 0.68, 0.70, 1.94), Vector3(0.28, 0.20, 0.07), _material(Color(0.72,0.035,0.025),0.24))
        _box(body_root, "LowerSideTrim", Vector3(side * 0.82, 0.43, 0.0), Vector3(0.045, 0.075, 2.55), chrome)

    for side in [-1.0, 1.0]:
        for axle in [-1.32, 1.32]:
            var wheel := MeshInstance3D.new()
            var wheel_mesh := CylinderMesh.new()
            wheel_mesh.top_radius = 0.32
            wheel_mesh.bottom_radius = 0.32
            wheel_mesh.height = 0.22
            wheel.mesh = wheel_mesh
            wheel.rotation.z = PI * 0.5
            wheel.position = Vector3(side * 0.91, 0.34, axle)
            wheel.material_override = rubber
            body_root.add_child(wheel)
            var rim := MeshInstance3D.new()
            var rim_mesh := CylinderMesh.new()
            rim_mesh.top_radius = 0.19
            rim_mesh.bottom_radius = 0.19
            rim_mesh.height = 0.235
            rim.mesh = rim_mesh
            rim.rotation.z = PI * 0.5
            rim.material_override = alloy
            wheel.add_child(rim)
            var hub := MeshInstance3D.new()
            var hub_mesh := CylinderMesh.new()
            hub_mesh.top_radius = 0.075
            hub_mesh.bottom_radius = 0.075
            hub_mesh.height = 0.245
            hub.mesh = hub_mesh
            hub.rotation.z = PI * 0.5
            hub.material_override = chrome
            wheel.add_child(hub)
            wheel_nodes.append(wheel)

    if vehicle_kind == "Taxi":
        _box(body_root, "TaxiRoofSign", Vector3(0.0, 1.64, 0.12), Vector3(0.48, 0.13, 0.30), _material(Color(0.95,0.72,0.08),0.5))
    elif vehicle_kind == "Van":
        _box(body_root, "VanCargoBody", Vector3(0.0, 1.12, 0.42), Vector3(1.82, 1.05, 2.65), body_material)
        _box(body_root, "VanSideGlassLeft", Vector3(-0.925, 1.42, 0.25), Vector3(0.035, 0.38, 1.0), glass)
        _box(body_root, "VanSideGlassRight", Vector3(0.925, 1.42, 0.25), Vector3(0.035, 0.38, 1.0), glass)
    elif vehicle_kind == "Bus":
        _box(body_root, "BusBody", Vector3(0.0, 1.32, 0.0), Vector3(2.25, 1.75, 6.1), body_material)
        for window_z in [-2.2, -1.1, 0.0, 1.1, 2.2]:
            for side in [-1.0, 1.0]:
                _box(body_root, "BusPassengerWindow", Vector3(side * 1.13, 1.65, window_z), Vector3(0.035, 0.72, 0.82), glass)

func _build_external_vehicle() -> bool:
    # Emergency response vehicles use the already-imported, offline CC0 models.
    # They still use this shared traffic controller and collision implementation.
    var emergency_model_path := ""
    var emergency_model_name := ""
    var emergency_target_length := 4.35
    match vehicle_kind.to_lower():
        "police":
            emergency_model_path = "res://assets/external/vehicles/police-car-01.glb"
            emergency_model_name = "DedicatedPolicePatrolVehicle"
        "fireengine":
            emergency_model_path = "res://assets/external/packs/voxel-city-districts/voxel-city-districts-fire-engine-43262943.glb"
            emergency_model_name = "DedicatedFireEngine"
            emergency_target_length = 6.8
        "ambulance":
            emergency_model_path = "res://assets/external/packs/voxel-city-districts/voxel-city-districts-ambulance-ac35e1dd.glb"
            emergency_model_name = "DedicatedAmbulance"
            emergency_target_length = 5.4
        "militaryapc":
            emergency_model_path = "res://assets/external/security/military/apc-8x8.glb"
            emergency_model_name = "DedicatedMilitaryAPC"
            emergency_target_length = 7.0
        "militarymrap":
            emergency_model_path = "res://assets/external/security/military/mrap-4x4.glb"
            emergency_model_name = "DedicatedMilitaryMRAP"
            emergency_target_length = 5.2
        "militarytruck":
            emergency_model_path = "res://assets/external/security/military/army-cargo-truck.glb"
            emergency_model_name = "DedicatedMilitaryLogisticsTruck"
            emergency_target_length = 6.8
    if not emergency_model_path.is_empty() and ResourceLoader.exists(emergency_model_path):
        var emergency_scene := load(emergency_model_path) as PackedScene
        if emergency_scene != null:
            var emergency_model := emergency_scene.instantiate() as Node3D
            if emergency_model != null:
                body_root = Node3D.new()
                body_root.name = emergency_model_name
                add_child(body_root)
                body_root.add_child(emergency_model)
                _fit_vehicle_model(emergency_model, emergency_target_length)
                _collect_wheels(emergency_model)
                if is_emergency_vehicle:
                    _add_police_lightbar()
                using_external_model = true
                return true

    var folder := "res://assets/external/vehicles"
    if not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(folder)):
        return false
    var files := DirAccess.get_files_at(folder)
    if files.is_empty():
        return false

    # Rotate through two realistic CC0 sedans so traffic is not one repeated mesh.
    if vehicle_kind.to_lower() in ["sedan", "taxi", "hatchback", "suv"]:
        var variant_files := ["realistic-modern-car.glb", "realistic-fastback-sedan.glb"]
        var variant_file: String = variant_files[int(abs(hash(get_instance_id()))) % variant_files.size()]
        if ResourceLoader.exists(folder.path_join(variant_file)):
            var variant_scene := load(folder.path_join(variant_file)) as PackedScene
            if variant_scene != null:
                var variant_model := variant_scene.instantiate() as Node3D
                if variant_model != null:
                    body_root = Node3D.new()
                    body_root.name = "RealisticCC0Vehicle"
                    add_child(body_root)
                    body_root.add_child(variant_model)
                    _fit_vehicle_model(variant_model)
                    _collect_wheels(variant_model)
                    using_external_model = true
                    return true

    var wanted := "sedan"
    var kind := vehicle_kind.to_lower()
    if kind in ["motorcycle", "scooter"]:
        var bike_path := "res://assets/external/security/police/police-motorcycle.glb" if kind == "motorcycle" else "res://assets/external/vehicles/motor-scooter-lod1.glb"
        if ResourceLoader.exists(bike_path):
            var bike_scene := load(bike_path) as PackedScene
            if bike_scene != null:
                var bike_model := bike_scene.instantiate() as Node3D
                if bike_model != null:
                    body_root = Node3D.new()
                    body_root.name = "MotorcycleTrafficModel"
                    add_child(body_root)
                    body_root.add_child(bike_model)
                    _fit_vehicle_model(bike_model, 2.15)
                    _collect_wheels(bike_model)
                    using_external_model = true
                    return true
    match vehicle_kind.to_lower():
        "taxi":
            wanted = "taxi"
        "police":
            wanted = "police"
        "hatchback":
            wanted = "hatchback"
        "suv":
            wanted = "suv"
        "pickup":
            wanted = "pickup"
        "van":
            wanted = "delivery-van"
        "truck":
            wanted = "box-truck"
        "bus":
            wanted = "city-bus"

    var chosen := ""
    for file_name in files:
        var lower_name := file_name.to_lower()
        if lower_name.ends_with(".glb") and lower_name.contains(wanted):
            chosen = file_name
            break
    if chosen.is_empty():
        for file_name in files:
            if file_name.to_lower().ends_with("sedan-01.glb"):
                chosen = file_name
                break
    if chosen.is_empty():
        return false

    var packed := load(folder.path_join(chosen)) as PackedScene
    if packed == null:
        push_warning("Could not load external vehicle model: " + chosen)
        return false

    body_root = Node3D.new()
    body_root.name = "ExternalVehicleModel"
    add_child(body_root)
    var model := packed.instantiate() as Node3D
    if model == null:
        push_warning("External vehicle root is not Node3D: " + chosen)
        body_root.queue_free()
        body_root = null
        return false
    body_root.add_child(model)
    _fit_vehicle_model(model)
    _collect_wheels(model)
    using_external_model = true
    return true


func _add_police_lightbar() -> void:
    if body_root == null:
        return
    var housing := MeshInstance3D.new()
    housing.name = "PoliceLightbarHousing"
    var housing_mesh := BoxMesh.new()
    housing_mesh.size = Vector3(1.05, 0.12, 0.24)
    housing.mesh = housing_mesh
    housing.position = Vector3(0.0, 1.62, 0.05)
    var dark := StandardMaterial3D.new()
    dark.albedo_color = Color(0.035, 0.045, 0.055)
    dark.roughness = 0.38
    housing.material_override = dark
    body_root.add_child(housing)

    for side in [-1.0, 1.0]:
        var lamp := MeshInstance3D.new()
        lamp.name = "PoliceBeaconRed" if side < 0.0 else "PoliceBeaconBlue"
        var lamp_mesh := BoxMesh.new()
        lamp_mesh.size = Vector3(0.42, 0.13, 0.20)
        lamp.mesh = lamp_mesh
        lamp.position = Vector3(side * 0.27, 1.73, 0.05)
        var material := StandardMaterial3D.new()
        material.albedo_color = Color(0.95, 0.025, 0.015) if side < 0.0 else Color(0.025, 0.16, 0.98)
        material.emission_enabled = true
        material.emission = material.albedo_color
        material.emission_energy_multiplier = 1.4
        material.roughness = 0.22
        lamp.material_override = material
        body_root.add_child(lamp)
        emergency_beacons.append(lamp)

func _fit_vehicle_model(model: Node3D, target_length: float = -1.0) -> void:
    if target_length <= 0.0:
        match vehicle_kind.to_lower():
            "bus":
                target_length = 9.0
            "truck":
                target_length = 6.8
            "van":
                target_length = 5.1
            "pickup":
                target_length = 5.0
            _:
                target_length = 4.35
    var bounds: AABB = MeshBoundsUtils.get_local_bounds(model)
    if bounds.size.y <= 0.01 or maxf(bounds.size.x, bounds.size.z) < 0.01:
        push_warning("Vehicle model has no measurable mesh bounds.")
        return
    var factor := target_length / maxf(bounds.size.x, bounds.size.z)
    model.scale *= factor
    model.position.y -= bounds.position.y * factor

func _collect_wheels(node: Node) -> void:
    if node.name in ["Wheel_FL", "Wheel_FR", "Wheel_RL", "Wheel_RR"]:
        if node is Node3D:
            wheel_nodes.append(node as Node3D)
    for child in node.get_children():
        _collect_wheels(child)


func _box(parent: Node3D, part_name: String, pos: Vector3, size: Vector3, material: Material) -> void:
    var mesh := MeshInstance3D.new()
    mesh.name = part_name
    var shape := BoxMesh.new()
    shape.size = size
    mesh.mesh = shape
    mesh.position = pos
    mesh.material_override = material
    parent.add_child(mesh)

func _material(color: Color, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = roughness
    material.metallic = metallic
    return material
