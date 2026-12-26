extends Node3D
class_name AmbientTrafficPopulation
## Ready-made district traffic. Each vehicle is a lightweight physics body;
## collision simulation is enabled only near the player.

const Layout = preload("res://scripts/mwangaza_world_layout.gd")
const TransportNetwork = preload("res://scripts/transport_network.gd")
const MeshBoundsUtils = preload("res://scripts/mesh_bounds_utils.gd")
const VEHICLE_ASSETS: Array[String] = [
    "res://assets/external/vehicles/sedan-01.glb",
    "res://assets/external/vehicles/taxi-01.glb",
    "res://assets/external/vehicles/hatchback-01.glb",
    "res://assets/external/vehicles/suv-01.glb",
    "res://assets/external/vehicles/pickup-truck-01.glb",
    "res://assets/external/vehicles/delivery-van-01.glb",
    "res://assets/external/vehicles/box-truck-01.glb",
    "res://assets/external/vehicles/city-bus-01.glb",
    "res://assets/external/vehicles/police-car-01.glb",
    "res://assets/external/vehicles/motor-scooter-lod1.glb",
    "res://assets/external/security/police/police-motorcycle.glb"
]
const VEHICLES_PER_DISTRICT: int = 8
const EXTRA_CENTRAL_VEHICLES: int = 32
const CORE_STREET_OFFSETS: Array[float] = [-54.0, 54.0]
const OUTER_STREET_OFFSETS: Array[float] = [-105.0, 105.0]
const ACTIVE_SIMULATION_DISTANCE: float = 360.0
const MODEL_VISIBILITY_DISTANCE: float = 260.0

var rng := RandomNumberGenerator.new()
var vehicle_entries: Array[Dictionary] = []
var elapsed: float = 0.0
var player: Node3D

func _ready() -> void:
    rng.seed = 20261223
    player = get_tree().get_first_node_in_group("player") as Node3D
    _spawn_district_population()
    _spawn_extra_central_population()

func get_population_count() -> int:
    return vehicle_entries.size()

func _spawn_district_population() -> void:
    for district in Layout.get_districts():
        var grid: Vector2i = district["grid"]
        var center := Vector3(float(grid.x) * Layout.CHUNK_SIZE, 0.0, float(grid.y) * Layout.CHUNK_SIZE)
        # The core city has its own 18 m grid (roads at +/-54 m).
        # Streamed districts use the two registered local streets at +/-105 m.
        var offsets: Array[float] = CORE_STREET_OFFSETS if str(district.get("kind", "")) == "core" else OUTER_STREET_OFFSETS
        var route: Array[Vector3] = _make_street_loop(center, offsets)
        for slot in range(VEHICLES_PER_DISTRICT):
            _spawn_one(route, slot, VEHICLES_PER_DISTRICT, vehicle_entries.size(), str(district.get("id", "")))

func _spawn_extra_central_population() -> void:
    var center := Vector3.ZERO
    var route: Array[Vector3] = _make_street_loop(center, CORE_STREET_OFFSETS)
    for slot in range(EXTRA_CENTRAL_VEHICLES):
        _spawn_one(route, slot, EXTRA_CENTRAL_VEHICLES, vehicle_entries.size(), "central_business_district")

func _make_street_loop(center: Vector3, offsets: Array[float]) -> Array[Vector3]:
    return [
        center + Vector3(offsets[0], 0.0, offsets[0]),
        center + Vector3(offsets[1], 0.0, offsets[0]),
        center + Vector3(offsets[1], 0.0, offsets[1]),
        center + Vector3(offsets[0], 0.0, offsets[1])
    ]

func _spawn_one(route: Array[Vector3], slot: int, slots: int, seed_index: int, district_id: String) -> void:
    var asset_path: String = VEHICLE_ASSETS[seed_index % VEHICLE_ASSETS.size()]
    var active_route: Array[Vector3] = route.duplicate()
    var bus_stop_id := ""
    var bus_stop_index := -1
    var is_bus := asset_path.contains("city-bus")
    if is_bus:
        var district_center := Vector3.ZERO
        for district in Layout.get_districts():
            if str(district.get("id", "")) == district_id:
                var grid: Vector2i = district["grid"]
                district_center = Vector3(float(grid.x) * Layout.CHUNK_SIZE, 0.0, float(grid.y) * Layout.CHUNK_SIZE)
                break
        var nearest_stop_distance := 70.0
        var selected_stop: Dictionary = {}
        for stop in TransportNetwork.get_bus_stops():
            var distance := district_center.distance_to(stop["position"])
            if distance < nearest_stop_distance:
                nearest_stop_distance = distance
                selected_stop = stop
        if not selected_stop.is_empty():
            var stop_position: Vector3 = selected_stop["position"]
            # Insert a Manhattan detour so the bus reaches its registered stop
            # along a street-aligned route rather than cutting diagonally.
            active_route = [
                route[0],
                Vector3(route[0].x, 0.0, stop_position.z),
                stop_position,
                Vector3(route[1].x, 0.0, stop_position.z),
                route[1], route[2], route[3]
            ]
            bus_stop_id = str(selected_stop["id"])
            bus_stop_index = 2
    if not ResourceLoader.exists(asset_path):
        push_warning("Ambient traffic asset is unavailable: " + asset_path)
        return
    var packed := load(asset_path) as PackedScene
    if packed == null:
        push_warning("Ambient traffic asset did not import as a PackedScene: " + asset_path)
        return
    var model := packed.instantiate() as Node3D
    if model == null:
        push_warning("Ambient traffic asset root is not Node3D: " + asset_path)
        return
    var bounds: AABB = MeshBoundsUtils.get_local_bounds(model)
    if bounds.size.y <= 0.01 or maxf(bounds.size.x, bounds.size.z) <= 0.01:
        model.free()
        push_warning("Ambient traffic model has no measurable geometry: " + asset_path)
        return
    var is_two_wheeler := asset_path.contains("motorcycle") or asset_path.contains("scooter")
    var fit_scale: float = (2.15 if is_two_wheeler else 4.2) / maxf(bounds.size.x, bounds.size.z)
    model.scale = Vector3.ONE * fit_scale
    model.position.y = -bounds.position.y * fit_scale
    for geometry_node in model.find_children("*", "GeometryInstance3D", true, false):
        var geometry := geometry_node as GeometryInstance3D
        geometry.visibility_range_end = MODEL_VISIBILITY_DISTANCE
    var vehicle_root := CharacterBody3D.new()
    vehicle_root.set_script(load("res://scripts/ambient_traffic_vehicle.gd"))
    vehicle_root.name = "AmbientVehicle_%03d" % seed_index
    vehicle_root.add_to_group("ambient_traffic")
    vehicle_root.set_meta("route_points", active_route.duplicate())
    vehicle_root.set_meta("district_id", district_id)
    vehicle_root.set("route_points", active_route)
    vehicle_root.set("cruise_speed", rng.randf_range(4.5, 6.0) if is_bus else rng.randf_range(5.0, 8.0))
    if is_bus and bus_stop_index >= 0 and not bus_stop_id.is_empty():
        # The exported property is Array[int]. Assign a typed array rather
        # than an untyped literal so Object.set() cannot silently reject the
        # stop index on a dynamically scripted CharacterBody3D.
        var stop_waypoint_indices: Array[int] = [bus_stop_index]
        vehicle_root.set("is_bus", true)
        vehicle_root.set("bus_stop_waypoint_indices", stop_waypoint_indices)
        vehicle_root.set("bus_stop_id", bus_stop_id)
        vehicle_root.set_meta("is_bus", true)
        vehicle_root.set_meta("bus_stop_id", bus_stop_id)
    vehicle_root.add_child(model)
    var occupant := Node3D.new()
    occupant.name = "NPCDriver"
    occupant.set_script(load("res://scripts/vehicle_occupant.gd"))
    var two_wheeler := asset_path.contains("motorcycle") or asset_path.contains("scooter")
    occupant.set("two_wheeler", two_wheeler)
    occupant.set("forward_axis_positive_z", true)
    occupant.set("appearance_seed", seed_index)
    vehicle_root.add_child(occupant)
    vehicle_root.set_meta("has_npc_driver", true)
    vehicle_root.set_meta("npc_driver_kind", "rider" if two_wheeler else "driver")
    var collision := CollisionShape3D.new()
    collision.name = "AmbientVehicleCollision"
    var collision_box := BoxShape3D.new()
    collision_box.size = Vector3(0.65, 1.25, 2.05) if is_two_wheeler else Vector3(2.0, 1.6, 4.2)
    collision.shape = collision_box
    collision.position.y = 0.8
    vehicle_root.add_child(collision)
    add_child(vehicle_root)

    var segment: int = slot % route.size()
    var next_segment: int = (segment + 1) % route.size()
    var fraction: float = float(slot / route.size()) / maxf(1.0, float(ceil(float(slots) / float(route.size()))))
    fraction = clampf(fraction, 0.0, 0.95)
    var start: Vector3 = route[segment]
    var finish: Vector3 = route[next_segment]
    var direction := (finish - start).normalized()
    vehicle_root.position = start.lerp(finish, fraction)
    vehicle_root.position.y = 0.14
    vehicle_root.rotation.y = atan2(direction.x, direction.z)
    vehicle_root.set("route_index", next_segment)
    vehicle_root.set("travel_axis", direction)
    vehicle_root.set_physics_process(false)
    vehicle_entries.append({"root": vehicle_root})

func _process(_delta: float) -> void:
    for entry in vehicle_entries:
        var vehicle_root := entry["root"] as CharacterBody3D
        if not is_instance_valid(vehicle_root):
            continue
        var nearby := player == null or not is_instance_valid(player) or player.global_position.distance_to(vehicle_root.global_position) <= ACTIVE_SIMULATION_DISTANCE
        vehicle_root.set_physics_process(nearby)
        # A distant district may not have a streamed road collider yet. Keep
        # its parked LOD vehicle non-solid until its district is near/loaded.
        var vehicle_collision := vehicle_root.get_node_or_null("AmbientVehicleCollision") as CollisionShape3D
        if vehicle_collision != null:
            vehicle_collision.disabled = not nearby
